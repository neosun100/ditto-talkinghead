"""
GPU Resource Manager for Ditto TalkingHead

Manages GPU model loading/unloading with automatic idle timeout.
Shared across UI, API, and MCP interfaces.
"""

import os
import time
import threading
import logging
from typing import Optional, Callable, Any
import torch
import gc

logger = logging.getLogger(__name__)


class GPUManager:
    """
    Singleton GPU Manager for model lifecycle management.

    Features:
    - Lazy loading: Model loaded only when first used
    - Automatic offload: Model removed from GPU after idle timeout
    - Thread-safe: Can be safely used from multiple threads
    - Resource cleanup: Proper CUDA cache clearing
    """

    _instance = None
    _lock = threading.Lock()

    def __new__(cls):
        if cls._instance is None:
            with cls._lock:
                if cls._instance is None:
                    cls._instance = super().__new__(cls)
        return cls._instance

    def __init__(self):
        if hasattr(self, '_initialized'):
            return

        self._initialized = True
        self._model = None
        self._model_lock = threading.Lock()
        self._last_access_time = None
        self._idle_timeout = int(os.getenv('GPU_IDLE_TIMEOUT', '60'))
        self._timer = None
        self._is_offloading = False

        logger.info(f"GPU Manager initialized with idle timeout: {self._idle_timeout}s")

    def get_model(self, load_func: Callable[[], Any]) -> Any:
        """
        Get model instance, loading if necessary.

        Args:
            load_func: Function to load the model (called only if model not loaded)

        Returns:
            Model instance
        """
        with self._model_lock:
            # Cancel any pending offload
            if self._timer:
                self._timer.cancel()
                self._timer = None

            # Load model if not already loaded
            if self._model is None:
                logger.info("Loading model to GPU...")
                start_time = time.time()
                self._model = load_func()
                load_time = time.time() - start_time
                logger.info(f"Model loaded in {load_time:.2f}s")

            # Update last access time
            self._last_access_time = time.time()

            # Schedule automatic offload
            self._schedule_offload()

            return self._model

    def _schedule_offload(self):
        """Schedule automatic model offload after idle timeout."""
        # Disabled: Keep model loaded permanently for faster inference
        if self._idle_timeout <= 0:
            return
            
        if self._timer:
            self._timer.cancel()

        self._timer = threading.Timer(self._idle_timeout, self._auto_offload)
        self._timer.daemon = True
        self._timer.start()

    def _auto_offload(self):
        """Automatically offload model after idle timeout."""
        with self._model_lock:
            if self._model is None:
                return

            # Check if still idle
            idle_time = time.time() - self._last_access_time
            if idle_time >= self._idle_timeout:
                logger.info(f"Auto-offloading model after {idle_time:.1f}s idle")
                self._offload_model()
            else:
                # Reschedule if not idle long enough
                remaining = self._idle_timeout - idle_time
                self._timer = threading.Timer(remaining, self._auto_offload)
                self._timer.daemon = True
                self._timer.start()

    def force_offload(self):
        """Force immediate model offload."""
        with self._model_lock:
            if self._timer:
                self._timer.cancel()
                self._timer = None

            if self._model is not None:
                logger.info("Force offloading model from GPU...")
                self._offload_model()

    def _offload_model(self):
        """Internal method to offload model and clear GPU memory."""
        if self._is_offloading:
            return

        try:
            self._is_offloading = True

            # Delete model
            if self._model is not None:
                del self._model
                self._model = None

            # Clear GPU cache
            if torch.cuda.is_available():
                torch.cuda.empty_cache()
                torch.cuda.ipc_collect()

            # Run garbage collection
            gc.collect()

            logger.info("Model offloaded and GPU memory cleared")

        except Exception as e:
            logger.error(f"Error during model offload: {e}")
        finally:
            self._is_offloading = False

    def get_status(self) -> dict:
        """
        Get current GPU manager status.

        Returns:
            Dictionary with status information
        """
        with self._model_lock:
            status = {
                'model_loaded': self._model is not None,
                'idle_timeout': self._idle_timeout,
                'last_access_time': self._last_access_time,
            }

            if self._last_access_time:
                idle_time = time.time() - self._last_access_time
                status['idle_time'] = idle_time
                status['time_until_offload'] = max(0, self._idle_timeout - idle_time)

            # Add GPU memory info if available
            if torch.cuda.is_available():
                device = torch.cuda.current_device()
                status['gpu_id'] = device
                status['gpu_name'] = torch.cuda.get_device_name(device)
                status['gpu_memory_allocated'] = torch.cuda.memory_allocated(device) / 1024**3  # GB
                status['gpu_memory_reserved'] = torch.cuda.memory_reserved(device) / 1024**3  # GB
                status['gpu_memory_total'] = torch.cuda.get_device_properties(device).total_memory / 1024**3  # GB

            return status

    def keep_alive(self):
        """Reset idle timer to keep model loaded."""
        with self._model_lock:
            if self._model is not None:
                self._last_access_time = time.time()
                self._schedule_offload()
                logger.debug("Model keep-alive triggered")


# Global singleton instance
gpu_manager = GPUManager()


def get_gpu_info() -> dict:
    """
    Get detailed GPU information.

    Returns:
        Dictionary with GPU information
    """
    info = {
        'cuda_available': torch.cuda.is_available(),
    }

    if torch.cuda.is_available():
        info['cuda_version'] = torch.version.cuda
        info['device_count'] = torch.cuda.device_count()
        info['current_device'] = torch.cuda.current_device()

        devices = []
        for i in range(torch.cuda.device_count()):
            device_info = {
                'id': i,
                'name': torch.cuda.get_device_name(i),
                'total_memory': torch.cuda.get_device_properties(i).total_memory / 1024**3,  # GB
                'allocated_memory': torch.cuda.memory_allocated(i) / 1024**3,  # GB
                'reserved_memory': torch.cuda.memory_reserved(i) / 1024**3,  # GB
            }
            devices.append(device_info)

        info['devices'] = devices

    return info


if __name__ == '__main__':
    # Test GPU manager
    logging.basicConfig(level=logging.INFO)

    print("GPU Info:")
    print(get_gpu_info())

    print("\nGPU Manager Status:")
    print(gpu_manager.get_status())

# Ditto TalkingHead - AI-Powered Talking Head Video Generation

[English](README.md) | [简体中文](README_CN.md) | [繁體中文](README_TW.md) | [日本語](README_JP.md)

[![Docker Hub](https://img.shields.io/docker/v/neosun/ditto-talkinghead?label=Docker%20Hub)](https://hub.docker.com/r/neosun/ditto-talkinghead)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Python](https://img.shields.io/badge/python-3.10-blue.svg)](https://www.python.org/)
[![CUDA](https://img.shields.io/badge/CUDA-12.1-green.svg)](https://developer.nvidia.com/cuda-toolkit)

> **Motion-Space Diffusion for Controllable Realtime Talking Head Synthesis**

Ditto is a state-of-the-art AI system that generates realistic talking head videos from a single image and audio input. Built on motion-space diffusion technology, it delivers high-quality, controllable video synthesis in real-time.

## ✨ Features

- 🎭 **Single Image Input** - Generate talking head videos from just one portrait photo
- 🎵 **Audio-Driven Animation** - Synchronize lip movements with any audio input
- ⚡ **Real-time Performance** - Optimized for fast inference with GPU acceleration
- 🎨 **Controllable Generation** - Adjust emotions, expressions, and motion parameters
- 🔧 **Multiple Interfaces** - REST API, Web UI, and MCP support
- 🐳 **Docker Ready** - All-in-one container with models included
- 🔒 **Privacy First** - User data stored on host, never in container

## 🚀 Quick Start (Recommended: Docker)

### Prerequisites
- NVIDIA GPU with CUDA support (12.1+)
- Docker with NVIDIA Container Toolkit
- 16GB+ GPU memory recommended

### One-Command Deployment

```bash
# Create data directories
mkdir -p /tmp/ditto/{uploads,outputs,tmp,logs}

# Run with Docker
docker run -d --gpus all \
  -p 8005:8000 \
  -v /tmp/ditto/uploads:/app/uploads \
  -v /tmp/ditto/outputs:/app/outputs \
  -v /tmp/ditto/tmp:/app/tmp \
  -v /tmp/ditto/logs:/app/logs \
  -e GPU_IDLE_TIMEOUT=0 \
  -e PRELOAD_MODEL=true \
  --name ditto-talkinghead \
  --restart unless-stopped \
  --shm-size 8g \
  neosun/ditto-talkinghead:allinone
```

### Using Docker Compose

1. Clone the repository:
```bash
git clone https://github.com/neosun100/ditto-talkinghead.git
cd ditto-talkinghead
```

2. Create data directories:
```bash
mkdir -p /tmp/ditto/{uploads,outputs,tmp,logs}
```

3. Start the service:
```bash
PORT=8005 docker-compose up -d
```

4. Access the service:
- Web UI: http://localhost:8005
- API Docs: http://localhost:8005/docs
- Health Check: http://localhost:8005/health

## 📦 What's Included in the Docker Image

The `neosun/ditto-talkinghead:allinone` image (45GB) includes:

- ✅ Complete PyTorch models (13GB checkpoints)
- ✅ All Python dependencies (PyTorch, ONNX Runtime, MediaPipe, etc.)
- ✅ CUDA 12.1 + cuDNN 8 runtime
- ✅ Pre-configured for GPU acceleration
- ✅ Model preloading for instant inference
- ✅ No user data included (privacy-safe)

## 🔧 Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PORT` | 8000 | Service port |
| `GPU_IDLE_TIMEOUT` | 0 | GPU model offload timeout (0=never) |
| `PRELOAD_MODEL` | true | Preload model at startup |
| `DATA_ROOT` | ./checkpoints/ditto_pytorch | Model directory |
| `MAX_SIZE` | 1920 | Maximum output resolution |
| `CROP_SCALE` | 2.3 | Face crop scale factor |
| `EMO` | 4 | Emotion intensity (0-10) |

See [.env.example](.env.example) for all available options.

### Volume Mounts

| Host Path | Container Path | Purpose |
|-----------|----------------|---------|
| `/tmp/ditto/uploads` | `/app/uploads` | Input audio/images |
| `/tmp/ditto/outputs` | `/app/outputs` | Generated videos |
| `/tmp/ditto/tmp` | `/app/tmp` | Temporary files |
| `/tmp/ditto/logs` | `/app/logs` | Application logs |

## 📖 API Usage

### Generate Video

```bash
curl -X POST http://localhost:8005/api/generate \
  -F "audio=@audio.wav" \
  -F "image=@portrait.jpg" \
  -F "emo=5"
```

### Check Status

```bash
curl http://localhost:8005/api/status/{task_id}
```

### Download Result

```bash
curl -O http://localhost:8005/api/download/{task_id}
```

For complete API documentation, visit: http://localhost:8005/docs

## 🏗️ Project Structure

```
ditto-talkinghead/
├── app.py                 # Main Flask application
├── gpu_manager.py         # GPU resource management
├── inference.py           # Inference pipeline
├── stream_pipeline_offline.py  # Streaming SDK
├── core/                  # Core models and utilities
│   ├── models/           # Neural network models
│   ├── atomic_components/ # Processing components
│   └── utils/            # Helper functions
├── checkpoints/          # Model weights (not in git)
├── docker-compose.yml    # Docker Compose configuration
├── Dockerfile           # Docker image definition
└── requirements.txt     # Python dependencies
```

## 🛠️ Tech Stack

- **Deep Learning**: PyTorch 2.5.1, ONNX Runtime
- **Computer Vision**: OpenCV, MediaPipe, scikit-image
- **Audio Processing**: librosa, soundfile
- **Web Framework**: Flask 3.1.0, Flask-CORS
- **API Documentation**: Flasgger (Swagger)
- **Deployment**: Docker, NVIDIA CUDA 12.1

## 📊 Performance

- **Inference Speed**: ~5-10 seconds per video (depends on GPU)
- **GPU Memory**: ~3-5GB VRAM required
- **Supported GPUs**: NVIDIA L40S, A100, RTX 4090, etc.
- **Model Loading**: ~5-10 seconds (preloaded at startup)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 Changelog

### v1.0.0 (2025-12-14)
- ✨ Initial release with Docker all-in-one image
- ✨ PyTorch model support
- ✨ GPU model preloading and persistent loading
- ✨ Privacy-first architecture with host volume mounts
- ✨ REST API with Swagger documentation
- ✨ Web UI support

## 📄 License

This project is licensed under the Apache-2.0 License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgements

This implementation is based on:
- [Ditto Paper](https://arxiv.org/abs/2411.19509) - Motion-Space Diffusion for Controllable Realtime Talking Head Synthesis
- [S2G-MDDiffusion](https://github.com/thuhcsi/S2G-MDDiffusion)
- [LivePortrait](https://github.com/KwaiVGI/LivePortrait)

## 📧 Citation

If you find this work useful, please cite:

```bibtex
@article{li2024ditto,
    title={Ditto: Motion-Space Diffusion for Controllable Realtime Talking Head Synthesis},
    author={Li, Tianqi and Zheng, Ruobing and Yang, Minghui and Chen, Jingdong and Yang, Ming},
    journal={arXiv preprint arXiv:2411.19509},
    year={2024}
}
```

## ⭐ Star History

[![Star History Chart](https://api.star-history.com/svg?repos=neosun100/ditto-talkinghead&type=Date)](https://star-history.com/#neosun100/ditto-talkinghead&Date)

## 📱 Follow Us

![公众号](https://img.aws.xin/uPic/扫码_搜索联合传播样式-标准色版.png)

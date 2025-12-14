# 🚀 Ditto TalkingHead - Quick Start Guide

## ⚡ One-Command Deployment

```bash
./deploy.sh
```

This single command will:
1. ✅ Check all prerequisites (Docker, NVIDIA Docker, Git LFS)
2. 📥 Download model checkpoints (~10GB from HuggingFace)
3. ⚙️ Configure environment and select best GPU
4. 🐳 Build Docker image with all dependencies
5. 🚀 Start the service
6. 🧪 Run comprehensive API tests

**Estimated time**: 15-30 minutes (mostly downloading checkpoints)

---

## 📋 Current Status

Check your system status anytime:

```bash
./check_status.sh
```

This shows:
- Docker and GPU availability
- Checkpoint download status
- Container running status
- Service health

---

## 🎯 What You Get

After deployment, you'll have an **all-in-one container** with:

### 🌐 Web UI
- Beautiful drag-and-drop interface
- Real-time progress tracking
- Video preview and download
- **Access**: http://localhost:8000

### 📡 REST API
- Full RESTful API with Swagger docs
- Async task processing
- Status monitoring
- **Docs**: http://localhost:8000/docs

### 🎮 GPU Management
- Automatic GPU selection (least used)
- Idle timeout and auto-offload
- Memory optimization
- **Status**: http://localhost:8000/api/gpu/status

---

## 📦 What's Inside the Container

The all-in-one image includes:

### System Dependencies
- CUDA 12.1 + cuDNN 8
- FFmpeg for video processing
- Python 3.10 with all packages

### Python Dependencies
- PyTorch 2.5.1 (CUDA-enabled)
- TensorRT 8.6.1 (for fast inference)
- Flask + Swagger (API server)
- librosa, opencv, imageio (media processing)

### Model Files (Downloaded Separately)
- TensorRT engines (~8GB)
- ONNX models (~2GB)
- Configuration files

---

## 🔧 Manual Steps (If Needed)

### Step 1: Download Checkpoints Only
```bash
./setup_checkpoints.sh
```

### Step 2: Build Container Only
```bash
docker-compose build
```

### Step 3: Start Service Only
```bash
docker-compose up -d
```

### Step 4: Test API Only
```bash
./test_api.sh
```

---

## 💡 Usage Examples

### Via Web UI
1. Open http://localhost:8000
2. Drag & drop audio file (WAV, MP3, etc.)
3. Drag & drop image file (PNG, JPG, etc.)
4. Adjust parameters (optional)
5. Click "Generate Video"
6. Wait for processing
7. Download result

### Via API (cURL)
```bash
# Generate video
curl -X POST http://localhost:8000/api/generate \
  -F "audio=@./example/audio.wav" \
  -F "image=@./example/image.png" \
  -F "max_size=1920" \
  -F "crop_scale=2.3" \
  -F "emo=4"

# Response: {"task_id": "xxx", "status": "pending"}

# Check status
curl http://localhost:8000/api/status/{task_id}

# Download result
curl -O http://localhost:8000/api/download/{task_id}
```

### Via Python
```python
import requests

# Upload and generate
files = {
    'audio': open('audio.wav', 'rb'),
    'image': open('image.png', 'rb')
}
params = {
    'max_size': 1920,
    'crop_scale': 2.3,
    'emo': 4
}

response = requests.post(
    'http://localhost:8000/api/generate',
    files=files,
    data=params
)

task_id = response.json()['task_id']

# Poll status
import time
while True:
    status = requests.get(f'http://localhost:8000/api/status/{task_id}').json()
    if status['status'] == 'completed':
        print(f"Download: {status['download_url']}")
        break
    elif status['status'] == 'failed':
        print(f"Error: {status['error']}")
        break
    time.sleep(2)
```

---

## 🎛️ Configuration

Edit `.env` file to customize:

```bash
# Port (change if 8000 is in use)
PORT=8000

# GPU selection (empty = auto-select least used)
NVIDIA_VISIBLE_DEVICES=

# GPU idle timeout (seconds)
GPU_IDLE_TIMEOUT=60

# Model variant
DATA_ROOT=./checkpoints/ditto_trt_Ampere_Plus
CFG_PKL=./checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl

# Enable/disable features
ENABLE_UI=true
ENABLE_API=true
ENABLE_MCP=true
```

After changing `.env`:
```bash
docker-compose restart
```

---

## 🐛 Troubleshooting

### Checkpoints Download Failed
```bash
# Retry download
rm -rf checkpoints
./setup_checkpoints.sh
```

### Port Already in Use
```bash
# Change port in .env
PORT=8001

# Restart
docker-compose down && docker-compose up -d
```

### Out of GPU Memory
```bash
# Use PyTorch instead of TensorRT (slower but less memory)
# Edit .env:
DATA_ROOT=./checkpoints/ditto_pytorch
CFG_PKL=./checkpoints/ditto_cfg/v0.4_hubert_cfg_pytorch.pkl

# Restart
docker-compose restart
```

### Container Won't Start
```bash
# Check logs
docker-compose logs -f

# Rebuild from scratch
docker-compose down -v
docker-compose build --no-cache
docker-compose up -d
```

### GPU Not Detected
```bash
# Test NVIDIA Docker
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi

# If fails, reinstall
sudo apt-get install -y nvidia-docker2
sudo systemctl restart docker
```

---

## 📊 Performance Tips

### For Maximum Speed
- Use TensorRT models (default)
- Enable GPU persistence: `sudo nvidia-smi -pm 1`
- Use SSD for checkpoints and outputs

### For Multiple Users
- Increase `MAX_WORKERS` in `.env`
- Use nginx as reverse proxy
- Deploy multiple instances on different GPUs

### For Limited VRAM
- Use PyTorch models instead of TensorRT
- Reduce `MAX_SIZE` parameter
- Increase `GPU_IDLE_TIMEOUT`

---

## 🔄 Management Commands

```bash
# View logs
docker-compose logs -f

# Stop service
docker-compose down

# Restart service
docker-compose restart

# Update code
git pull
docker-compose down
docker-compose build
docker-compose up -d

# Clean up old files
rm -rf outputs/* uploads/* tmp/*

# Complete removal
docker-compose down -v
docker rmi ditto-talkinghead:latest
```

---

## 📈 System Requirements

### Minimum
- GPU: NVIDIA GPU with 8GB VRAM (e.g., RTX 3070)
- RAM: 16GB
- Disk: 20GB free
- OS: Ubuntu 20.04+ or similar

### Recommended
- GPU: NVIDIA L40S, A100, or RTX 4090 (16GB+ VRAM)
- RAM: 32GB
- Disk: 50GB SSD
- OS: Ubuntu 22.04

### Tested On
- ✅ NVIDIA L40S (46GB) - Excellent
- ✅ NVIDIA A100 (40GB) - Excellent
- ✅ NVIDIA RTX 4090 (24GB) - Very Good
- ✅ NVIDIA RTX 3090 (24GB) - Good
- ⚠️ NVIDIA RTX 3070 (8GB) - Works with PyTorch models

---

## 🆘 Getting Help

1. **Check Status**: `./check_status.sh`
2. **View Logs**: `docker-compose logs -f`
3. **Read Docs**: `./DEPLOYMENT.md`
4. **GitHub Issues**: https://github.com/antgroup/ditto-talkinghead/issues
5. **Project Page**: https://digital-avatar.github.io/ai/Ditto/

---

## ✅ Verification Checklist

After deployment, verify:

- [ ] `./check_status.sh` shows all green checkmarks
- [ ] http://localhost:8000 loads the UI
- [ ] http://localhost:8000/docs shows API documentation
- [ ] http://localhost:8000/health returns healthy status
- [ ] GPU is detected in health check
- [ ] Can upload files in UI
- [ ] Can generate a test video

If all checked, you're ready to go! 🎉

---

## 🎓 Next Steps

1. Try the example files:
   ```bash
   # Via UI: Upload example/audio.wav and example/image.png
   # Via API: ./test_api.sh
   ```

2. Experiment with parameters:
   - `max_size`: Image resolution (512-4096)
   - `crop_scale`: Face crop zoom (1.0-5.0)
   - `emo`: Emotion intensity (0-7)
   - `fade_in/out`: Smooth transitions

3. Integrate into your application:
   - Use REST API for backend integration
   - Use Python SDK for scripting
   - Use MCP for AI agent integration

4. Optimize for your use case:
   - Adjust GPU timeout for your workload
   - Configure multiple workers for concurrency
   - Set up monitoring and logging

---

**Happy generating! 🎭✨**

# Ditto TalkingHead - All-in-One Deployment Guide

## 🚀 Quick Start (One Command)

```bash
./start.sh
```

This will automatically:
- Check all dependencies
- Select the best available GPU
- Download checkpoints if needed
- Build and start the Docker container
- Run health checks

## 📋 Prerequisites

### Required
- Docker (20.10+)
- Docker Compose (1.29+)
- NVIDIA GPU with CUDA support
- nvidia-docker2
- Git LFS (for downloading checkpoints)

### System Requirements
- GPU: NVIDIA GPU with Compute Capability 7.0+ (Ampere or newer recommended)
- VRAM: 8GB minimum, 16GB+ recommended
- RAM: 16GB minimum
- Disk: 20GB free space (for checkpoints and outputs)

## 📥 Step-by-Step Setup

### 1. Download Checkpoints

```bash
./setup_checkpoints.sh
```

This downloads ~10GB of model files from HuggingFace.

**Manual alternative:**
```bash
git lfs install
git clone https://huggingface.co/digital-avatar/ditto-talkinghead checkpoints
```

### 2. Configure Environment

Edit `.env` file to customize settings:

```bash
# Port configuration
PORT=8000
HOST=0.0.0.0

# GPU settings
NVIDIA_VISIBLE_DEVICES=0  # Leave empty for auto-selection
GPU_IDLE_TIMEOUT=60

# Model paths
DATA_ROOT=./checkpoints/ditto_trt_Ampere_Plus
CFG_PKL=./checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl

# Service modes
ENABLE_UI=true
ENABLE_API=true
ENABLE_MCP=true
```

### 3. Build and Start

```bash
# Build the image
docker-compose build

# Start the service
docker-compose up -d

# View logs
docker-compose logs -f
```

### 4. Verify Deployment

```bash
# Run comprehensive tests
./test_api.sh

# Or manually check
curl http://localhost:8000/health
```

## 🔧 Model Variants

### TensorRT (Default - Fastest)
```bash
DATA_ROOT=./checkpoints/ditto_trt_Ampere_Plus
CFG_PKL=./checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl
```

### TensorRT (Custom GPU)
If your GPU doesn't support Ampere+:
```bash
python scripts/cvt_onnx_to_trt.py --onnx_dir "./checkpoints/ditto_onnx" --trt_dir "./checkpoints/ditto_trt_custom"

# Then update .env
DATA_ROOT=./checkpoints/ditto_trt_custom
```

### PyTorch (Most Compatible)
```bash
DATA_ROOT=./checkpoints/ditto_pytorch
CFG_PKL=./checkpoints/ditto_cfg/v0.4_hubert_cfg_pytorch.pkl
```

## 🌐 Access Points

After deployment, access the service at:

- **UI Interface**: http://localhost:8000
- **API Documentation**: http://localhost:8000/docs
- **Health Check**: http://localhost:8000/health
- **GPU Status**: http://localhost:8000/api/gpu/status

## 📡 API Usage

### Generate Video

```bash
curl -X POST http://localhost:8000/api/generate \
  -F "audio=@./example/audio.wav" \
  -F "image=@./example/image.png" \
  -F "max_size=1920" \
  -F "crop_scale=2.3" \
  -F "emo=4"
```

Response:
```json
{
  "task_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "pending",
  "message": "Task created successfully"
}
```

### Check Status

```bash
curl http://localhost:8000/api/status/{task_id}
```

### Download Result

```bash
curl -O http://localhost:8000/api/download/{task_id}
```

## 🐛 Troubleshooting

### Port Already in Use
```bash
# Change port in .env
PORT=8001

# Restart
docker-compose down && docker-compose up -d
```

### GPU Not Detected
```bash
# Test NVIDIA Docker
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi

# If fails, reinstall nvidia-docker2
sudo apt-get install -y nvidia-docker2
sudo systemctl restart docker
```

### Out of Memory
```bash
# Reduce max_size parameter
MAX_SIZE=1280

# Or use smaller model
DATA_ROOT=./checkpoints/ditto_pytorch
```

### Checkpoints Missing
```bash
# Re-download
rm -rf checkpoints
./setup_checkpoints.sh
```

### Container Won't Start
```bash
# Check logs
docker-compose logs

# Rebuild from scratch
docker-compose down -v
docker-compose build --no-cache
docker-compose up -d
```

## 🔄 Updates and Maintenance

### Update Code
```bash
git pull
docker-compose down
docker-compose build
docker-compose up -d
```

### Update Checkpoints
```bash
cd checkpoints
git pull
cd ..
docker-compose restart
```

### Clean Up
```bash
# Remove old outputs
rm -rf outputs/* uploads/*

# Remove stopped containers
docker-compose down

# Remove all (including volumes)
docker-compose down -v
```

## 📊 Performance Optimization

### For Maximum Speed
- Use TensorRT models
- Enable GPU persistence mode: `sudo nvidia-smi -pm 1`
- Increase shared memory: `shm_size: '16gb'` in docker-compose.yml

### For Multiple Users
- Increase MAX_WORKERS in .env
- Use load balancer (nginx) for multiple instances
- Consider GPU pooling with multiple containers

### For Limited VRAM
- Use PyTorch models
- Reduce MAX_SIZE parameter
- Increase GPU_IDLE_TIMEOUT to reduce reloading

## 🔐 Security Considerations

- Change default port if exposed to internet
- Use reverse proxy (nginx) with SSL
- Implement authentication if needed
- Limit file upload sizes
- Monitor disk usage for uploads/outputs

## 📝 Logs

```bash
# View all logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f ditto-talkinghead

# Save logs to file
docker-compose logs > logs/deployment.log
```

## 🆘 Support

- GitHub Issues: https://github.com/antgroup/ditto-talkinghead/issues
- Documentation: https://digital-avatar.github.io/ai/Ditto/
- Paper: https://arxiv.org/abs/2411.19509

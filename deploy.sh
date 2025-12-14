#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }
print_step() { echo -e "${CYAN}[STEP]${NC} $1"; }

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║                                                            ║"
echo "║        🎭 Ditto TalkingHead - All-in-One Deployment       ║"
echo "║                                                            ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Step 1: Check Prerequisites
print_step "Step 1/6: Checking Prerequisites"
echo "─────────────────────────────────────────────────────────────"

# Check Docker
print_info "Checking Docker..."
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed"
    print_info "Install: https://docs.docker.com/engine/install/"
    exit 1
fi
DOCKER_VERSION=$(docker --version | grep -oP '\d+\.\d+\.\d+' | head -1)
print_success "Docker $DOCKER_VERSION installed"

# Check Docker Compose
print_info "Checking Docker Compose..."
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    print_error "Docker Compose is not installed"
    exit 1
fi
print_success "Docker Compose installed"

# Check NVIDIA Docker
print_info "Checking NVIDIA Docker runtime..."
if ! docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi &> /dev/null; then
    print_error "NVIDIA Docker runtime not available"
    print_info "Install: sudo apt-get install -y nvidia-docker2"
    exit 1
fi
print_success "NVIDIA Docker runtime available"

# Check Git LFS
print_info "Checking Git LFS..."
if ! command -v git-lfs &> /dev/null; then
    print_warning "Git LFS not installed. Installing..."
    if command -v apt-get &> /dev/null; then
        sudo apt-get update && sudo apt-get install -y git-lfs
    else
        print_error "Please install git-lfs manually"
        exit 1
    fi
fi
git lfs install &> /dev/null
print_success "Git LFS ready"

echo ""

# Step 2: Download Checkpoints
print_step "Step 2/6: Downloading Model Checkpoints"
echo "─────────────────────────────────────────────────────────────"

if [ ! -d "./checkpoints" ]; then
    print_warning "Checkpoints not found. Downloading (~10GB)..."
    print_info "This may take 10-30 minutes depending on your connection"
    
    git clone https://huggingface.co/digital-avatar/ditto-talkinghead checkpoints
    
    if [ $? -eq 0 ]; then
        print_success "Checkpoints downloaded successfully"
    else
        print_error "Failed to download checkpoints"
        exit 1
    fi
else
    print_success "Checkpoints already exist"
fi

# Verify checkpoints
print_info "Verifying checkpoint files..."
REQUIRED_FILES=(
    "checkpoints/ditto_trt_Ampere_Plus"
    "checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl"
    "checkpoints/ditto_onnx"
)

for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -e "$file" ]; then
        print_error "Missing: $file"
        exit 1
    fi
done
print_success "All checkpoint files verified"

echo ""

# Step 3: Configure Environment
print_step "Step 3/6: Configuring Environment"
echo "─────────────────────────────────────────────────────────────"

if [ ! -f ".env" ]; then
    print_info "Creating .env file..."
    cp .env.example .env
    print_success ".env file created"
else
    print_success ".env file exists"
fi

# Load environment
export $(cat .env | grep -v '^#' | xargs)

# Auto-select GPU
print_info "Auto-selecting GPU..."
if command -v nvidia-smi &> /dev/null; then
    GPU_ID=$(nvidia-smi --query-gpu=index,memory.used --format=csv,noheader,nounits | \
             sort -t',' -k2 -n | head -1 | cut -d',' -f1)
    
    if [ -z "$GPU_ID" ]; then
        GPU_ID=0
    fi
    
    export NVIDIA_VISIBLE_DEVICES=$GPU_ID
    
    GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader,nounits -i $GPU_ID)
    GPU_MEM=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits -i $GPU_ID)
    
    print_success "Selected GPU $GPU_ID: $GPU_NAME (${GPU_MEM}MB)"
else
    export NVIDIA_VISIBLE_DEVICES=0
    print_warning "Using GPU 0 by default"
fi

# Create directories
print_info "Creating directories..."
mkdir -p uploads outputs tmp logs templates
print_success "Directories created"

echo ""

# Step 4: Build Docker Image
print_step "Step 4/6: Building Docker Image"
echo "─────────────────────────────────────────────────────────────"

print_info "Building image (this may take 5-10 minutes)..."
docker-compose build

if [ $? -eq 0 ]; then
    print_success "Docker image built successfully"
else
    print_error "Failed to build Docker image"
    exit 1
fi

echo ""

# Step 5: Start Service
print_step "Step 5/6: Starting Service"
echo "─────────────────────────────────────────────────────────────"

# Stop existing containers
print_info "Stopping existing containers..."
docker-compose down 2>/dev/null || true

# Start new containers
print_info "Starting containers..."
docker-compose up -d

if [ $? -eq 0 ]; then
    print_success "Containers started"
else
    print_error "Failed to start containers"
    exit 1
fi

# Wait for service
print_info "Waiting for service to be ready..."
RETRY_COUNT=0
MAX_RETRIES=60

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if curl -sf http://localhost:${PORT:-8000}/health > /dev/null 2>&1; then
        print_success "Service is ready!"
        break
    fi
    sleep 2
    RETRY_COUNT=$((RETRY_COUNT+1))
    echo -n "."
done

echo ""

if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
    print_error "Service failed to start within timeout"
    print_info "Check logs: docker-compose logs"
    exit 1
fi

echo ""

# Step 6: Run Tests
print_step "Step 6/6: Running API Tests"
echo "─────────────────────────────────────────────────────────────"

PORT=${PORT:-8000}

# Test health
print_info "Testing health endpoint..."
if curl -sf "http://localhost:$PORT/health" > /dev/null; then
    print_success "✓ Health check passed"
else
    print_error "✗ Health check failed"
fi

# Test GPU status
print_info "Testing GPU status endpoint..."
if curl -sf "http://localhost:$PORT/api/gpu/status" > /dev/null; then
    print_success "✓ GPU status endpoint working"
else
    print_error "✗ GPU status endpoint failed"
fi

# Test UI
print_info "Testing UI interface..."
if curl -sf "http://localhost:$PORT/" > /dev/null; then
    print_success "✓ UI interface accessible"
else
    print_error "✗ UI interface not accessible"
fi

# Test API docs
print_info "Testing API documentation..."
if curl -sf "http://localhost:$PORT/docs" > /dev/null; then
    print_success "✓ API documentation accessible"
else
    print_error "✗ API documentation not accessible"
fi

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║                                                            ║"
echo "║              🎉 Deployment Completed Successfully!         ║"
echo "║                                                            ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "📍 Service Information:"
echo "   ├─ URL: http://0.0.0.0:$PORT"
echo "   ├─ UI: http://0.0.0.0:$PORT"
echo "   ├─ API Docs: http://0.0.0.0:$PORT/docs"
echo "   └─ Health: http://0.0.0.0:$PORT/health"
echo ""
echo "🎮 GPU Information:"
echo "   ├─ GPU ID: $GPU_ID"
echo "   ├─ GPU Name: $GPU_NAME"
echo "   └─ VRAM: ${GPU_MEM}MB"
echo ""
echo "📂 Model Configuration:"
echo "   ├─ Data Root: $DATA_ROOT"
echo "   └─ Config: $CFG_PKL"
echo ""
echo "🔧 Management Commands:"
echo "   ├─ View logs: docker-compose logs -f"
echo "   ├─ Stop service: docker-compose down"
echo "   ├─ Restart: docker-compose restart"
echo "   └─ Run tests: ./test_api.sh"
echo ""
echo "📖 Documentation: ./DEPLOYMENT.md"
echo ""
print_success "Ready to generate talking head videos!"
echo ""

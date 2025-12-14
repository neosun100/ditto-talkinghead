#!/bin/bash

# ===================================
# Ditto TalkingHead - One-Click Startup Script
# ===================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print with color
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [ "$EUID" -eq 0 ]; then
    print_warning "Running as root. Consider using a non-root user for better security."
fi

# Print banner
echo "========================================="
echo "  Ditto TalkingHead - Startup Script"
echo "========================================="
echo ""

# Check Docker installation
print_info "Checking Docker installation..."
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi
print_success "Docker is installed."

# Check Docker Compose installation
print_info "Checking Docker Compose installation..."
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    print_error "Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi
print_success "Docker Compose is installed."

# Check NVIDIA Docker runtime
print_info "Checking NVIDIA Docker runtime..."
if ! docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi &> /dev/null; then
    print_error "NVIDIA Docker runtime is not available. Please install nvidia-docker2."
    exit 1
fi
print_success "NVIDIA Docker runtime is available."

# Check if .env file exists
if [ ! -f .env ]; then
    print_warning ".env file not found. Creating from .env.example..."
    cp .env.example .env
    print_success "Created .env file. Please review and adjust settings if needed."
fi

# Load environment variables
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Auto-select the least used GPU
print_info "Auto-selecting the least used GPU..."
if command -v nvidia-smi &> /dev/null; then
    # Get GPU with least memory usage
    GPU_ID=$(nvidia-smi --query-gpu=index,memory.used --format=csv,noheader,nounits | \
             sort -t',' -k2 -n | head -1 | cut -d',' -f1)

    if [ -z "$GPU_ID" ]; then
        print_warning "Could not detect GPU. Using GPU 0 by default."
        GPU_ID=0
    fi

    export NVIDIA_VISIBLE_DEVICES=$GPU_ID

    # Get GPU info
    GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader,nounits -i $GPU_ID)
    GPU_MEM_USED=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits -i $GPU_ID)
    GPU_MEM_TOTAL=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits -i $GPU_ID)

    print_success "Selected GPU $GPU_ID: $GPU_NAME (${GPU_MEM_USED}MB / ${GPU_MEM_TOTAL}MB used)"
else
    print_warning "nvidia-smi not found. Using GPU 0 by default."
    export NVIDIA_VISIBLE_DEVICES=0
fi

# Check if checkpoints directory exists
print_info "Checking model checkpoints..."
if [ ! -d "./checkpoints" ]; then
    print_error "Checkpoints directory not found."
    print_info "Please download checkpoints from HuggingFace:"
    print_info "  git lfs install"
    print_info "  git clone https://huggingface.co/digital-avatar/ditto-talkinghead checkpoints"
    exit 1
fi
print_success "Checkpoints directory found."

# Check if required checkpoint files exist
DATA_ROOT=${DATA_ROOT:-"./checkpoints/ditto_trt_Ampere_Plus"}
CFG_PKL=${CFG_PKL:-"./checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl"}

if [ ! -d "$DATA_ROOT" ]; then
    print_error "Model directory not found: $DATA_ROOT"
    print_info "Please check your DATA_ROOT setting in .env"
    exit 1
fi

if [ ! -f "$CFG_PKL" ]; then
    print_error "Config file not found: $CFG_PKL"
    print_info "Please check your CFG_PKL setting in .env"
    exit 1
fi

print_success "Model files verified."

# Create necessary directories
print_info "Creating necessary directories..."
mkdir -p uploads outputs tmp logs
print_success "Directories created."

# Check port availability
PORT=${PORT:-8000}
print_info "Checking if port $PORT is available..."
if lsof -Pi :$PORT -sTCP:LISTEN -t >/dev/null 2>&1 || ss -tuln | grep -q ":$PORT "; then
    print_error "Port $PORT is already in use. Please change PORT in .env"
    print_info "Currently used ports:"
    ss -tuln | grep LISTEN | awk '{print $5}' | awk -F: '{print $NF}' | sort -n | uniq
    exit 1
fi
print_success "Port $PORT is available."

# Stop existing containers
print_info "Stopping existing containers..."
docker-compose down 2>/dev/null || true

# Build and start containers
print_info "Building Docker image..."
docker-compose build

print_info "Starting containers..."
docker-compose up -d

# Wait for service to be ready
print_info "Waiting for service to be ready..."
RETRY_COUNT=0
MAX_RETRIES=30
while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if curl -sf http://localhost:$PORT/health > /dev/null 2>&1; then
        print_success "Service is ready!"
        break
    fi
    sleep 2
    RETRY_COUNT=$((RETRY_COUNT+1))
    echo -n "."
done

if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
    print_error "Service failed to start. Check logs with: docker-compose logs"
    exit 1
fi

echo ""
echo "========================================="
echo "  🎉 Ditto TalkingHead is Running!"
echo "========================================="
echo ""
print_success "Service URL: http://0.0.0.0:$PORT"
print_success "UI Interface: http://0.0.0.0:$PORT"
print_success "API Documentation: http://0.0.0.0:$PORT/docs"
print_success "Health Check: http://0.0.0.0:$PORT/health"
echo ""
print_info "GPU in use: GPU $GPU_ID ($GPU_NAME)"
print_info "Data root: $DATA_ROOT"
print_info "Config file: $CFG_PKL"
echo ""
print_info "To view logs: docker-compose logs -f"
print_info "To stop service: docker-compose down"
echo "========================================="

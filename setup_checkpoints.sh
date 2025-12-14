#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

echo "========================================="
echo "  Ditto TalkingHead - Checkpoint Setup"
echo "========================================="
echo ""

if [ -d "./checkpoints" ]; then
    print_warning "Checkpoints directory already exists."
    read -p "Do you want to re-download? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Skipping download."
        exit 0
    fi
    rm -rf ./checkpoints
fi

print_info "Checking git-lfs installation..."
if ! command -v git-lfs &> /dev/null; then
    print_error "git-lfs is not installed."
    print_info "Installing git-lfs..."
    
    if command -v apt-get &> /dev/null; then
        sudo apt-get update && sudo apt-get install -y git-lfs
    elif command -v yum &> /dev/null; then
        sudo yum install -y git-lfs
    else
        print_error "Please install git-lfs manually: https://git-lfs.github.com/"
        exit 1
    fi
fi

git lfs install
print_success "git-lfs is ready."

print_info "Downloading checkpoints from HuggingFace..."
print_warning "This will download ~10GB of data. Please be patient..."

git clone https://huggingface.co/digital-avatar/ditto-talkinghead checkpoints

if [ $? -eq 0 ]; then
    print_success "Checkpoints downloaded successfully!"
    
    print_info "Verifying checkpoint structure..."
    
    if [ -d "./checkpoints/ditto_trt_Ampere_Plus" ] && \
       [ -d "./checkpoints/ditto_cfg" ] && \
       [ -f "./checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl" ]; then
        print_success "All required files are present."
    else
        print_error "Some checkpoint files are missing. Please check the download."
        exit 1
    fi
else
    print_error "Failed to download checkpoints."
    exit 1
fi

echo ""
echo "========================================="
print_success "Setup completed successfully!"
echo "========================================="

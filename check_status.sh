#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[!]${NC} $1"; }

echo "════════════════════════════════════════════════════════"
echo "  Ditto TalkingHead - Status Check"
echo "════════════════════════════════════════════════════════"
echo ""

# Check Docker
echo "🐳 Docker Status:"
if command -v docker &> /dev/null; then
    print_success "Docker installed: $(docker --version | grep -oP '\d+\.\d+\.\d+' | head -1)"
else
    print_error "Docker not installed"
fi

# Check Docker Compose
if command -v docker-compose &> /dev/null || docker compose version &> /dev/null; then
    print_success "Docker Compose installed"
else
    print_error "Docker Compose not installed"
fi

# Check NVIDIA Docker
if docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi &> /dev/null 2>&1; then
    print_success "NVIDIA Docker runtime available"
else
    print_error "NVIDIA Docker runtime not available"
fi

echo ""

# Check GPU
echo "🎮 GPU Status:"
if command -v nvidia-smi &> /dev/null; then
    nvidia-smi --query-gpu=index,name,memory.total,memory.used,memory.free --format=csv,noheader | while read line; do
        print_info "$line"
    done
else
    print_error "nvidia-smi not found"
fi

echo ""

# Check Checkpoints
echo "📦 Checkpoints:"
if [ -d "./checkpoints" ]; then
    print_success "Checkpoints directory exists"
    
    if [ -d "./checkpoints/ditto_trt_Ampere_Plus" ]; then
        print_success "TensorRT models found"
    else
        print_error "TensorRT models missing"
    fi
    
    if [ -f "./checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl" ]; then
        print_success "Config file found"
    else
        print_error "Config file missing"
    fi
    
    SIZE=$(du -sh ./checkpoints 2>/dev/null | cut -f1)
    print_info "Total size: $SIZE"
else
    print_error "Checkpoints directory not found"
    print_warning "Run: ./setup_checkpoints.sh"
fi

echo ""

# Check Files
echo "📁 Project Files:"
FILES=("Dockerfile" "docker-compose.yml" "app.py" "start.sh" ".env" "templates/index.html")
for file in "${FILES[@]}"; do
    if [ -f "$file" ]; then
        print_success "$file"
    else
        print_error "$file missing"
    fi
done

echo ""

# Check Container
echo "🐋 Container Status:"
CONTAINER=$(docker ps -a --filter "name=ditto" --format "{{.Names}}" 2>/dev/null)
if [ -n "$CONTAINER" ]; then
    STATUS=$(docker ps --filter "name=ditto" --format "{{.Status}}" 2>/dev/null)
    if [ -n "$STATUS" ]; then
        print_success "Container running: $STATUS"
    else
        print_warning "Container exists but not running"
        print_info "Start with: docker-compose up -d"
    fi
else
    print_warning "No container found"
    print_info "Deploy with: ./deploy.sh"
fi

echo ""

# Check Service
echo "🌐 Service Status:"
PORT=${PORT:-8000}

if curl -sf "http://localhost:$PORT/health" > /dev/null 2>&1; then
    print_success "Service is running on port $PORT"
    
    # Get health info
    HEALTH=$(curl -s "http://localhost:$PORT/health" 2>/dev/null)
    if [ -n "$HEALTH" ]; then
        echo "$HEALTH" | python3 -m json.tool 2>/dev/null || echo "$HEALTH"
    fi
else
    print_error "Service not responding on port $PORT"
fi

echo ""

# Summary
echo "════════════════════════════════════════════════════════"
echo "📊 Summary:"
echo ""

READY=true

if [ ! -d "./checkpoints" ]; then
    print_warning "Checkpoints not downloaded"
    echo "   → Run: ./setup_checkpoints.sh"
    READY=false
fi

if [ -z "$CONTAINER" ]; then
    print_warning "Container not deployed"
    echo "   → Run: ./deploy.sh"
    READY=false
elif [ -z "$STATUS" ]; then
    print_warning "Container not running"
    echo "   → Run: docker-compose up -d"
    READY=false
fi

if ! curl -sf "http://localhost:$PORT/health" > /dev/null 2>&1; then
    print_warning "Service not accessible"
    echo "   → Check logs: docker-compose logs -f"
    READY=false
fi

if [ "$READY" = true ]; then
    echo ""
    print_success "System is fully operational!"
    echo ""
    echo "Access points:"
    echo "  • UI: http://localhost:$PORT"
    echo "  • API Docs: http://localhost:$PORT/docs"
    echo "  • Health: http://localhost:$PORT/health"
else
    echo ""
    print_warning "System needs setup/configuration"
fi

echo ""
echo "════════════════════════════════════════════════════════"

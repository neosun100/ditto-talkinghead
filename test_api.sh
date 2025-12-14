#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

API_URL="${API_URL:-http://localhost:8000}"

echo "========================================="
echo "  Ditto TalkingHead - API Test Suite"
echo "========================================="
echo ""
print_info "Testing API at: $API_URL"
echo ""

# Test 1: Health Check
print_info "Test 1: Health Check"
if curl -sf "$API_URL/health" > /dev/null; then
    print_success "✓ Health check passed"
    curl -s "$API_URL/health" | python3 -m json.tool
else
    print_error "✗ Health check failed"
    exit 1
fi
echo ""

# Test 2: GPU Status
print_info "Test 2: GPU Status"
if curl -sf "$API_URL/api/gpu/status" > /dev/null; then
    print_success "✓ GPU status endpoint working"
    curl -s "$API_URL/api/gpu/status" | python3 -m json.tool
else
    print_error "✗ GPU status endpoint failed"
fi
echo ""

# Test 3: API Documentation
print_info "Test 3: API Documentation"
if curl -sf "$API_URL/docs" > /dev/null; then
    print_success "✓ API documentation accessible"
else
    print_error "✗ API documentation not accessible"
fi
echo ""

# Test 4: UI Interface
print_info "Test 4: UI Interface"
if curl -sf "$API_URL/" > /dev/null; then
    print_success "✓ UI interface accessible"
else
    print_error "✗ UI interface not accessible"
fi
echo ""

# Test 5: Generate Video (if example files exist)
if [ -f "./example/audio.wav" ] && [ -f "./example/image.png" ]; then
    print_info "Test 5: Video Generation"
    
    RESPONSE=$(curl -s -X POST "$API_URL/api/generate" \
        -F "audio=@./example/audio.wav" \
        -F "image=@./example/image.png" \
        -F "max_size=1920" \
        -F "crop_scale=2.3" \
        -F "emo=4")
    
    TASK_ID=$(echo $RESPONSE | python3 -c "import sys, json; print(json.load(sys.stdin).get('task_id', ''))" 2>/dev/null)
    
    if [ -n "$TASK_ID" ]; then
        print_success "✓ Task created: $TASK_ID"
        
        print_info "Monitoring task progress..."
        for i in {1..60}; do
            sleep 2
            STATUS=$(curl -s "$API_URL/api/status/$TASK_ID" | python3 -c "import sys, json; print(json.load(sys.stdin).get('status', ''))" 2>/dev/null)
            
            if [ "$STATUS" = "completed" ]; then
                print_success "✓ Video generation completed!"
                print_info "Download URL: $API_URL/api/download/$TASK_ID"
                break
            elif [ "$STATUS" = "failed" ]; then
                print_error "✗ Video generation failed"
                curl -s "$API_URL/api/status/$TASK_ID" | python3 -m json.tool
                break
            else
                echo -n "."
            fi
        done
        echo ""
    else
        print_error "✗ Failed to create task"
        echo $RESPONSE | python3 -m json.tool
    fi
else
    print_info "Test 5: Skipped (example files not found)"
fi
echo ""

echo "========================================="
print_success "API Test Suite Completed"
echo "========================================="

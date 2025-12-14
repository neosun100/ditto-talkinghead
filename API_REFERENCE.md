# 📡 Ditto TalkingHead - API 完整参考文档

## 🌐 基础信息

**Base URL**: `http://localhost:8000`  
**Content-Type**: `multipart/form-data` (文件上传)  
**Response Format**: `application/json`

---

## 📋 API 端点列表

### 1. 健康检查
### 2. 生成视频 ⭐ (核心接口)
### 3. 查询任务状态
### 4. 下载生成结果
### 5. GPU 状态查询
### 6. GPU 强制卸载

---

## 🔍 详细接口说明

### 1️⃣ 健康检查

**端点**: `GET /health`

**描述**: 检查服务健康状态、GPU 信息和配置

**请求示例**:
```bash
curl http://localhost:8000/health
```

**响应示例**:
```json
{
  "status": "healthy",
  "timestamp": 1702540800.123,
  "gpu_manager": {
    "model_loaded": true,
    "last_access": 1702540795.456,
    "idle_timeout": 60
  },
  "gpu_info": {
    "gpu_count": 4,
    "gpus": [
      {
        "id": 0,
        "name": "NVIDIA L40S",
        "memory_total": 46068,
        "memory_used": 8225,
        "memory_free": 37843
      }
    ]
  },
  "config": {
    "data_root": "./checkpoints/ditto_trt_Ampere_Plus",
    "cfg_pkl": "./checkpoints/ditto_cfg/v0.4_hubert_cfg_trt.pkl"
  }
}
```

---

### 2️⃣ 生成视频 ⭐ (核心接口)

**端点**: `POST /api/generate`

**描述**: 上传音频和图像，生成说话人视频

**Content-Type**: `multipart/form-data`

#### 📥 请求参数

| 参数名 | 类型 | 必填 | 默认值 | 说明 |
|--------|------|------|--------|------|
| `audio` | File | ✅ 是 | - | 音频文件 (WAV, MP3, FLAC, OGG, M4A) |
| `image` | File | ✅ 是 | - | 源图像文件 (PNG, JPG, JPEG, WEBP) |
| `max_size` | Integer | ❌ 否 | 1920 | 最大图像尺寸 (512-4096) |
| `crop_scale` | Float | ❌ 否 | 2.3 | 人脸裁剪缩放比例 (1.0-5.0) |
| `emo` | Integer | ❌ 否 | 4 | 情感参数 (0-7，4=中性) |
| `fade_in` | Integer | ❌ 否 | -1 | 淡入帧数 (-1=禁用，0-100) |
| `fade_out` | Integer | ❌ 否 | -1 | 淡出帧数 (-1=禁用，0-100) |

#### 📤 参数详解

**`audio` (音频文件)**
- 支持格式: WAV, MP3, FLAC, OGG, M4A
- 推荐: 16kHz 采样率的 WAV 文件
- 最大大小: 500MB
- 说明: 生成的视频长度由音频长度决定

**`image` (图像文件)**
- 支持格式: PNG, JPG, JPEG, WEBP
- 推荐: 正面人脸照片，清晰度高
- 最大大小: 500MB
- 说明: 人脸应占据图像的主要部分

**`max_size` (最大尺寸)**
- 范围: 512 - 4096
- 默认: 1920
- 说明: 输出视频的最大分辨率
- 建议:
  - 512-1280: 快速预览
  - 1920: 标准高清 (推荐)
  - 2560-4096: 超高清 (需要更多 VRAM)

**`crop_scale` (裁剪比例)**
- 范围: 1.0 - 5.0
- 默认: 2.3
- 说明: 人脸区域的裁剪缩放倍数
- 建议:
  - 1.5-2.0: 包含更多背景
  - 2.3: 标准人脸特写 (推荐)
  - 3.0-5.0: 更紧密的人脸特写

**`emo` (情感参数)**
- 范围: 0 - 7
- 默认: 4 (中性)
- 说明: 控制表情的情感强度
- 对应关系:
  - 0-1: 悲伤/低落
  - 2-3: 平静/严肃
  - 4: 中性 (推荐)
  - 5-6: 愉悦/微笑
  - 7: 兴奋/夸张

**`fade_in` (淡入帧数)**
- 范围: -1 (禁用) 或 0-100
- 默认: -1
- 说明: 视频开始时的淡入效果帧数
- 建议: 10-30 帧 (约 0.4-1.2 秒)

**`fade_out` (淡出帧数)**
- 范围: -1 (禁用) 或 0-100
- 默认: -1
- 说明: 视频结束时的淡出效果帧数
- 建议: 10-30 帧 (约 0.4-1.2 秒)

#### 📝 请求示例

**cURL (基础)**:
```bash
curl -X POST http://localhost:8000/api/generate \
  -F "audio=@./audio.wav" \
  -F "image=@./photo.png"
```

**cURL (完整参数)**:
```bash
curl -X POST http://localhost:8000/api/generate \
  -F "audio=@./audio.wav" \
  -F "image=@./photo.png" \
  -F "max_size=1920" \
  -F "crop_scale=2.3" \
  -F "emo=5" \
  -F "fade_in=20" \
  -F "fade_out=20"
```

**Python**:
```python
import requests

url = "http://localhost:8000/api/generate"

files = {
    'audio': open('audio.wav', 'rb'),
    'image': open('photo.png', 'rb')
}

data = {
    'max_size': 1920,
    'crop_scale': 2.3,
    'emo': 5,
    'fade_in': 20,
    'fade_out': 20
}

response = requests.post(url, files=files, data=data)
result = response.json()
print(f"Task ID: {result['task_id']}")
```

**JavaScript (Fetch)**:
```javascript
const formData = new FormData();
formData.append('audio', audioFile);
formData.append('image', imageFile);
formData.append('max_size', '1920');
formData.append('crop_scale', '2.3');
formData.append('emo', '5');

fetch('http://localhost:8000/api/generate', {
  method: 'POST',
  body: formData
})
.then(res => res.json())
.then(data => console.log('Task ID:', data.task_id));
```

#### ✅ 成功响应

**状态码**: `200 OK`

```json
{
  "task_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "pending",
  "message": "Task created successfully. Use /api/status/<task_id> to check progress."
}
```

#### ❌ 错误响应

**状态码**: `400 Bad Request`
```json
{
  "error": "Both audio and image files are required"
}
```

**状态码**: `400 Bad Request`
```json
{
  "error": "Invalid audio format. Allowed: {'wav', 'mp3', 'flac', 'ogg', 'm4a'}"
}
```

---

### 3️⃣ 查询任务状态

**端点**: `GET /api/status/{task_id}`

**描述**: 查询视频生成任务的状态和进度

**请求示例**:
```bash
curl http://localhost:8000/api/status/550e8400-e29b-41d4-a716-446655440000
```

**响应示例 (处理中)**:
```json
{
  "task_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "processing",
  "progress": 50,
  "created_at": 1702540800.123,
  "started_at": 1702540802.456,
  "audio_path": "/app/uploads/550e8400_audio.wav",
  "image_path": "/app/uploads/550e8400_photo.png",
  "output_path": "/app/outputs/550e8400_output.mp4",
  "params": {
    "max_size": 1920,
    "crop_scale": 2.3,
    "emo": 5,
    "fade_in": 20,
    "fade_out": 20
  },
  "error": null
}
```

**响应示例 (完成)**:
```json
{
  "task_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "completed",
  "progress": 100,
  "created_at": 1702540800.123,
  "started_at": 1702540802.456,
  "completed_at": 1702540825.789,
  "download_url": "/api/download/550e8400-e29b-41d4-a716-446655440000",
  "params": {...},
  "error": null
}
```

**状态值说明**:
- `pending`: 等待处理
- `processing`: 正在生成
- `completed`: 生成完成
- `failed`: 生成失败

---

### 4️⃣ 下载生成结果

**端点**: `GET /api/download/{task_id}`

**描述**: 下载生成的视频文件

**请求示例**:
```bash
# 直接下载
curl -O http://localhost:8000/api/download/550e8400-e29b-41d4-a716-446655440000

# 或在浏览器中打开
# http://localhost:8000/api/download/550e8400-e29b-41d4-a716-446655440000
```

**响应**: MP4 视频文件 (Content-Type: video/mp4)

---

### 5️⃣ GPU 状态查询

**端点**: `GET /api/gpu/status`

**描述**: 查询 GPU 和模型加载状态

**请求示例**:
```bash
curl http://localhost:8000/api/gpu/status
```

**响应示例**:
```json
{
  "model_loaded": true,
  "last_access_time": 1702540820.123,
  "idle_timeout": 60,
  "time_since_last_access": 5.5
}
```

---

### 6️⃣ GPU 强制卸载

**端点**: `POST /api/gpu/offload`

**描述**: 强制从 GPU 卸载模型，释放显存

**请求示例**:
```bash
curl -X POST http://localhost:8000/api/gpu/offload
```

**响应示例**:
```json
{
  "message": "Model offloaded successfully"
}
```

---

## 🔄 完整工作流示例

### Python 完整示例

```python
import requests
import time

# 1. 生成视频
print("📤 上传文件并创建任务...")
files = {
    'audio': open('audio.wav', 'rb'),
    'image': open('photo.png', 'rb')
}
data = {
    'max_size': 1920,
    'crop_scale': 2.3,
    'emo': 5,
    'fade_in': 20,
    'fade_out': 20
}

response = requests.post('http://localhost:8000/api/generate', files=files, data=data)
result = response.json()
task_id = result['task_id']
print(f"✅ 任务创建成功: {task_id}")

# 2. 轮询状态
print("⏳ 等待生成完成...")
while True:
    status_response = requests.get(f'http://localhost:8000/api/status/{task_id}')
    status = status_response.json()
    
    if status['status'] == 'completed':
        print(f"✅ 生成完成！耗时: {status['completed_at'] - status['created_at']:.2f} 秒")
        break
    elif status['status'] == 'failed':
        print(f"❌ 生成失败: {status['error']}")
        break
    else:
        print(f"⏳ 状态: {status['status']}, 进度: {status['progress']}%")
        time.sleep(2)

# 3. 下载结果
print("⬇️ 下载视频...")
video_response = requests.get(f'http://localhost:8000/api/download/{task_id}')
with open('output.mp4', 'wb') as f:
    f.write(video_response.content)
print("✅ 视频已保存到 output.mp4")
```

### Bash 完整示例

```bash
#!/bin/bash

# 1. 生成视频
echo "📤 创建任务..."
RESPONSE=$(curl -s -X POST http://localhost:8000/api/generate \
  -F "audio=@audio.wav" \
  -F "image=@photo.png" \
  -F "max_size=1920" \
  -F "crop_scale=2.3" \
  -F "emo=5")

TASK_ID=$(echo $RESPONSE | python3 -c "import sys, json; print(json.load(sys.stdin)['task_id'])")
echo "✅ 任务 ID: $TASK_ID"

# 2. 轮询状态
echo "⏳ 等待生成..."
while true; do
  STATUS=$(curl -s http://localhost:8000/api/status/$TASK_ID | \
    python3 -c "import sys, json; print(json.load(sys.stdin)['status'])")
  
  if [ "$STATUS" = "completed" ]; then
    echo "✅ 生成完成！"
    break
  elif [ "$STATUS" = "failed" ]; then
    echo "❌ 生成失败"
    exit 1
  fi
  
  echo "⏳ 状态: $STATUS"
  sleep 2
done

# 3. 下载结果
echo "⬇️ 下载视频..."
curl -o output.mp4 http://localhost:8000/api/download/$TASK_ID
echo "✅ 完成！"
```

---

## ⚙️ 参数调优建议

### 场景 1: 快速预览
```json
{
  "max_size": 1280,
  "crop_scale": 2.3,
  "emo": 4,
  "fade_in": -1,
  "fade_out": -1
}
```
**特点**: 快速生成，适合测试

### 场景 2: 标准质量
```json
{
  "max_size": 1920,
  "crop_scale": 2.3,
  "emo": 4,
  "fade_in": 20,
  "fade_out": 20
}
```
**特点**: 平衡质量和速度 (推荐)

### 场景 3: 高质量输出
```json
{
  "max_size": 2560,
  "crop_scale": 2.5,
  "emo": 5,
  "fade_in": 30,
  "fade_out": 30
}
```
**特点**: 最佳质量，需要更多时间和显存

### 场景 4: 情感表达
```json
{
  "max_size": 1920,
  "crop_scale": 2.3,
  "emo": 6,
  "fade_in": 20,
  "fade_out": 20
}
```
**特点**: 增强情感表现力

---

## 🚨 错误处理

### 常见错误码

| 状态码 | 错误 | 原因 | 解决方案 |
|--------|------|------|----------|
| 400 | Missing files | 缺少音频或图像 | 确保上传两个文件 |
| 400 | Invalid format | 文件格式不支持 | 使用支持的格式 |
| 404 | Task not found | 任务 ID 不存在 | 检查 task_id |
| 500 | Internal error | 服务器错误 | 查看日志 |

### 错误处理示例

```python
try:
    response = requests.post(url, files=files, data=data)
    response.raise_for_status()
    result = response.json()
except requests.exceptions.HTTPError as e:
    print(f"HTTP 错误: {e}")
    print(f"响应内容: {e.response.json()}")
except Exception as e:
    print(f"请求失败: {e}")
```

---

## 📊 性能指标

### 处理时间估算

| 音频长度 | 分辨率 | 预计时间 (TensorRT) | 预计时间 (PyTorch) |
|----------|--------|---------------------|-------------------|
| 5 秒 | 1920 | ~8-12 秒 | ~15-20 秒 |
| 10 秒 | 1920 | ~12-18 秒 | ~20-30 秒 |
| 30 秒 | 1920 | ~25-35 秒 | ~45-60 秒 |
| 60 秒 | 1920 | ~45-60 秒 | ~80-120 秒 |

**注**: 实际时间取决于 GPU 型号和系统负载

---

## 🔗 相关链接

- **Swagger 文档**: http://localhost:8000/docs
- **健康检查**: http://localhost:8000/health
- **Web UI**: http://localhost:8000

---

## 💡 最佳实践

1. **异步处理**: 使用任务 ID 轮询，不要阻塞等待
2. **错误重试**: 实现指数退避重试机制
3. **超时设置**: 设置合理的请求超时时间
4. **参数验证**: 客户端先验证参数范围
5. **文件大小**: 控制上传文件大小，避免超时
6. **并发控制**: 避免同时提交过多任务

---

**API 版本**: v1.0.0  
**最后更新**: 2025-12-14

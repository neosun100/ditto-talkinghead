# Ditto TalkingHead - AI 驱动的数字人视频生成

[English](README.md) | [简体中文](README_CN.md) | [繁體中文](README_TW.md) | [日本語](README_JP.md)

[![Docker Hub](https://img.shields.io/docker/v/neosun/ditto-talkinghead?label=Docker%20Hub)](https://hub.docker.com/r/neosun/ditto-talkinghead)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Python](https://img.shields.io/badge/python-3.10-blue.svg)](https://www.python.org/)
[![CUDA](https://img.shields.io/badge/CUDA-12.1-green.svg)](https://developer.nvidia.com/cuda-toolkit)

> **基于运动空间扩散的可控实时数字人合成**

Ditto 是一个先进的 AI 系统，可以从单张图片和音频输入生成逼真的数字人视频。基于运动空间扩散技术，实现高质量、可控的实时视频合成。

## ✨ 功能特性

- 🎭 **单图输入** - 仅需一张人像照片即可生成数字人视频
- 🎵 **音频驱动** - 自动同步唇形与任意音频输入
- ⚡ **实时性能** - GPU 加速优化，快速推理
- 🎨 **可控生成** - 调整情绪、表情和运动参数
- 🔧 **多种接口** - REST API、Web UI 和 MCP 支持
- 🐳 **Docker 就绪** - 包含模型的一体化容器
- 🔒 **隐私优先** - 用户数据存储在宿主机，绝不保存在容器内

## 🚀 快速开始（推荐：Docker）

### 前置要求
- 支持 CUDA 的 NVIDIA GPU（12.1+）
- 安装 Docker 和 NVIDIA Container Toolkit
- 推荐 16GB+ 显存

### 一键部署

```bash
# 创建数据目录
mkdir -p /tmp/ditto/{uploads,outputs,tmp,logs}

# 使用 Docker 运行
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

### 使用 Docker Compose

1. 克隆仓库：
```bash
git clone https://github.com/neosun100/ditto-talkinghead.git
cd ditto-talkinghead
```

2. 创建数据目录：
```bash
mkdir -p /tmp/ditto/{uploads,outputs,tmp,logs}
```

3. 启动服务：
```bash
PORT=8005 docker-compose up -d
```

4. 访问服务：
- Web UI: http://localhost:8005
- API 文档: http://localhost:8005/docs
- 健康检查: http://localhost:8005/health

## 📦 Docker 镜像包含内容

`neosun/ditto-talkinghead:allinone` 镜像（45GB）包含：

- ✅ 完整的 PyTorch 模型（13GB 权重文件）
- ✅ 所有 Python 依赖（PyTorch、ONNX Runtime、MediaPipe 等）
- ✅ CUDA 12.1 + cuDNN 8 运行时
- ✅ GPU 加速预配置
- ✅ 模型预加载，即时推理
- ✅ 不包含用户数据（隐私安全）

## 🔧 配置说明

### 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `PORT` | 8000 | 服务端口 |
| `GPU_IDLE_TIMEOUT` | 0 | GPU 模型卸载超时（0=永不卸载）|
| `PRELOAD_MODEL` | true | 启动时预加载模型 |
| `DATA_ROOT` | ./checkpoints/ditto_pytorch | 模型目录 |
| `MAX_SIZE` | 1920 | 最大输出分辨率 |
| `CROP_SCALE` | 2.3 | 人脸裁剪比例 |
| `EMO` | 4 | 情绪强度（0-10）|

查看 [.env.example](.env.example) 了解所有可用选项。

### 数据卷挂载

| 宿主机路径 | 容器路径 | 用途 |
|-----------|---------|------|
| `/tmp/ditto/uploads` | `/app/uploads` | 输入音频/图片 |
| `/tmp/ditto/outputs` | `/app/outputs` | 生成的视频 |
| `/tmp/ditto/tmp` | `/app/tmp` | 临时文件 |
| `/tmp/ditto/logs` | `/app/logs` | 应用日志 |

## 📖 API 使用

### 生成视频

```bash
curl -X POST http://localhost:8005/api/generate \
  -F "audio=@audio.wav" \
  -F "image=@portrait.jpg" \
  -F "emo=5"
```

### 检查状态

```bash
curl http://localhost:8005/api/status/{task_id}
```

### 下载结果

```bash
curl -O http://localhost:8005/api/download/{task_id}
```

完整 API 文档请访问：http://localhost:8005/docs

## 🏗️ 项目结构

```
ditto-talkinghead/
├── app.py                 # Flask 主应用
├── gpu_manager.py         # GPU 资源管理
├── inference.py           # 推理流程
├── stream_pipeline_offline.py  # 流式 SDK
├── core/                  # 核心模型和工具
│   ├── models/           # 神经网络模型
│   ├── atomic_components/ # 处理组件
│   └── utils/            # 辅助函数
├── checkpoints/          # 模型权重（不在 git 中）
├── docker-compose.yml    # Docker Compose 配置
├── Dockerfile           # Docker 镜像定义
└── requirements.txt     # Python 依赖
```

## 🛠️ 技术栈

- **深度学习**: PyTorch 2.5.1, ONNX Runtime
- **计算机视觉**: OpenCV, MediaPipe, scikit-image
- **音频处理**: librosa, soundfile
- **Web 框架**: Flask 3.1.0, Flask-CORS
- **API 文档**: Flasgger (Swagger)
- **部署**: Docker, NVIDIA CUDA 12.1

## 📊 性能指标

- **推理速度**: 每个视频约 5-10 秒（取决于 GPU）
- **显存占用**: 需要约 3-5GB VRAM
- **支持的 GPU**: NVIDIA L40S, A100, RTX 4090 等
- **模型加载**: 约 5-10 秒（启动时预加载）

## 🤝 贡献指南

欢迎贡献！请随时提交 Pull Request。

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request

## 📝 更新日志

### v1.0.0 (2025-12-14)
- ✨ 首次发布，包含 Docker 一体化镜像
- ✨ PyTorch 模型支持
- ✨ GPU 模型预加载和持久化加载
- ✨ 隐私优先架构，宿主机数据卷挂载
- ✨ REST API 和 Swagger 文档
- ✨ Web UI 支持

## 📄 许可证

本项目采用 Apache-2.0 许可证 - 详见 [LICENSE](LICENSE) 文件。

## 🙏 致谢

本实现基于：
- [Ditto 论文](https://arxiv.org/abs/2411.19509) - 基于运动空间扩散的可控实时数字人合成
- [S2G-MDDiffusion](https://github.com/thuhcsi/S2G-MDDiffusion)
- [LivePortrait](https://github.com/KwaiVGI/LivePortrait)

## 📧 引用

如果您觉得这项工作有用，请引用：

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

## 📱 关注我们

![公众号](https://img.aws.xin/uPic/扫码_搜索联合传播样式-标准色版.png)

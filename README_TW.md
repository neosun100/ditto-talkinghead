# Ditto TalkingHead - AI 驅動的數位人影片生成

[English](README.md) | [简体中文](README_CN.md) | [繁體中文](README_TW.md) | [日本語](README_JP.md)

> **基於運動空間擴散的可控即時數位人合成**

Ditto 是一個先進的 AI 系統，可以從單張圖片和音訊輸入生成逼真的數位人影片。

## 🚀 快速開始（推薦：Docker）

```bash
# 建立資料目錄
mkdir -p /tmp/ditto/{uploads,outputs,tmp,logs}

# 使用 Docker 執行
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

詳細文檔請參閱 [README_CN.md](README_CN.md)（簡體中文）或 [README.md](README.md)（英文）。

## ⭐ Star History

[![Star History Chart](https://api.star-history.com/svg?repos=neosun100/ditto-talkinghead&type=Date)](https://star-history.com/#neosun100/ditto-talkinghead&Date)

## 📱 關注我們

![公眾號](https://img.aws.xin/uPic/扫码_搜索联合传播样式-标准色版.png)

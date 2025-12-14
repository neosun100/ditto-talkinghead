# Ditto TalkingHead - AI駆動のトーキングヘッド動画生成

[English](README.md) | [简体中文](README_CN.md) | [繁體中文](README_TW.md) | [日本語](README_JP.md)

> **モーション空間拡散による制御可能なリアルタイムトーキングヘッド合成**

Dittoは、1枚の画像と音声入力からリアルなトーキングヘッド動画を生成する最先端のAIシステムです。

## 🚀 クイックスタート（推奨：Docker）

```bash
# データディレクトリを作成
mkdir -p /tmp/ditto/{uploads,outputs,tmp,logs}

# Dockerで実行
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

詳細なドキュメントは [README.md](README.md)（英語）または [README_CN.md](README_CN.md)（中国語）をご覧ください。

## ⭐ Star History

[![Star History Chart](https://api.star-history.com/svg?repos=neosun100/ditto-talkinghead&type=Date)](https://star-history.com/#neosun100/ditto-talkinghead&Date)

## 📱 フォローする

![公众号](https://img.aws.xin/uPic/扫码_搜索联合传播样式-标准色版.png)

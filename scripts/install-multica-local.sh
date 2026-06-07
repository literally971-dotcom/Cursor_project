#!/usr/bin/env bash
# Install Multica self-host stack on YOUR local machine (macOS/Linux).
# Run this in your own terminal — not inside a remote Cloud Agent VM.
set -euo pipefail

echo "Multica 本机安装脚本"
echo "===================="
echo ""

if ! command -v docker >/dev/null 2>&1; then
  echo "错误: 未检测到 Docker。请先安装 Docker Desktop / Docker Engine:"
  echo "  https://docs.docker.com/get-docker/"
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "错误: Docker 已安装但未运行。请先启动 Docker。"
  exit 1
fi

echo "Step 1/3: 安装 Multica CLI + 自托管服务端..."
curl -fsSL https://raw.githubusercontent.com/multica-ai/multica/main/scripts/install.sh | bash -s -- --with-server

export PATH="$HOME/.local/bin:${PATH:-}"

if ! command -v cursor-agent >/dev/null 2>&1; then
  echo ""
  echo "提示: 未检测到 cursor-agent。如需本地执行 AI 任务，请安装:"
  echo "  curl -fsSL https://cursor.com/install | bash"
fi

echo ""
echo "Step 2/3: 配置 CLI 并登录..."
multica setup self-host || multica login

echo ""
echo "Step 3/3: 启动 daemon..."
multica daemon start || true
multica daemon status || true

echo ""
echo "完成! 在浏览器打开: http://localhost:3000"
echo "停止服务: curl -fsSL https://raw.githubusercontent.com/multica-ai/multica/main/scripts/install.sh | bash -s -- --stop"

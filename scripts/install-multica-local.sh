#!/usr/bin/env bash
# Install Multica self-host on YOUR local machine (macOS / Linux).
#
# Usage (run in your own terminal, not a remote Cloud Agent VM):
#   curl -fsSL https://raw.githubusercontent.com/literally971-dotcom/Cursor_project/cursor/multica-local-install-b66f/scripts/install-multica-local.sh | bash
#
# Or after cloning this repo:
#   bash scripts/install-multica-local.sh
set -euo pipefail

BOLD='\033[1m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
RESET='\033[0m'

info()  { printf "${BOLD}${CYAN}==> %s${RESET}\n" "$*"; }
ok()    { printf "${BOLD}${GREEN}✓ %s${RESET}\n" "$*"; }
warn()  { printf "${BOLD}${YELLOW}⚠ %s${RESET}\n" "$*" >&2; }
fail()  { printf "${BOLD}${RED}✗ %s${RESET}\n" "$*" >&2; exit 1; }

port_in_use() {
  local port="$1"
  if command -v lsof >/dev/null 2>&1; then
    lsof -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1
  elif command -v ss >/dev/null 2>&1; then
    ss -tln | grep -q ":${port} "
  else
    return 1
  fi
}

ensure_path() {
  local bin_dir="$HOME/.local/bin"
  mkdir -p "$bin_dir"
  case ":${PATH:-}:" in
    *:"$bin_dir":*) ;;
    *)
      export PATH="$bin_dir:$PATH"
      for rc in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile"; do
        if [ -f "$rc" ] && ! grep -qF "$bin_dir" "$rc"; then
          printf '\n# Added by Multica installer\nexport PATH="%s:$PATH"\n' "$bin_dir" >> "$rc"
          ok "已将 $bin_dir 加入 $rc"
        fi
      done
      ;;
  esac
}

wait_for_backend() {
  local port="${1:-8080}"
  info "等待后端就绪 (http://localhost:${port}/health)..."
  for i in $(seq 1 60); do
    if curl -sf "http://127.0.0.1:${port}/health" >/dev/null 2>&1; then
      ok "后端已就绪"
      return 0
    fi
    sleep 2
  done
  fail "后端启动超时。查看日志: cd ~/.multica/server && docker compose -f docker-compose.selfhost.yml logs backend"
}

printf "\n${BOLD}Multica 本机安装${RESET}\n\n"

case "$(uname -s)" in
  Darwin) OS_NAME="macOS" ;;
  Linux)  OS_NAME="Linux" ;;
  *)
    fail "此脚本仅支持 macOS / Linux。Windows 请用 PowerShell:
  irm https://raw.githubusercontent.com/multica-ai/multica/main/scripts/install.ps1 | iex"
    ;;
esac
info "检测到系统: $OS_NAME ($(uname -m))"

# --- Docker ---
if ! command -v docker >/dev/null 2>&1; then
  fail "未检测到 Docker。请先安装并启动:
  macOS: https://docs.docker.com/desktop/setup/install/mac-install/
  Linux: https://docs.docker.com/engine/install/"
fi

if ! docker info >/dev/null 2>&1; then
  fail "Docker 已安装但未运行。请先启动 Docker Desktop / dockerd。"
fi
ok "Docker 可用"

for p in 3000 8080; do
  if port_in_use "$p"; then
    warn "端口 ${p} 已被占用，安装可能失败。可先释放该端口后重试。"
  fi
done

# --- Step 1: Server + CLI ---
info "Step 1/4: 安装 Multica 服务端 + CLI..."
curl -fsSL https://raw.githubusercontent.com/multica-ai/multica/main/scripts/install.sh | bash -s -- --with-server

ensure_path

if ! command -v multica >/dev/null 2>&1; then
  fail "multica CLI 安装后未在 PATH 中找到。请重新打开终端后重试。"
fi
ok "multica $(multica version 2>/dev/null | awk '{print $2}')"

wait_for_backend 8080

# --- Step 2: cursor-agent (optional but recommended) ---
info "Step 2/4: 检查 AI Agent CLI..."
if command -v cursor-agent >/dev/null 2>&1; then
  ok "cursor-agent 已安装 ($(cursor-agent --version 2>/dev/null || echo ok))"
elif command -v claude >/dev/null 2>&1 || command -v codex >/dev/null 2>&1; then
  ok "已检测到其他 agent CLI"
else
  warn "未检测到 agent CLI。安装 cursor-agent 后可执行本地 AI 任务:"
  echo "  curl -fsSL https://cursor.com/install | bash"
  echo "  然后重新打开终端，执行: multica daemon restart"
fi

# --- Step 3: CLI setup ---
info "Step 3/4: 配置 CLI（将打开浏览器登录）..."
echo ""
echo "  若浏览器未自动打开，请手动访问 http://localhost:3000/login"
echo "  未配置邮件时，验证码在后端日志中:"
echo "    cd ~/.multica/server && docker compose -f docker-compose.selfhost.yml logs backend | grep 'Verification code'"
echo ""
if ! multica setup self-host; then
  warn "自动配置未完成，请手动执行: multica setup self-host"
fi

# --- Step 4: Daemon ---
info "Step 4/4: 启动 daemon..."
if multica daemon start 2>/dev/null; then
  ok "daemon 已启动"
else
  warn "daemon 未启动（通常因缺少 agent CLI）。安装 cursor-agent 后执行:"
  echo "  multica daemon start && multica daemon status"
fi

multica daemon status 2>/dev/null || true

printf "\n${BOLD}${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}\n"
printf "${BOLD}${GREEN}  Multica 本机安装完成${RESET}\n"
printf "${BOLD}${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}\n\n"
printf "  ${BOLD}Web UI:${RESET}  http://localhost:3000\n"
printf "  ${BOLD}API:${RESET}     http://localhost:8080\n"
printf "  ${BOLD}数据目录:${RESET} ~/.multica/server\n\n"
printf "  ${BOLD}常用命令:${RESET}\n"
printf "    multica daemon status     # 查看 daemon\n"
printf "    multica workspace list    # 查看工作区\n"
printf "    multica daemon restart    # 重启 daemon\n\n"
printf "  ${BOLD}停止服务:${RESET}\n"
printf "    curl -fsSL https://raw.githubusercontent.com/multica-ai/multica/main/scripts/install.sh | bash -s -- --stop\n\n"

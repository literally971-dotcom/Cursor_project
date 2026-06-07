# Install Multica self-host on Windows (PowerShell).
# Run in an elevated or normal PowerShell on YOUR local machine.
$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "Multica 本机安装 (Windows)" -ForegroundColor Cyan
Write-Host ""

# Docker check
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "错误: 未检测到 Docker。请先安装 Docker Desktop:" -ForegroundColor Red
    Write-Host "  https://docs.docker.com/desktop/setup/install/windows-install/"
    exit 1
}
try {
    docker info | Out-Null
} catch {
    Write-Host "错误: Docker 未运行。请先启动 Docker Desktop。" -ForegroundColor Red
    exit 1
}
Write-Host "✓ Docker 可用" -ForegroundColor Green

Write-Host "==> 安装 Multica CLI + 服务端..." -ForegroundColor Cyan
irm https://raw.githubusercontent.com/multica-ai/multica/main/scripts/install.ps1 | iex

Write-Host ""
Write-Host "==> 配置 CLI（将打开浏览器登录）..." -ForegroundColor Cyan
multica setup self-host

Write-Host ""
Write-Host "==> 启动 daemon..." -ForegroundColor Cyan
multica daemon start
multica daemon status

Write-Host ""
Write-Host "完成! 打开 http://localhost:3000" -ForegroundColor Green
Write-Host "停止服务: irm .../install.ps1 | iex 然后 multica daemon stop" -ForegroundColor Yellow

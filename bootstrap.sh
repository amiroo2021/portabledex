#!/usr/bin/env bash
set -euo pipefail
umask 077

ROOT="/root/portabledex"
REPO="https://github.com/amiroo2021/portabledex.git"
SERVICE="portabledex.service"

echo "=== PortableDex Installer ==="

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: Run this installer as root."
    exit 1
fi

source /etc/os-release

if [ "$ID" != "ubuntu" ] || [ "$VERSION_ID" != "24.04" ]; then
    echo "ERROR: This installer requires Ubuntu 24.04."
    exit 1
fi

if [ "$(uname -m)" != "x86_64" ]; then
    echo "ERROR: This installer requires x86_64."
    exit 1
fi

mkdir -p "$ROOT"
cd "$ROOT"

if [ ! -f .env ] || [ -L .env ] || [ ! -s .env ]; then
    echo "ERROR: Create $ROOT/.env before installation."
    exit 1
fi

chmod 600 .env

if systemctl is-active --quiet "$SERVICE"; then
    echo "ERROR: PortableDex is already running."
    echo "This installer will not modify a running installation."
    exit 1
fi

if systemctl is-active --quiet localdex.service; then
    echo "ERROR: LocalDex is running on this server."
    echo "Use a separate server for this installation."
    exit 1
fi

ENV_HASH=$(sha256sum .env | awk '{print $1}')

echo "=== Checking memory and swap ==="

RAM_KB=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
SWAP_KB=$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo)
FREE_KB=$(df -Pk / | awk 'NR==2 {print $4}')

if [ "$RAM_KB" -lt 2097152 ] && [ "$SWAP_KB" -lt 2097152 ]; then
    if [ -e /swapfile ] || [ -L /swapfile ]; then
        echo "Existing /swapfile detected; leaving it unchanged."
    elif [ "$FREE_KB" -lt 4194304 ]; then
        echo "ERROR: Insufficient disk space for automatic swap creation."
        exit 1
    else
        echo "Low-memory server detected. Creating 2 GB swap."
        fallocate -l 2G /swapfile
        chmod 600 /swapfile
        mkswap /swapfile
        swapon /swapfile

        grep -q '^/swapfile ' /etc/fstab || \\
            echo '/swapfile none swap sw 0 0' >> /etc/fstab

        echo "PASS: Permanent 2 GB swap enabled."
    fi
else
    echo "PASS: Sufficient RAM or swap available."
fi

free -h

echo "=== Installing system prerequisites ==="

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y \
    python3 \
    python3-venv \
    python3-pip \
    git \
    curl \
    ca-certificates

echo "=== Downloading PortableDex ==="

if [ ! -d .git ]; then

    if [ -n "$(find . -mindepth 1 -maxdepth 1 ! -name '.env' -print -quit)" ]; then
        echo "ERROR: Installation directory contains unexpected files."
        exit 1
    fi

    git init -b main
    git remote add origin "$REPO"
    git fetch --depth=1 origin main

    if git cat-file -e FETCH_HEAD:.env 2>/dev/null; then
        echo "ERROR: Repository contains a tracked .env file."
        exit 1
    fi

    git checkout -b main FETCH_HEAD

else

    if [ "$(git remote get-url origin)" != "$REPO" ]; then
        echo "ERROR: Unexpected repository origin."
        exit 1
    fi

    if ! git rev-parse --verify HEAD >/dev/null 2>&1; then

        if [ -n "$(find . -mindepth 1 -maxdepth 1 ! -name '.env' ! -name '.git' -print -quit)" ]; then
            echo "ERROR: Incomplete repository contains unexpected files."
            exit 1
        fi

        echo "Recovering interrupted repository download."

        git fetch --depth=1 origin main

        if git cat-file -e FETCH_HEAD:.env 2>/dev/null; then
            echo "ERROR: Repository contains a tracked .env file."
            exit 1
        fi

        git checkout -b main FETCH_HEAD

    else

        if [ -n "$(git status --porcelain)" ]; then
            echo "ERROR: Existing repository contains local changes."
            exit 1
        fi

        echo "Using existing repository without updating it."

    fi
fi

git check-ignore -q .env

if git ls-files --error-unmatch .env >/dev/null 2>&1; then
    echo "ERROR: .env must never be tracked."
    exit 1
fi

echo "=== Installing Python dependencies ==="

bash install_dependencies.sh

echo "=== Validating Telegram configuration ==="

.venv/bin/python - <<'PY'
from dotenv import dotenv_values
import re

config = dotenv_values(".env")

token = (config.get("TELEGRAM_BOT_TOKEN") or "").strip()
users = (config.get("TELEGRAM_ALLOWED_USERS") or "").strip()

if not re.fullmatch(r"\d+:[A-Za-z0-9_-]+", token):
    raise SystemExit("ERROR: Missing or invalid Telegram bot token")

if not users or not all(
    value.isdecimal()
    for value in re.split(r"[,\s]+", users)
):
    raise SystemExit("ERROR: Invalid TELEGRAM_ALLOWED_USERS")

print("PASS: Telegram configuration present")
PY

echo "=== Checking credential file integrity ==="

if [ "$ENV_HASH" != "$(sha256sum .env | awk '{print $1}')" ]; then
    echo "ERROR: Credential file changed unexpectedly."
    exit 1
fi

echo "PASS: Original .env preserved"

echo "=== Installing systemd service ==="

install -m 644 portabledex.service \
    /etc/systemd/system/portabledex.service

systemctl daemon-reload
systemctl enable --now "$SERVICE"

sleep 5

if ! systemctl is-active --quiet "$SERVICE"; then
    echo "ERROR: PortableDex failed to start."
    echo "Inspect: journalctl -u portabledex -n 50"
    exit 1
fi

echo
echo "========================================"
echo " PortableDex installation completed"
echo "========================================"
echo "Service: portabledex"
echo "Directory: $ROOT"
echo "Commit: $(git rev-parse --short HEAD)"
echo
echo "Open your Telegram bot and send /trade"
echo
echo "Status: systemctl status portabledex"
echo "Logs:   journalctl -u portabledex -f"
echo

#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"

export PIP_DISABLE_PIP_VERSION_CHECK=1
export PYTHONNOUSERSITE=1

echo "=== Checking Python ==="

python3 - <<'PY'
import sys

if sys.version_info[:2] != (3, 12):
    raise SystemExit("PortableDex requires Python 3.12")

print("Python:", sys.version.split()[0])
PY

echo "=== Preparing virtual environment ==="

if [ ! -e .venv ]; then
    python3 -m venv .venv
fi

if [ ! -x .venv/bin/python ]; then
    echo "ERROR: Existing virtual environment is invalid."
    exit 1
fi

echo "=== Checking existing package versions ==="

.venv/bin/python - <<'PY'
from importlib.metadata import version, PackageNotFoundError
from pathlib import Path
import sys

conflicts = []

if sys.version_info[:2] != (3, 12):
    raise SystemExit("Existing virtual environment is not Python 3.12")

for line in Path("requirements.txt").read_text().splitlines():
    line = line.strip()

    if not line or line.startswith("#"):
        continue

    name, expected = line.split("==", 1)

    try:
        installed = version(name)
    except PackageNotFoundError:
        continue

    if installed != expected:
        conflicts.append((name, installed, expected))

if conflicts:
    for name, installed, expected in conflicts:
        print(f"CONFLICT: {name}: installed={installed}, required={expected}")

    raise SystemExit(
        "Installation stopped. No packages downgraded or upgraded."
    )

print("PASS: No existing version conflicts")
PY

echo "=== Installing pinned dependencies ==="

.venv/bin/python -m pip install \
    --no-deps \
    -r requirements.txt

echo "=== Verifying runtime imports ==="

.venv/bin/python - <<'PY'
from apexomni.http_private_sign import HttpPrivateRwaSign
from lighter import SignerClient
from hyperliquid.exchange import Exchange
from nacl.signing import SigningKey

import telegram
import edgex_sdk
import web3
import eth_account
import dotenv
import cryptography
import requests
import websockets
import websocket

print("PASS: ApeX SDK")
print("PASS: Lighter SDK")
print("PASS: Hyperliquid SDK")
print("PASS: EdgeX SDK")
print("PASS: Telegram")
print("PASS: Cryptography and signing libraries")
print("PASS: All critical runtime imports")
PY

echo "=== Dependency installation complete ==="

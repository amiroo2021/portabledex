# PortableDex

Standalone Telegram perpetual trading wizard.

No Hermes, AI model, API subscription, web interface,
or external database required.

## Requirements

- Ubuntu 24.04 LTS
- x86_64 server
- Root access
- Telegram bot token
- Telegram authorized user IDs
- Exchange API credentials

## Installation

Create the installation directory:

    mkdir -p /root/portabledex
    cd /root/portabledex
    nano .env

Add your Telegram and exchange credentials to .env.

Required Telegram settings:

    TELEGRAM_BOT_TOKEN=your_bot_token
    TELEGRAM_ALLOWED_USERS=your_telegram_user_id

Protect the credentials:

    chmod 600 .env

Download the installer:

    curl -fsSL https://raw.githubusercontent.com/amiroo2021/portabledex/main/bootstrap.sh -o /tmp/portabledex-bootstrap.sh

Review the installer before executing it:

    less /tmp/portabledex-bootstrap.sh

Install:

    bash /tmp/portabledex-bootstrap.sh

Open your Telegram bot and send:

    /trade

## Supported integrations

Aftermath, ApeX, Arcus, Aster, AZverse, Binance,
Bulk, EdgeX, Hibachi, Hyperliquid, Lighter, MEXC,
Nado, OndoPerps, Pacifica, Phemex, QFEX, Raydium,
Reya, Rise, Vestmarkets and Weex.

Available operations depend on exchange capabilities.
Binance is a market-data integration.

## Trading features

- Account balances
- Positions and open orders
- Limit and supported market orders
- Uniform and Half Gaussian ladders
- Order group cancellation
- Take Profit and Stop Loss management
- Position closing
- Summative portfolio report
- Summative protection management

## Service management

    systemctl status portabledex
    systemctl restart portabledex
    systemctl stop portabledex
    systemctl start portabledex

View logs:

    journalctl -u portabledex -f

## Dependencies

All runtime dependencies are pinned in requirements.txt.

The installer uses one Python virtual environment and
installs packages without automatic dependency resolution.

Some upstream ApeX and Lighter dependency declarations
conflict with the tested runtime versions. These are
intentional compatibility overrides.

Existing package version conflicts stop installation
rather than causing automatic upgrades or downgrades.

## Security

Never commit or share your .env file.

Use a dedicated Telegram bot token for each installation.
Only authorized Telegram users in private chats can
access the trading wizard.

Confirmed trading operations are live.

Avoid simultaneous trading services using the same
exchange signing credentials.

The service runs as root under /root/portabledex.

## Validation status

Dependency installation, exchange discovery, Telegram
routing and core trading workflows have passed offline
verification.

Not every exchange or operation has been live-qualified
on PortableDex.

MT5, Perpl, spot trading, historical chart data,
backtesting and web interfaces are excluded.

#!/usr/bin/env bash
set -euo pipefail

# ==========================================
# RRS STUDIO - UNIVERSAL XRDP INSTALLER
# Ubuntu 20-24 | Debian 11-13
# ==========================================

RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
RESET='\033[0m'

log()  { echo -e "${CYAN}[INFO]${RESET} $1"; }
ok()   { echo -e "${GREEN}[OK]${RESET} $1"; }
warn() { echo -e "${YELLOW}[WARN]${RESET} $1"; }

if [[ $EUID -eq 0 ]]; then
    SUDO=""
else
    command -v sudo >/dev/null 2>&1 || {
        echo "Please install sudo or run as root."
        exit 1
    }
    SUDO="sudo"
fi

clear

cat <<'EOF'
====================================================
          RRS STUDIO - UNIVERSAL XRDP
====================================================
       Ubuntu 20.04 - 24.04
       Debian 11 - 13
----------------------------------------------------
              OS SELECTION MENU
====================================================
  1. Ubuntu 20.04
  2. Ubuntu 22.04
  3. Ubuntu 24.04
  4. Debian 11
  5. Debian 12
  6. Debian 13
  0. Exit
====================================================
EOF

read -rp "Select your OS [0-6]: " choice

case "$choice" in
    1) OS_ID="ubuntu"; OS_VERSION="20.04" ;;
    2) OS_ID="ubuntu"; OS_VERSION="22.04" ;;
    3) OS_ID="ubuntu"; OS_VERSION="24.04" ;;
    4) OS_ID="debian"; OS_VERSION="11" ;;
    5) OS_ID="debian"; OS_VERSION="12" ;;
    6) OS_ID="debian"; OS_VERSION="13" ;;
    0) exit 0 ;;
    *) echo "Invalid selection"; exit 1 ;;
esac

if [[ ! -f /etc/os-release ]]; then
    echo "Cannot detect operating system."
    exit 1
fi

. /etc/os-release

if [[ "$ID" != "$OS_ID" ]]; then
    echo "Selected OS does not match installed OS."
    exit 1
fi

if [[ "$VERSION_ID" != "$OS_VERSION" ]]; then
    echo "Version mismatch!"
    echo "Detected: $PRETTY_NAME"
    exit 1
fi

# Use the actual login user, even when running with sudo.
TARGET_USER="${SUDO_USER:-$(whoami)}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

[[ -n "$TARGET_HOME" && -d "$TARGET_HOME" ]] || {
    echo "Cannot find user home directory."
    exit 1
}

log "Selected: $PRETTY_NAME"
log "[1/6] Updating packages..."
$SUDO apt-get update
$SUDO apt-get upgrade -y
ok "System updated"

log "[2/6] Installing XFCE and XRDP..."
$SUDO apt-get install -y \
    xfce4 \
    xfce4-goodies \
    xrdp \
    dbus-x11 \
    firefox-esr

ok "Desktop installed"

log "[3/6] Configuring XFCE session..."

cat > "$TARGET_HOME/.xsession" <<'EOF'
#!/bin/sh
exec startxfce4
EOF

$SUDO chown "$TARGET_USER":"$(id -gn "$TARGET_USER")" \
    "$TARGET_HOME/.xsession"

chmod 644 "$TARGET_HOME/.xsession"

ok "XFCE session configured"

log "[4/6] Configuring XRDP permissions..."

$SUDO adduser xrdp ssl-cert || true

ok "XRDP permissions configured"

log "[5/6] Enabling XRDP service..."

$SUDO systemctl enable xrdp
$SUDO systemctl restart xrdp

ok "XRDP enabled"

log "[6/6] Checking XRDP..."

if $SUDO systemctl is-active --quiet xrdp; then
    ok "XRDP is running"
else
    warn "XRDP service needs troubleshooting"
fi

echo
echo "===================================================="
echo "          INSTALLATION COMPLETE!"
echo "===================================================="
echo " OS: $PRETTY_NAME"
echo " Desktop: XFCE4"
echo " Remote Desktop: XRDP"
echo " Service: xrdp"
echo "===================================================="
echo " Connect using Windows Remote Desktop (mstsc)"
echo " Default XRDP port: 3389"
echo "===================================================="


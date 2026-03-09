#!/bin/bash
#
# KFetch Installation Script
# Installs KFetch system-wide for all users
#
# Usage: sudo ./install.sh
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
RESET='\033[0m'

# Installation directories
INSTALL_DIR="/usr/local/bin"
CONFIG_DIR="/etc/kfetch"
PROFILE_DIR="/etc/profile.d"

# Script location
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${CYAN}"
echo "========================================"
echo "    KFetch Installation Script"
echo "========================================"
echo -e "${RESET}"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}Error: This script must be run as root (use sudo)${RESET}"
    exit 1
fi

# Create configuration directory
echo -e "${YELLOW}Creating configuration directory...${RESET}"
mkdir -p "$CONFIG_DIR"

# Create default configuration file
echo -e "${YELLOW}Creating default configuration...${RESET}"
cat > "$CONFIG_DIR/config.conf" << 'EOF'
# KFetch Configuration File
# Location: /etc/kfetch/config.conf

# Show public IP address (requires internet connection)
SHOW_PUBLIC_IP=true

# Show failed login attempts
SHOW_FAILED_LOGINS=true

# Maximum number of failed login sources to display
MAX_FAILED_LOGINS=5

# Show ASCII logo on startup
SHOW_ASCII_LOGO=true

# Color scheme (default, light, dark)
COLOR_SCHEME="default"
EOF

# Copy the main script
echo -e "${YELLOW}Installing KFetch script...${RESET}"
cp "$SCRIPT_DIR/kfetch.sh" "$INSTALL_DIR/kfetch"
chmod +x "$INSTALL_DIR/kfetch"

# Create profile.d entry for automatic execution on SSH login
echo -e "${YELLOW}Creating profile.d entry...${RESET}"
cat > "$PROFILE_DIR/kfetch.sh" << 'EOF'
#!/bin/bash
# KFetch - Display server information on SSH login
# Only run if this is an SSH session

if [[ -n "$SSH_CONNECTION" ]] && [[ -z "$KFETCH_SKIP" ]]; then
    /usr/local/bin/kfetch
fi
EOF
chmod +x "$PROFILE_DIR/kfetch.sh"

# Create uninstall script
cat > "$SCRIPT_DIR/uninstall.sh" << 'EOF'
#!/bin/bash
#
# KFetch Uninstallation Script
# Removes KFetch from the system
#

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
RESET='\033[0m'

echo -e "${CYAN}"
echo "========================================"
echo "    KFetch Uninstallation Script"
echo "========================================"
echo -e "${RESET}"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}Error: This script must be run as root (use sudo)${RESET}"
    exit 1
fi

echo -e "${YELLOW}Removing KFetch...${RESET}"

# Remove script
rm -f /usr/local/bin/kfetch

# Remove profile.d entry
rm -f /etc/profile.d/kfetch.sh

# Ask about config
read -p "Remove configuration directory (/etc/kfetch)? [y/N]: " remove_config
if [[ "$remove_config" =~ ^[Yy]$ ]]; then
    rm -rf /etc/kfetch
    echo -e "${GREEN}Configuration removed.${RESET}"
fi

echo -e "${GREEN}KFetch has been uninstalled successfully!${RESET}"
echo -e "${YELLOW}Note: Current sessions may still have KFetch loaded.${RESET}"
EOF
chmod +x "$SCRIPT_DIR/uninstall.sh"

echo ""
echo -e "${GREEN}========================================${RESET}"
echo -e "${GREEN}  KFetch installed successfully!${RESET}"
echo -e "${GREEN}========================================${RESET}"
echo ""
echo -e "Installation details:"
echo -e "  ${CYAN}Script:${RESET}     $INSTALL_DIR/kfetch"
echo -e "  ${CYAN}Config:${RESET}     $CONFIG_DIR/config.conf"
echo -e "  ${CYAN}Profile:${RESET}    $PROFILE_DIR/kfetch.sh"
echo ""
echo -e "${YELLOW}KFetch will now display server information on every SSH login.${RESET}"
echo ""
echo -e "To test, run: ${CYAN}kfetch${RESET}"
echo -e "To configure, edit: ${CYAN}$CONFIG_DIR/config.conf${RESET}"
echo -e "To uninstall, run: ${CYAN}sudo ./uninstall.sh${RESET}"
echo ""
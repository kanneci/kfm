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

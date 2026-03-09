# KFetch - Server Information Display for SSH Login

A lightweight, universal Linux terminal application that displays detailed server information when users log in via SSH. Written in pure Bash with no external dependencies.

![KFetch Screenshot](docs/screenshot.png)

## Features

### System Information
- **Hostname** - Server name
- **OS** - Distribution name and version
- **Kernel** - Kernel version
- **Architecture** - System architecture (x86_64, aarch64, etc.)
- **Uptime** - System uptime in human-readable format
- **Load Average** - System load metrics (1, 5, 15 min)

### Hardware Information
- **CPU** - Processor model and core count (supports ARM, x86_64)
- **Memory** - RAM usage (used/total/percentage)
- **Swap** - Swap memory usage
- **Disk** - Root partition usage
- **Temperature** - CPU temperature (if available)

### Network Information
- **Local IP** - Internal IP addresses
- **Public IP** - External IP address (requires internet)
- **Interfaces** - Active network interfaces
- **DNS** - Configured DNS servers

### Security & Session Information
- **SSH Sessions** - Current active sessions
- **Logged Users** - Currently logged in users
- **Last Login** - Previous login information
- **Failed Logins** - Recent failed authentication attempts with source IPs

### Virtualization Information
- **Platform** - Physical, VM, or Container detection
- **Timezone** - System timezone

### Docker Information
- **Containers** - Running container count
- **Images** - Docker images count
- **Volumes** - Docker volumes count
- **Version** - Docker version

### Services Status
- **Monitored Services** - Status of common services (SSH, Nginx, Apache, MySQL, Docker, Redis, etc.)
- Visual indicators: ● (running) / ○ (stopped)

### Firewall & Security
- **Firewall Status** - iptables, UFW, firewalld, or nftables status
- **RAID Status** - mdadm, ZFS, or LVM status

### System Updates
- **Pending Updates** - Number of available package updates
- **Reboot Required** - Check if system reboot is needed

### Top Processes
- **CPU Usage** - Top processes by CPU consumption
- **Memory Usage** - Top processes by memory consumption

## Installation

### Quick Install

```bash
# Clone or download the repository
git clone https://github.com/yourusername/kfetch.git
cd kfetch

# Run the installation script
sudo ./install.sh
```

### Manual Installation

```bash
# Copy script to system bin
sudo cp kfetch.sh /usr/local/bin/kfetch
sudo chmod +x /usr/local/bin/kfetch

# Create config directory
sudo mkdir -p /etc/kfetch

# Create profile.d entry for SSH sessions
sudo cat > /etc/profile.d/kfetch.sh << 'EOF'
#!/bin/bash
if [[ -n "$SSH_CONNECTION" ]] && [[ -z "$KFETCH_SKIP" ]]; then
    /usr/local/bin/kfetch
fi
EOF
sudo chmod +x /etc/profile.d/kfetch.sh
```

## Configuration

Edit the configuration file at `/etc/kfetch/config.conf`:

```bash
#===========================================
# SECTION TOGGLE SETTINGS
#===========================================

# Show/hide individual sections
SHOW_SYSTEM_INFO=true
SHOW_HARDWARE_INFO=true
SHOW_NETWORK_INFO=true
SHOW_SECURITY_INFO=true
SHOW_VIRTUALIZATION_INFO=true
SHOW_DOCKER_INFO=true
SHOW_SERVICES_INFO=true
SHOW_PROCESSES_INFO=true
SHOW_FIREWALL_INFO=true
SHOW_UPDATES_INFO=true
SHOW_TEMPERATURE_INFO=true
SHOW_RAID_INFO=true

#===========================================
# OTHER SETTINGS
#===========================================

# Show public IP address
SHOW_PUBLIC_IP=true

# Show failed login attempts
SHOW_FAILED_LOGINS=true

# Number of top processes to display
TOP_PROCESSES_COUNT=5

# Services to monitor (space-separated)
MONITORED_SERVICES="ssh nginx apache2 httpd mysql mariadb postgresql docker redis"
```

## Usage

### Automatic Display
KFetch automatically displays when users log in via SSH.

### Manual Run
```bash
# Run KFetch manually
kfetch

# Skip KFetch for current session
export KFETCH_SKIP=1
```

## Uninstallation

```bash
sudo ./uninstall.sh
```

## Requirements

- Linux operating system
- Bash shell (version 4.0+)
- No external dependencies (uses only standard system tools)

## Compatibility

Tested on:
- Ubuntu 18.04, 20.04, 22.04, 24.04
- Debian 10, 11, 12
- CentOS 7, 8, 9
- Rocky Linux 8, 9, 10
- AlmaLinux 8, 9
- Fedora 35+
- Arch Linux
- openSUSE

## Security Considerations

- KFetch reads system information files in `/proc` and `/etc`
- Failed login information is read from `/var/log/auth.log` or `/var/log/secure`
- Public IP is fetched from external services (ifconfig.me, icanhazip.com)
- No sensitive information is transmitted externally

## Customization

### Disable for Specific Users

Add to user's `~/.bashrc` or `~/.profile`:
```bash
export KFETCH_SKIP=1
```

### Disable for Specific SSH Sessions

```bash
# Connect with KFetch disabled
ssh -o SetEnv="KFETCH_SKIP=1" user@server
```

### Add Custom Monitored Services

Edit `/etc/kfetch/config.conf`:
```bash
MONITORED_SERVICES="ssh nginx apache2 mysql docker redis myapp"
```

## Troubleshooting

### KFetch not showing on SSH login

1. Verify installation:
   ```bash
   ls -la /usr/local/bin/kfetch
   ls -la /etc/profile.d/kfetch.sh
   ```

2. Check SSH session detection:
   ```bash
   echo $SSH_CONNECTION
   ```

3. Ensure profile.d is sourced by your shell

### Public IP shows "N/A"

- Check internet connectivity
- Verify firewall allows outbound HTTPS/HTTP
- Try manually: `curl ifconfig.me`

### Failed logins not showing

- Check if auth logs exist: `ls -la /var/log/auth.log` or `/var/log/secure`
- For systemd systems, check: `journalctl -u ssh`

### Temperature not showing

- Install lm-sensors: `sudo apt install lm-sensors` or `sudo dnf install lm_sensors`
- Run sensors detection: `sudo sensors-detect`

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see [LICENSE](LICENSE) file for details.

## Acknowledgments

Inspired by:
- [neofetch](https://github.com/dylanaraps/neofetch)
- [screenfetch](https://github.com/KittyKatt/screenFetch)
- [motd](https://en.wikipedia.org/wiki/Motd_(Unix))

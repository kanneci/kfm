# KFetch - Server Information Display for SSH Login

## Overview
A Linux terminal application that displays detailed server information when a user logs in via SSH, similar to tools like `neofetch` or `screenfetch` but focused on server administration.

## Features to Implement

### 1. System Information Display
- **Hostname** - Server name
- **OS** - Distribution name and version
- **Kernel** - Kernel version and architecture
- **Uptime** - System uptime in human-readable format
- **Load Average** - System load metrics

### 2. Hardware Information
- **CPU** - Processor model and core count
- **Memory** - RAM usage (used/total/percentage)
- **Disk** - Storage usage for main partitions
- **Swap** - Swap memory usage

### 3. Network Information
- **Local IP** - Internal IP addresses
- **Public IP** - External IP address (optional, requires internet)
- **Network Interfaces** - List of active interfaces
- **Bandwidth** - Network I/O statistics

### 4. Security & Session Information
- **SSH Sessions** - Current logged-in users
- **Last Login** - Previous login information
- **Failed Logins** - Recent failed authentication attempts (optional)

### 5. Visual Elements
- **ASCII Art Logo** - Customizable server logo
- **Color Scheme** - Configurable colors
- **Clean Layout** - Well-organized information display

## Technical Architecture

```
kfetch/
├── kfetch.py           # Main Python script
├── install.sh          # Installation script
├── uninstall.sh        # Uninstallation script
├── config.json         # Configuration file
├── logos/              # ASCII art logos for different distros
│   ├── linux.txt
│   ├── ubuntu.txt
│   ├── debian.txt
│   ├── centos.txt
│   └── custom.txt
└── README.md           # Documentation
```

## Implementation Details

### Language Choice
- **Python 3** - Cross-distribution compatibility, easy to maintain
- No external dependencies (uses only standard library)

### Installation Methods
1. **System-wide installation** - Add to `/etc/profile.d/` for all users
2. **Per-user installation** - Add to `~/.bashrc` or `~/.profile`
3. **MOTD integration** - Update `/etc/motd` dynamically

### Configuration Options
```json
{
  "show_public_ip": true,
  "show_failed_logins": false,
  "max_failed_logins": 5,
  "color_scheme": "default",
  "logo": "auto",
  "show_disk_partitions": ["/", "/home"],
  "network_interfaces": ["eth0", "ens*", "wlan*"]
}
```

## Workflow Diagram

```mermaid
flowchart TD
    A[User SSH Login] --> B[Shell Profile Executed]
    B --> C[KFetch Script Runs]
    C --> D{Config Exists?}
    D -->|Yes| E[Load Configuration]
    D -->|No| F[Use Defaults]
    E --> G[Collect System Info]
    F --> G
    G --> H[Format Output]
    H --> I[Display ASCII Logo]
    I --> J[Display System Info]
    J --> K[Display Hardware Info]
    K --> L[Display Network Info]
    L --> M[Display Session Info]
    M --> N[User Shell Ready]
```

## Questions for Clarification

1. **Language Preference**: Should this be implemented in Python, Bash, or another language?
2. **Scope**: Do you want this for a specific Linux distribution or universal?
3. **Installation**: Should it be system-wide (all users) or per-user?
4. **Public IP**: Should it fetch public IP (requires internet connection)?
5. **Security Features**: Do you want to show failed login attempts?
6. **Customization**: How important is color customization and ASCII art logos?

## Next Steps
1. Confirm requirements with user
2. Create main Python script
3. Add ASCII art logos
4. Create installation script
5. Add configuration system
6. Test on target system

#!/bin/bash
#
# KFetch - Server Information Display for SSH Login
# A universal Linux terminal application that displays detailed server information
#
# Author: KFetch Team
# Version: 1.0.0
# License: MIT
#

# Color definitions
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly MAGENTA='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly WHITE='\033[0;37m'
readonly BOLD='\033[1m'
readonly RESET='\033[0m'

# Configuration defaults
CONFIG_FILE="/etc/kfetch/config.conf"
SHOW_PUBLIC_IP=true
SHOW_FAILED_LOGINS=true
MAX_FAILED_LOGINS=5
SHOW_ASCII_LOGO=true
COLOR_SCHEME="default"
PUBLIC_IP_TIMEOUT=3
CLEAR_SCREEN=true
SHOW_SYSTEM_INFO=true
SHOW_HARDWARE_INFO=true
SHOW_NETWORK_INFO=true
SHOW_SECURITY_INFO=true
SHOW_DOCKER_INFO=true
SHOW_SERVICES_INFO=true
SHOW_PROCESSES_INFO=true
SHOW_FIREWALL_INFO=true
SHOW_UPDATES_INFO=true
SHOW_VIRTUALIZATION_INFO=true
SHOW_TEMPERATURE_INFO=true
SHOW_RAID_INFO=true
TOP_PROCESSES_COUNT=5
ADDITIONAL_DISK_PARTITIONS=""
NETWORK_INTERFACE_PATTERNS=""
MONITORED_SERVICES="ssh nginx apache2 httpd mysql mariadb postgresql docker redis"

# Load configuration if exists
if [[ -f "$CONFIG_FILE" ]]; then
    source "$CONFIG_FILE"
fi

# Function to detect Linux distribution
detect_distro() {
    if [[ -f /etc/os-release ]]; then
        source /etc/os-release
        echo "${NAME:-Linux}"
    elif [[ -f /etc/redhat-release ]]; then
        cat /etc/redhat-release
    elif [[ -f /etc/debian_version ]]; then
        echo "Debian $(cat /etc/debian_version)"
    else
        echo "Linux"
    fi
}

# Function to get system uptime
get_uptime() {
    if [[ -f /proc/uptime ]]; then
        local uptime_seconds=$(cat /proc/uptime | awk '{print $1}' | cut -d. -f1)
        local days=$((uptime_seconds / 86400))
        local hours=$(( (uptime_seconds % 86400) / 3600 ))
        local minutes=$(( (uptime_seconds % 3600) / 60 ))
        
        if [[ $days -gt 0 ]]; then
            echo "${days}d ${hours}h ${minutes}m"
        elif [[ $hours -gt 0 ]]; then
            echo "${hours}h ${minutes}m"
        else
            echo "${minutes}m"
        fi
    else
        uptime -p 2>/dev/null | sed 's/up //' || echo "N/A"
    fi
}

# Function to get load average
get_load_average() {
    if [[ -f /proc/loadavg ]]; then
        cat /proc/loadavg | awk '{print $1, $2, $3}'
    else
        echo "N/A"
    fi
}

# Function to get CPU information
get_cpu_info() {
    if [[ -f /proc/cpuinfo ]]; then
        local cpu_model=""
        local cpu_cores=$(grep -c "processor" /proc/cpuinfo 2>/dev/null || echo "1")
        
        # Try model name first (x86_64)
        cpu_model=$(grep -m1 "model name" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs)
        
        # Try Hardware field (ARM/Raspberry Pi)
        if [[ -z "$cpu_model" ]]; then
            cpu_model=$(grep -m1 "Hardware" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs)
        fi
        
        # Try cpu model (some ARM/MIPS)
        if [[ -z "$cpu_model" ]]; then
            cpu_model=$(grep -m1 "^cpu model" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs)
        fi
        
        # Try vendor_id (x86 virtual machines)
        if [[ -z "$cpu_model" ]]; then
            local vendor=$(grep -m1 "vendor_id" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs)
            if [[ -n "$vendor" ]]; then
                cpu_model="${vendor} CPU"
            fi
        fi
        
        # Try CPU part for ARM (Apple Silicon, etc.)
        if [[ -z "$cpu_model" ]]; then
            local cpu_part=$(grep -m1 "CPU part" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs)
            local cpu_arch=$(grep -m1 "CPU architecture" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs)
            if [[ -n "$cpu_arch" ]]; then
                cpu_model="ARM v${cpu_arch}"
            fi
        fi
        
        if [[ -z "$cpu_model" ]]; then
            cpu_model="Unknown CPU"
        fi
        
        echo "${cpu_model} (${cpu_cores} cores)"
    else
        echo "N/A"
    fi
}

# Function to get memory usage
get_memory_info() {
    if [[ -f /proc/meminfo ]]; then
        local mem_total=$(grep "MemTotal" /proc/meminfo | awk '{print $2}')
        local mem_available=$(grep "MemAvailable" /proc/meminfo | awk '{print $2}' 2>/dev/null || grep "MemFree" /proc/meminfo | awk '{print $2}')
        local mem_used=$((mem_total - mem_available))
        
        # Convert to MB
        local mem_total_mb=$((mem_total / 1024))
        local mem_used_mb=$((mem_used / 1024))
        local mem_percent=$((mem_used * 100 / mem_total))
        
        echo "${mem_used_mb}MB / ${mem_total_mb}MB (${mem_percent}%)"
    else
        free -h | awk '/Mem:/ {print $3 " / " $2}' 2>/dev/null || echo "N/A"
    fi
}

# Function to get swap usage
get_swap_info() {
    if [[ -f /proc/meminfo ]]; then
        local swap_total=$(grep "SwapTotal" /proc/meminfo | awk '{print $2}')
        local swap_free=$(grep "SwapFree" /proc/meminfo | awk '{print $2}')
        local swap_used=$((swap_total - swap_free))
        
        if [[ $swap_total -eq 0 ]]; then
            echo "Disabled"
        else
            local swap_total_mb=$((swap_total / 1024))
            local swap_used_mb=$((swap_used / 1024))
            local swap_percent=$((swap_used * 100 / swap_total))
            echo "${swap_used_mb}MB / ${swap_total_mb}MB (${swap_percent}%)"
        fi
    else
        free -h | awk '/Swap:/ {print $3 " / " $2}' 2>/dev/null || echo "N/A"
    fi
}

# Function to get disk usage
get_disk_info() {
    local root_usage=$(df -h / 2>/dev/null | awk 'NR==2 {print $3 " / " $2 " (" $5 ")"}')
    echo "${root_usage:-N/A}"
}

# Function to get local IP addresses
get_local_ips() {
    local ips=""
    
    # Try ip command first
    if command -v ip &>/dev/null; then
        ips=$(ip -4 addr show | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | grep -v '127.0.0.1' | head -5)
    # Fallback to ifconfig
    elif command -v ifconfig &>/dev/null; then
        ips=$(ifconfig | grep -oP 'inet\s+\d+(\.\d+){3}' | awk '{print $2}' | grep -v '127.0.0.1' | head -5)
    fi
    
    if [[ -z "$ips" ]]; then
        echo "N/A"
    else
        echo "$ips" | tr '\n' ' '
    fi
}

# Function to get public IP address
get_public_ip() {
    local public_ip=""
    local timeout=3
    
    # Try multiple services for redundancy
    if command -v curl &>/dev/null; then
        public_ip=$(curl -s --max-time $timeout ifconfig.me 2>/dev/null || \
                    curl -s --max-time $timeout icanhazip.com 2>/dev/null || \
                    curl -s --max-time $timeout ipecho.net/plain 2>/dev/null)
    elif command -v wget &>/dev/null; then
        public_ip=$(wget -qO- --timeout=$timeout ifconfig.me 2>/dev/null || \
                    wget -qO- --timeout=$timeout icanhazip.com 2>/dev/null)
    fi
    
    if [[ -n "$public_ip" ]]; then
        echo "$public_ip"
    else
        echo "N/A (no internet)"
    fi
}

# Function to get active network interfaces
get_network_interfaces() {
    local interfaces=""
    
    if command -v ip &>/dev/null; then
        interfaces=$(ip -brief link show 2>/dev/null | grep -v '^lo' | awk '{print $1}' | head -5)
    elif command -v ifconfig &>/dev/null; then
        interfaces=$(ifconfig -s 2>/dev/null | awk 'NR>1 && $1!="lo" {print $1}' | head -5)
    fi
    
    if [[ -z "$interfaces" ]]; then
        echo "N/A"
    else
        echo "$interfaces" | tr '\n' ' '
    fi
}

# Function to get current SSH sessions
get_ssh_sessions() {
    local count=0
    
    if command -v who &>/dev/null; then
        count=$(who | grep -c 'pts\|tty' 2>/dev/null || echo "0")
    fi
    
    echo "$count active"
}

# Function to get logged in users
get_logged_users() {
    local users=""
    
    if command -v who &>/dev/null; then
        users=$(who | awk '{print $1}' | sort -u | head -5 | tr '\n' ' ')
    fi
    
    if [[ -z "$users" ]]; then
        echo "N/A"
    else
        echo "$users"
    fi
}

# Function to get last login information
get_last_login() {
    if command -v last &>/dev/null; then
        local last_login=$(last -n 2 "$USER" 2>/dev/null | awk 'NR==2 {print $3, $4, $5, $6}')
        if [[ -n "$last_login" ]]; then
            echo "$last_login"
        else
            echo "N/A"
        fi
    else
        echo "N/A"
    fi
}

# Function to get failed login attempts
get_failed_logins() {
    local count=0
    
    # Check different log locations for failed attempts
    if [[ -f /var/log/auth.log ]]; then
        count=$(grep -c "Failed password" /var/log/auth.log 2>/dev/null || echo "0")
    elif [[ -f /var/log/secure ]]; then
        count=$(grep -c "Failed password" /var/log/secure 2>/dev/null || echo "0")
    elif command -v journalctl &>/dev/null; then
        count=$(journalctl -u ssh --no-pager 2>/dev/null | grep -c "Failed password" || echo "0")
    fi
    
    echo "$count"
}

# Function to get recent failed login attempts details
get_recent_failed_logins() {
    local failed_info=""
    
    if [[ -f /var/log/auth.log ]]; then
        failed_info=$(grep "Failed password" /var/log/auth.log 2>/dev/null | tail -5 | \
                      grep -oP 'from\s+\K[0-9.]+' | sort | uniq -c | sort -rn | head -3)
    elif [[ -f /var/log/secure ]]; then
        failed_info=$(grep "Failed password" /var/log/secure 2>/dev/null | tail -5 | \
                      grep -oP 'from\s+\K[0-9.]+' | sort | uniq -c | sort -rn | head -3)
    elif command -v journalctl &>/dev/null; then
        failed_info=$(journalctl -u ssh --no-pager 2>/dev/null | grep "Failed password" | tail -5 | \
                      grep -oP 'from\s+\K[0-9.]+' | sort | uniq -c | sort -rn | head -3)
    fi
    
    if [[ -n "$failed_info" ]]; then
        echo "$failed_info"
    else
        echo "None"
    fi
}

# Function to get kernel information
get_kernel_info() {
    uname -r 2>/dev/null || echo "N/A"
}

# Function to get architecture
get_architecture() {
    uname -m 2>/dev/null || echo "N/A"
}

# Function to get hostname
get_hostname() {
    hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || echo "N/A"
}

# Function to detect virtualization
get_virtualization() {
    if command -v systemd-detect-virt &>/dev/null; then
        local virt=$(systemd-detect-virt 2>/dev/null)
        if [[ -n "$virt" && "$virt" != "none" ]]; then
            echo "$virt"
            return
        fi
    fi
    
    # Check for common virtualization indicators
    if [[ -f /sys/class/dmi/id/product_name ]]; then
        local product=$(cat /sys/class/dmi/id/product_name 2>/dev/null)
        case "$product" in
            *VirtualBox*) echo "VirtualBox"; return;;
            *VMware*) echo "VMware"; return;;
            *QEMU*) echo "QEMU"; return;;
            *KVM*) echo "KVM"; return;;
            *Xen*) echo "Xen"; return;;
            *Microsoft*|*Hyper-V*) echo "Hyper-V"; return;;
        esac
    fi
    
    # Check /proc/cpuinfo for hypervisor flag
    if grep -q "hypervisor" /proc/cpuinfo 2>/dev/null; then
        echo "VM"
        return
    fi
    
    # Check for container environments
    if [[ -f /.dockerenv ]]; then
        echo "Docker Container"
        return
    fi
    
    if [[ -f /proc/1/cgroup ]] && grep -q "containerd\|docker\|kubepods" /proc/1/cgroup 2>/dev/null; then
        echo "Container"
        return
    fi
    
    echo "Physical"
}

# Function to get Docker information
get_docker_info() {
    if ! command -v docker &>/dev/null; then
        echo "Not installed"
        return
    fi
    
    # Check if docker daemon is running
    if ! docker info &>/dev/null; then
        echo "Installed (not running)"
        return
    fi
    
    local containers=$(docker ps -q 2>/dev/null | wc -l)
    local images=$(docker images -q 2>/dev/null | wc -l)
    local volumes=$(docker volume ls -q 2>/dev/null | wc -l)
    
    echo "${containers} containers, ${images} images, ${volumes} volumes"
}

# Function to get Docker version
get_docker_version() {
    if command -v docker &>/dev/null; then
        docker --version 2>/dev/null | awk '{print $3}' | tr -d ','
    else
        echo "N/A"
    fi
}

# Function to get service status
get_service_status() {
    local service="$1"
    local status=""
    
    if command -v systemctl &>/dev/null; then
        status=$(systemctl is-active "$service" 2>/dev/null)
        if [[ "$status" == "active" ]]; then
            echo -e "${GREEN}●${RESET} $service"
        elif [[ "$status" == "inactive" ]]; then
            echo -e "${RED}○${RESET} $service"
        else
            echo -e "${YELLOW}○${RESET} $service"
        fi
    elif command -v service &>/dev/null; then
        status=$(service "$service" status 2>/dev/null)
        if echo "$status" | grep -qi "running"; then
            echo -e "${GREEN}●${RESET} $service"
        else
            echo -e "${RED}○${RESET} $service"
        fi
    else
        echo "  $service (unknown)"
    fi
}

# Function to get monitored services status
get_services_status() {
    local services_output=""
    
    for service in $MONITORED_SERVICES; do
        if command -v systemctl &>/dev/null && systemctl list-unit-files "${service}.service" &>/dev/null 2>&1; then
            services_output+="$(get_service_status "$service")  "
        elif [[ -f "/etc/init.d/$service" ]]; then
            services_output+="$(get_service_status "$service")  "
        fi
    done
    
    if [[ -z "$services_output" ]]; then
        echo "No monitored services found"
    else
        echo "$services_output"
    fi
}

# Function to get top processes by CPU
get_top_cpu_processes() {
    local count=${TOP_PROCESSES_COUNT:-5}
    
    if command -v ps &>/dev/null; then
        ps -eo pid,comm,%cpu --sort=-%cpu 2>/dev/null | head -n $((count + 1)) | tail -n $count | \
            awk '{printf "%-12s %s%%\n", $2, $3}'
    else
        echo "N/A"
    fi
}

# Function to get top processes by memory
get_top_mem_processes() {
    local count=${TOP_PROCESSES_COUNT:-5}
    
    if command -v ps &>/dev/null; then
        ps -eo pid,comm,%mem --sort=-%mem 2>/dev/null | head -n $((count + 1)) | tail -n $count | \
            awk '{printf "%-12s %s%%\n", $2, $3}'
    else
        echo "N/A"
    fi
}

# Function to get firewall status
get_firewall_status() {
    local status=""
    
    # Check iptables
    if command -v iptables &>/dev/null; then
        local iptables_rules=$(iptables -S 2>/dev/null | wc -l)
        if [[ $iptables_rules -gt 0 ]]; then
            status="iptables ($iptables_rules rules)"
        fi
    fi
    
    # Check ufw
    if command -v ufw &>/dev/null; then
        local ufw_status=$(ufw status 2>/dev/null | head -1)
        if [[ "$ufw_status" == *"active"* ]]; then
            status="UFW: active"
        elif [[ "$ufw_status" == *"inactive"* ]]; then
            status="UFW: inactive"
        fi
    fi
    
    # Check firewalld
    if command -v firewall-cmd &>/dev/null; then
        local firewalld_state=$(firewall-cmd --state 2>/dev/null)
        if [[ "$firewalld_state" == "running" ]]; then
            local zones=$(firewall-cmd --get-active-zones 2>/dev/null | grep -c "interfaces")
            status="firewalld (running, $zones zones)"
        fi
    fi
    
    # Check nftables
    if command -v nft &>/dev/null && nft list tables &>/dev/null; then
        local nft_tables=$(nft list tables 2>/dev/null | wc -l)
        if [[ $nft_tables -gt 0 ]]; then
            status="nftables ($nft_tables tables)"
        fi
    fi
    
    if [[ -z "$status" ]]; then
        echo "No firewall detected"
    else
        echo "$status"
    fi
}

# Function to get pending updates count
get_pending_updates() {
    local count=""
    
    # Debian/Ubuntu
    if command -v apt &>/dev/null; then
        count=$(apt list --upgradable 2>/dev/null | grep -c "upgradable" || echo "0")
        if [[ $count -gt 0 ]]; then
            echo "$count packages (apt)"
            return
        fi
    fi
    
    # RHEL/CentOS/Rocky/Alma
    if command -v dnf &>/dev/null; then
        count=$(dnf check-update --quiet 2>/dev/null | grep -c "^[a-zA-Z]" || echo "0")
        if [[ $count -gt 0 ]]; then
            echo "$count packages (dnf)"
            return
        fi
    elif command -v yum &>/dev/null; then
        count=$(yum check-update --quiet 2>/dev/null | grep -c "^[a-zA-Z]" || echo "0")
        if [[ $count -gt 0 ]]; then
            echo "$count packages (yum)"
            return
        fi
    fi
    
    # Arch Linux
    if command -v pacman &>/dev/null; then
        count=$(pacman -Qu 2>/dev/null | wc -l)
        if [[ $count -gt 0 ]]; then
            echo "$count packages (pacman)"
            return
        fi
    fi
    
    # openSUSE
    if command -v zypper &>/dev/null; then
        count=$(zypper list-updates 2>/dev/null | grep -c "^v" || echo "0")
        if [[ $count -gt 0 ]]; then
            echo "$count packages (zypper)"
            return
        fi
    fi
    
    echo "System up to date"
}

# Function to check if reboot is required
get_reboot_required() {
    if [[ -f /var/run/reboot-required ]]; then
        echo -e "${RED}Reboot required${RESET}"
    else
        echo -e "${GREEN}No reboot required${RESET}"
    fi
}

# Function to get CPU temperature
get_cpu_temperature() {
    local temp=""
    
    # Try thermal zones (common on ARM and some systems)
    if [[ -d /sys/class/thermal ]]; then
        for zone in /sys/class/thermal/thermal_zone*; do
            if [[ -f "$zone/temp" ]]; then
                local raw_temp=$(cat "$zone/temp" 2>/dev/null)
                if [[ -n "$raw_temp" && "$raw_temp" -gt 0 ]]; then
                    # Convert from millidegrees to degrees
                    if [[ $raw_temp -gt 1000 ]]; then
                        temp=$((raw_temp / 1000))
                    else
                        temp=$raw_temp
                    fi
                    echo "${temp}°C"
                    return
                fi
            fi
        done
    fi
    
    # Try coretemp (Intel)
    if [[ -d /sys/devices/platform/coretemp.0/hwmon ]]; then
        for hwmon in /sys/devices/platform/coretemp.0/hwmon/hwmon*; do
            if [[ -f "$hwmon/temp1_input" ]]; then
                local raw_temp=$(cat "$hwmon/temp1_input" 2>/dev/null)
                if [[ -n "$raw_temp" && "$raw_temp" -gt 0 ]]; then
                    temp=$((raw_temp / 1000))
                    echo "${temp}°C"
                    return
                fi
            fi
        done
    fi
    
    # Try sensors command (lm-sensors)
    if command -v sensors &>/dev/null; then
        temp=$(sensors 2>/dev/null | grep -m1 "Core 0\|temp1\|CPU" | grep -oP '\+\K[0-9]+' | head -1)
        if [[ -n "$temp" ]]; then
            echo "${temp}°C"
            return
        fi
    fi
    
    echo "N/A"
}

# Function to get RAID status
get_raid_status() {
    local status=""
    
    # Check mdadm (Linux software RAID)
    if [[ -f /proc/mdstat ]] && grep -q "md" /proc/mdstat 2>/dev/null; then
        local raid_devices=$(grep -c "md[0-9]" /proc/mdstat 2>/dev/null || echo "0")
        local degraded=$(grep -c "\(F\|_\)" /proc/mdstat 2>/dev/null || echo "0")
        if [[ $degraded -gt 0 ]]; then
            status="mdadm: ${RED}DEGRADED${RESET} ($raid_devices arrays)"
        else
            status="mdadm: ${GREEN}OK${RESET} ($raid_devices arrays)"
        fi
        echo "$status"
        return
    fi
    
    # Check ZFS
    if command -v zpool &>/dev/null; then
        local zpool_status=$(zpool status 2>/dev/null | grep "state:" | head -1 | awk '{print $2}')
        if [[ -n "$zpool_status" ]]; then
            if [[ "$zpool_status" == "ONLINE" ]]; then
                status="ZFS: ${GREEN}ONLINE${RESET}"
            else
                status="ZFS: ${RED}$zpool_status${RESET}"
            fi
            echo "$status"
            return
        fi
    fi
    
    # Check LVM
    if command -v lvs &>/dev/null; then
        local lvm_vgs=$(vgs --noheadings 2>/dev/null | wc -l)
        if [[ $lvm_vgs -gt 0 ]]; then
            status="LVM: ${GREEN}Active${RESET} ($lvm_vgs VGs)"
            echo "$status"
            return
        fi
    fi
    
    echo "No RAID detected"
}

# Function to get DNS servers
get_dns_servers() {
    if [[ -f /etc/resolv.conf ]]; then
        grep "^nameserver" /etc/resolv.conf 2>/dev/null | awk '{print $2}' | tr '\n' ' '
    else
        echo "N/A"
    fi
}

# Function to get timezone
get_timezone() {
    if command -v timedatectl &>/dev/null; then
        timedatectl show 2>/dev/null | grep "Timezone" | cut -d= -f2
    elif [[ -f /etc/timezone ]]; then
        cat /etc/timezone
    elif [[ -L /etc/localtime ]]; then
        readlink /etc/localtime | sed 's|.*/zoneinfo/||'
    else
        echo "N/A"
    fi
}

# Function to display ASCII logo
display_logo() {
    local distro=$(detect_distro | tr '[:upper:]' '[:lower:]')
    
    echo -e "${CYAN}"
    cat << 'EOF'
    ██╗  ██╗██████╗ ██╗██╗     ██╗  ██╗
    ██║ ██╔╝██╔══██╗██║██║     ██║ ██╔╝
    █████╔╝ ██████╔╝██║██║     █████╔╝ 
    ██╔═██╗ ██╔══██╗██║██║     ██╔═██╗ 
    ██║  ██╗██║  ██║██║███████╗██║  ██╗
    ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝╚══════╝╚═╝  ╚═╝
EOF
    echo -e "${RESET}"
}

# Function to print info line
print_info() {
    local label="$1"
    local value="$2"
    local label_color="${3:-$CYAN}"
    local value_color="${4:-$WHITE}"
    
    printf "${label_color}${BOLD}%-15s${RESET} ${value_color}%s${RESET}\n" "$label:" "$value"
}

# Function to print two-column info
print_two_col() {
    local label1="$1"
    local value1="$2"
    local label2="$3"
    local value2="$4"
    local label_color="${5:-$CYAN}"
    local value_color="${6:-$WHITE}"
    
    printf "${label_color}${BOLD}%-12s${RESET} ${value_color}%-20s${RESET}  ${label_color}${BOLD}%-12s${RESET} ${value_color}%s${RESET}\n" "$label1:" "$value1" "$label2:" "$value2"
}

# Function to print section header (compact)
print_section() {
    local title="$1"
    local color="${2:-$GREEN}"
    echo -e "${color}${BOLD}┌─────────────────────────────────────────────────────────────┐${RESET}"
    echo -e "${color}${BOLD}│ ${title}${RESET}"
    echo -e "${color}${BOLD}└─────────────────────────────────────────────────────────────┘${RESET}"
}

# Main function
main() {
    # Clear screen if configured
    if [[ "$CLEAR_SCREEN" == true ]]; then
        clear
    fi
    
    # Display ASCII logo (compact version)
    if [[ "$SHOW_ASCII_LOGO" == true ]]; then
        echo -e "${CYAN}${BOLD}╔═══════════════════════════════════════════════════════════════╗${RESET}"
        echo -e "${CYAN}${BOLD}║${RESET}  ${GREEN}${BOLD}KFetch${RESET} - Server Information Dashboard"
        echo -e "${CYAN}${BOLD}╚═══════════════════════════════════════════════════════════════╝${RESET}"
    fi
    
    # System & Hardware Information (Combined)
    if [[ "$SHOW_SYSTEM_INFO" == true ]] || [[ "$SHOW_HARDWARE_INFO" == true ]]; then
        print_section "SYSTEM & HARDWARE" "$GREEN"
        
        if [[ "$SHOW_SYSTEM_INFO" == true ]]; then
            print_two_col "Host" "$(get_hostname)" "OS" "$(detect_distro)"
            print_two_col "Kernel" "$(get_kernel_info)" "Arch" "$(get_architecture)"
            print_two_col "Uptime" "$(get_uptime)" "Load" "$(get_load_average)"
        fi
        
        if [[ "$SHOW_HARDWARE_INFO" == true ]]; then
            local temp=""
            [[ "$SHOW_TEMPERATURE_INFO" == true ]] && temp=$(get_cpu_temperature)
            [[ "$temp" == "N/A" ]] && temp=""
            
            local cpu_info=$(get_cpu_info)
            if [[ -n "$temp" ]]; then
                print_info "CPU" "${cpu_info} @ ${temp}"
            else
                print_info "CPU" "$cpu_info"
            fi
            print_two_col "Memory" "$(get_memory_info)" "Swap" "$(get_swap_info)"
            print_info "Disk" "$(get_disk_info)"
        fi
        
        echo ""
    fi
    
    # Network Information (Compact)
    if [[ "$SHOW_NETWORK_INFO" == true ]]; then
        print_section "NETWORK" "$BLUE"
        
        local public_ip=""
        [[ "$SHOW_PUBLIC_IP" == true ]] && public_ip=$(get_public_ip)
        print_two_col "Local IP" "$(get_local_ips | cut -c1-25)" "Public IP" "$public_ip"
        
        if [[ "$SHOW_VIRTUALIZATION_INFO" == true ]]; then
            print_two_col "Platform" "$(get_virtualization)" "Timezone" "$(get_timezone)"
            print_info "DNS" "$(get_dns_servers)"
        fi
        
        echo ""
    fi
    
    # Docker & Services (Combined)
    if [[ "$SHOW_DOCKER_INFO" == true ]] || [[ "$SHOW_SERVICES_INFO" == true ]]; then
        print_section "CONTAINERS & SERVICES" "$MAGENTA"
        
        if [[ "$SHOW_DOCKER_INFO" == true ]]; then
            print_two_col "Docker" "$(get_docker_info)" "Version" "$(get_docker_version)"
        fi
        
        if [[ "$SHOW_SERVICES_INFO" == true ]]; then
            echo -e "${CYAN}Services:${RESET} $(get_services_status)"
        fi
        
        echo ""
    fi
    
    # Security & Updates (Combined)
    if [[ "$SHOW_SECURITY_INFO" == true ]] || [[ "$SHOW_FIREWALL_INFO" == true ]] || [[ "$SHOW_UPDATES_INFO" == true ]]; then
        print_section "SECURITY & UPDATES" "$RED"
        
        if [[ "$SHOW_SECURITY_INFO" == true ]]; then
            print_two_col "SSH Sessions" "$(get_ssh_sessions)" "Users" "$(get_logged_users)"
            print_info "Last Login" "$(get_last_login)"
            
            if [[ "$SHOW_FAILED_LOGINS" == true ]]; then
                local failed_count=$(get_failed_logins)
                if [[ $failed_count -gt 0 ]]; then
                    print_info "Failed Logins" "${failed_count} attempts" "$CYAN" "$RED"
                else
                    print_info "Failed Logins" "0 attempts"
                fi
            fi
        fi
        
        if [[ "$SHOW_FIREWALL_INFO" == true ]]; then
            print_two_col "Firewall" "$(get_firewall_status | sed 's/\x1b\[[0-9;]*m//g')" "RAID" "$(get_raid_status | sed 's/\x1b\[[0-9;]*m//g')"
        fi
        
        if [[ "$SHOW_UPDATES_INFO" == true ]]; then
            print_two_col "Updates" "$(get_pending_updates)" "Reboot" "$(get_reboot_required | sed 's/\x1b\[[0-9;]*m//g')"
        fi
        
        echo ""
    fi
    
    # Top Processes (Compact - side by side)
    if [[ "$SHOW_PROCESSES_INFO" == true ]]; then
        print_section "TOP PROCESSES" "$WHITE"
        
        # Print header
        printf "${YELLOW}%-24s %-24s${RESET}\n" "CPU Usage" "Memory Usage"
        echo -e "${WHITE}─────────────────────────────────────────────────${RESET}"
        
        # Get processes and merge them side by side
        local cpu_procs=$(get_top_cpu_processes | head -3)
        local mem_procs=$(get_top_mem_processes | head -3)
        
        # Read into arrays
        local i=0
        while IFS= read -r line; do cpu_arr[$i]="$line"; ((i++)); done <<< "$cpu_procs"
        i=0
        while IFS= read -r line; do mem_arr[$i]="$line"; ((i++)); done <<< "$mem_procs"
        
        # Print side by side
        for i in 0 1 2; do
            printf "${WHITE}• %-22s • %-22s${RESET}\n" "${cpu_arr[$i]:-}" "${mem_arr[$i]:-}"
        done
        
        echo ""
    fi
    
    # Footer
    echo -e "${GREEN}${BOLD}═══════════════════════════════════════════════════════════════${RESET}"
}

# Run main function
main

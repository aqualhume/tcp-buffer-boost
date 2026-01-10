#!/system/bin/sh
# TCP Buffer Boost - Uninstall script
# Restores default TCP buffer values
#
# Repository: https://github.com/aqualhume/tcp-buffer-boost
# License: MIT

# Restore typical Android defaults
echo 262144 > /proc/sys/net/core/rmem_max 2>/dev/null
echo 262144 > /proc/sys/net/core/wmem_max 2>/dev/null
echo "4096 87380 6291456" > /proc/sys/net/ipv4/tcp_rmem 2>/dev/null
echo "4096 16384 4194304" > /proc/sys/net/ipv4/tcp_wmem 2>/dev/null

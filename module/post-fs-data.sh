#!/system/bin/sh
# TCP Buffer Boost for Streaming
# Magisk/KernelSU Module - post-fs-data.sh
# Runs early in boot, before most services start
#
# Repository: https://github.com/aqualhume/tcp-buffer-boost
# License: MIT

BUFFER_SIZE=16777216  # 16 MB

# Set maximum buffer sizes early in boot
echo $BUFFER_SIZE > /proc/sys/net/core/rmem_max 2>/dev/null
echo $BUFFER_SIZE > /proc/sys/net/core/wmem_max 2>/dev/null
echo "4096 87380 $BUFFER_SIZE" > /proc/sys/net/ipv4/tcp_rmem 2>/dev/null
echo "4096 65536 $BUFFER_SIZE" > /proc/sys/net/ipv4/tcp_wmem 2>/dev/null

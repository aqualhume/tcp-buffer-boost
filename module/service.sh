#!/system/bin/sh
# TCP Buffer Boost for Streaming
# Magisk/KernelSU Module - service.sh
# Runs at late_start service mode
#
# Repository: https://github.com/aqualhume/tcp-buffer-boost
# License: MIT

MODDIR=${0%/*}
LOGFILE="$MODDIR/service.log"

# Configuration
BUFFER_SIZE=16777216  # 16 MB
TCP_RMEM="4096 87380 $BUFFER_SIZE"
TCP_WMEM="4096 65536 $BUFFER_SIZE"
MONITOR_INTERVAL=60  # seconds

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOGFILE"
}

apply_tcp_settings() {
    # Set maximum buffer sizes
    echo $BUFFER_SIZE > /proc/sys/net/core/rmem_max
    echo $BUFFER_SIZE > /proc/sys/net/core/wmem_max
    
    # Set TCP buffer sizes (min, default, max)
    echo "$TCP_RMEM" > /proc/sys/net/ipv4/tcp_rmem
    echo "$TCP_WMEM" > /proc/sys/net/ipv4/tcp_wmem
    
    log "TCP buffers applied: rmem_max=$BUFFER_SIZE"
}

check_and_reapply() {
    current_max=$(awk '{print $3}' /proc/sys/net/ipv4/tcp_rmem)
    if [ "$current_max" != "$BUFFER_SIZE" ]; then
        log "tcp_rmem was reset to $current_max, reapplying..."
        apply_tcp_settings
        return 0
    fi
    return 1
}

# Initialize log
echo "=== TCP Buffer Boost Service Started ===" > "$LOGFILE"
log "Module path: $MODDIR"
log "Target buffer size: $BUFFER_SIZE bytes (16 MB)"

# Apply settings immediately
apply_tcp_settings

# Apply multiple times during boot to catch network manager resets
(
    sleep 5 && apply_tcp_settings
    sleep 10 && apply_tcp_settings
    sleep 15 && apply_tcp_settings
    sleep 30 && apply_tcp_settings
    
    log "Initial boot sequence complete, starting monitor..."
    
    # Continue monitoring for network changes
    while true; do
        sleep $MONITOR_INTERVAL
        check_and_reapply
    done
) &

log "Background monitor started (interval: ${MONITOR_INTERVAL}s)"

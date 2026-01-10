#!/system/bin/sh
# TCP Buffer Boost for Streaming
# Magisk/KernelSU Module - service.sh
# Runs at late_start service mode
#
# Repository: https://github.com/aqualhume/tcp-buffer-boost
# License: MIT

MODDIR=${0%/*}
LOGFILE="$MODDIR/service.log"
PIDFILE="$MODDIR/monitor.pid"

# Configuration
LOG_TAG="TCPBufferBoost"
MAX_LOG_BYTES=65536   # 64 KB
KEEP_LOG_LINES=400

BUFFER_SIZE=16777216  # 16 MB
TCP_RMEM="4096 87380 $BUFFER_SIZE"
TCP_WMEM="4096 65536 $BUFFER_SIZE"
MONITOR_INTERVAL=60  # seconds

android_log() {
    # Log to Android's standard log buffer (logcat), if available
    # View with: logcat -s TCPBufferBoost
    [ -x /system/bin/log ] || return 0
    /system/bin/log -p i -t "$LOG_TAG" "$*" 2>/dev/null
}

rotate_log_if_needed() {
    # Best-effort size cap for the on-disk log file
    [ -f "$LOGFILE" ] || return 0

    size="$(wc -c < "$LOGFILE" 2>/dev/null)"
    case "$size" in
        ''|*[!0-9]*) return 0 ;;
    esac

    [ "$size" -le "$MAX_LOG_BYTES" ] && return 0

    tmp="$LOGFILE.tmp"
    tail -n "$KEEP_LOG_LINES" "$LOGFILE" > "$tmp" 2>/dev/null || return 0
    mv -f "$tmp" "$LOGFILE" 2>/dev/null || return 0
}

log() {
    # Best-effort logging (module may be getting removed)
    android_log "$*"
    { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOGFILE"; } 2>/dev/null
    rotate_log_if_needed
}

write_sysctl() {
    # $1: path, $2: value
    [ -w "$1" ] || return 1
    { printf '%s\n' "$2" > "$1"; } 2>/dev/null
}

read_sysctl() {
    # $1: path
    cat "$1" 2>/dev/null
}

normalize_triplet() {
    # Collapse whitespace to single spaces for robust comparisons
    set -- $1
    [ $# -ge 3 ] || { echo ""; return 0; }
    printf '%s %s %s\n' "$1" "$2" "$3"
}

apply_tcp_settings() {
    # Set maximum buffer sizes
    write_sysctl /proc/sys/net/core/rmem_max "$BUFFER_SIZE"
    write_sysctl /proc/sys/net/core/wmem_max "$BUFFER_SIZE"
    
    # Set TCP buffer sizes (min, default, max)
    write_sysctl /proc/sys/net/ipv4/tcp_rmem "$TCP_RMEM"
    write_sysctl /proc/sys/net/ipv4/tcp_wmem "$TCP_WMEM"
    
    log "TCP buffers applied: rmem_max=$BUFFER_SIZE"
}

should_stop() {
    # Magisk marks disabled/removed modules via these flags
    [ -f "$MODDIR/disable" ] && return 0
    [ -f "$MODDIR/remove" ] && return 0
    [ ! -d "$MODDIR" ] && return 0
    return 1
}

check_and_reapply() {
    cur_rmem="$(normalize_triplet "$(read_sysctl /proc/sys/net/ipv4/tcp_rmem)")"
    cur_wmem="$(normalize_triplet "$(read_sysctl /proc/sys/net/ipv4/tcp_wmem)")"
    cur_rmem_max="$(read_sysctl /proc/sys/net/core/rmem_max)"
    cur_wmem_max="$(read_sysctl /proc/sys/net/core/wmem_max)"

    if [ "$cur_rmem" != "$TCP_RMEM" ] || [ "$cur_wmem" != "$TCP_WMEM" ] || [ "$cur_rmem_max" != "$BUFFER_SIZE" ] || [ "$cur_wmem_max" != "$BUFFER_SIZE" ]; then
        log "TCP buffers reset detected; reapplying..."
        log "  tcp_rmem: '$cur_rmem' -> '$TCP_RMEM'"
        log "  tcp_wmem: '$cur_wmem' -> '$TCP_WMEM'"
        log "  rmem_max: '$cur_rmem_max' -> '$BUFFER_SIZE'"
        log "  wmem_max: '$cur_wmem_max' -> '$BUFFER_SIZE'"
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
        should_stop && break
        sleep "$MONITOR_INTERVAL"
        should_stop && break
        check_and_reapply
    done

    log "Monitor stopped (module disabled/removed)"
) &

MONITOR_PID="$!"
{ echo "$MONITOR_PID" > "$PIDFILE"; } 2>/dev/null
log "Background monitor started (pid: $MONITOR_PID, interval: ${MONITOR_INTERVAL}s)"

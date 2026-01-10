#!/system/bin/sh
# TCP Buffer Boost - Uninstall script
# Restores default TCP buffer values
#
# Repository: https://github.com/aqualhume/tcp-buffer-boost
# License: MIT

# Attempt to stop the background monitor (if service.sh created one)
MODDIR=${0%/*}
PIDFILE="$MODDIR/monitor.pid"

if [ -f "$PIDFILE" ]; then
    pid="$(cat "$PIDFILE" 2>/dev/null)"
    case "$pid" in
        ''|*[!0-9]*) ;;
        *)
            if kill -0 "$pid" 2>/dev/null; then
                kill "$pid" 2>/dev/null
                sleep 1
                kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null
            fi
            ;;
    esac
    rm -f "$PIDFILE" 2>/dev/null
fi

# Restore typical Android defaults
{ printf '%s\n' 262144 > /proc/sys/net/core/rmem_max; } 2>/dev/null
{ printf '%s\n' 262144 > /proc/sys/net/core/wmem_max; } 2>/dev/null
{ printf '%s\n' "4096 87380 6291456" > /proc/sys/net/ipv4/tcp_rmem; } 2>/dev/null
{ printf '%s\n' "4096 16384 4194304" > /proc/sys/net/ipv4/tcp_wmem; } 2>/dev/null

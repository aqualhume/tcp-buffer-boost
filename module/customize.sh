#!/system/bin/sh
# TCP Buffer Boost for Streaming
# Magisk/KernelSU Module - customize.sh
# Runs during module installation
#
# Repository: https://github.com/aqualhume/tcp-buffer-boost
# License: MIT

# MODPATH is set by Magisk/KernelSU installer

ui_print "========================================"
ui_print "  TCP Buffer Boost for Streaming"
ui_print "========================================"
ui_print ""
ui_print "This module increases TCP buffer sizes"
ui_print "from 256KB to 16MB for better streaming"
ui_print "performance on high-latency connections."
ui_print ""
ui_print "Optimized for:"
ui_print "  • CDN streaming services"
ui_print "  • High-latency connections (>100ms)"
ui_print "  • Android TV devices"
ui_print ""

# Set permissions
set_perm_recursive $MODPATH 0 0 0755 0644
set_perm $MODPATH/service.sh 0 0 0755
set_perm $MODPATH/post-fs-data.sh 0 0 0755

ui_print "Installation complete!"
ui_print "Please reboot your device."
ui_print ""

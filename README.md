# TCP Buffer Boost for Android TV

[![Build Magisk Module](https://github.com/aqualhume/tcp-buffer-boost/actions/workflows/build.yml/badge.svg)](https://github.com/aqualhume/tcp-buffer-boost/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/aqualhume/tcp-buffer-boost?include_prereleases)](https://github.com/aqualhume/tcp-buffer-boost/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

A Magisk/KernelSU module that increases TCP buffer sizes for dramatically faster streaming on high-latency connections.

## The Problem

Android TV devices often have severely undersized TCP buffer limits (256 KB), which creates a bottleneck for streaming from high-latency CDN servers. This results in:

- Buffering during video playback
- Slow speed test results (20-50 Mbps instead of 150-200+ Mbps)
- Poor streaming quality despite having fast internet

### The Math

```
Max Speed = TCP Buffer Size / RTT (Round-Trip Time)

With default 256 KB buffer and 275ms latency:
  256 KB / 0.275s = ~7.5 Mbps theoretical max per stream

With 16 MB buffer and 275ms latency:
  16 MB / 0.275s = ~465 Mbps theoretical max per stream
```

## The Solution

This module increases TCP buffer sizes from **256 KB to 16 MB**, allowing proper TCP window scaling for high-latency connections.

### Before vs After

| Connection | Before | After | Improvement |
|------------|--------|-------|-------------|
| WiFi | 23 Mbps | **167 Mbps** | 7.3x |
| Gigabit Ethernet | 44 Mbps | **210 Mbps** | 4.8x |
| 100Mbit Ethernet | 25 Mbps | **69 Mbps** | 2.8x |

## Installation

### Requirements

- Rooted Android TV device
- Magisk v20.4+ or KernelSU

### Install via Magisk App

1. Download the latest release ZIP from [Releases](https://github.com/aqualhume/tcp-buffer-boost/releases)
2. Open Magisk app
3. Go to **Modules** → **Install from storage**
4. Select the downloaded ZIP file
5. Reboot

### Install via Command Line

```bash
adb push TCP_Buffer_Boost_vX.X.zip /sdcard/
adb shell su -c 'magisk --install-module /sdcard/TCP_Buffer_Boost_vX.X.zip'
adb reboot
```

## How It Works

The module modifies these kernel parameters:

| Parameter | Default | Module Value | Purpose |
|-----------|---------|--------------|---------|
| `net.core.rmem_max` | 262144 | **16777216** | Max receive buffer |
| `net.core.wmem_max` | 262144 | **16777216** | Max send buffer |
| `net.ipv4.tcp_rmem` | varies | **4096 87380 16777216** | TCP receive buffer (min/default/max) |
| `net.ipv4.tcp_wmem` | varies | **4096 65536 16777216** | TCP send buffer (min/default/max) |

### Boot Stages

1. **post-fs-data.sh** - Applies settings early in boot
2. **service.sh** - Applies settings after services start + monitors for resets

### Network Manager Workaround

Android's network manager resets `tcp_rmem`/`tcp_wmem` when network interfaces connect. The module includes a background monitor that:
- Checks every 60 seconds if values were reset
- Reapplies settings automatically if needed

## Verification

After installation, verify the settings:

```bash
adb shell cat /proc/sys/net/core/rmem_max
# Should show: 16777216

adb shell cat /proc/sys/net/ipv4/tcp_rmem
# Should show: 4096    87380   16777216
```

Test with a speed test to your streaming CDN.

### Logs (optional)

This module logs to Android's standard log buffer (logcat) with tag `TCPBufferBoost`:

```bash
adb shell logcat -s TCPBufferBoost
```

## Compatibility

### Should Work On

- Most Android TV boxes
- Android phones/tablets with Magisk
- Any device with undersized TCP buffers

## Uninstallation

1. Open Magisk app
2. Go to **Modules**
3. Find "TCP Buffer Boost" and tap **Remove**
4. Reboot

Settings automatically revert to defaults after uninstallation.

## FAQ

### Will this drain battery?

No. The module only sets kernel parameters at boot. The 16 MB is a *maximum* limit - actual memory usage depends on active connections (typically 1-4 MB for streaming).

### Can this break my device?

Very unlikely. The module only writes to `/proc/sys/` (RAM-based virtual filesystem). All changes are temporary and reset on reboot. Worst case: remove the module via Magisk.

### Why not just set higher values?

16 MB is sufficient for most high-latency connections (up to ~500 Mbps at 275ms RTT). Higher values would waste memory without benefit.

## Building

### Prerequisites

- Git
- Zip utility

### Manual Build

```bash
git clone https://github.com/aqualhume/tcp-buffer-boost.git
cd tcp-buffer-boost
./build.sh
```

### Manual Build (Windows / PowerShell)

```powershell
git clone https://github.com/aqualhume/tcp-buffer-boost.git
cd tcp-buffer-boost
.\build.ps1
```

### GitHub Actions

Releases are automatically built on version tags (see `WORKFLOW.md` for detailed CI/release/prerelease instructions):

```bash
git tag v1.1
git push origin v1.1
```

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Submit a pull request

## License

MIT License - see [LICENSE](LICENSE) file.

## Related Resources

- [Linux TCP Tuning Guide](https://fasterdata.es.net/host-tuning/linux/)
- [Bandwidth-Delay Product Calculator](https://www.switch.ch/network/tools/tcp_throughput/)
- [Magisk Module Development](https://topjohnwu.github.io/Magisk/guides.html)

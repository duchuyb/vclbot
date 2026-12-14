#!/usr/bin/env bash
# Safe, idempotent Ubuntu ARM64 (Raspberry Pi 5, 8 GB RAM) OS tuning for VCLbot & llama-server.
# Usage: sudo ./ops/tune_rpi5_ubuntu.sh
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run with sudo: sudo $0" >&2
  exit 1
fi

echo "=== Before ==="
echo "THP enabled    : $(cat /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null || echo n/a)"
echo "THP defrag     : $(cat /sys/kernel/mm/transparent_hugepage/defrag 2>/dev/null || echo n/a)"
echo "Governor       : $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo n/a)"
echo "Swappiness     : $(cat /proc/sys/vm/swappiness 2>/dev/null || echo n/a)"
echo "MMC read-ahead : $(cat /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null || echo n/a) kB"
free -m

# 1. Transparent Huge Pages -> always (cuts ARM64 4KB TLB misses by 512x for 2.6GB+ GGUF weight streaming)
if [[ -w /sys/kernel/mm/transparent_hugepage/enabled ]]; then
  echo always > /sys/kernel/mm/transparent_hugepage/enabled
fi
if [[ -w /sys/kernel/mm/transparent_hugepage/defrag ]]; then
  echo defer+madvise > /sys/kernel/mm/transparent_hugepage/defrag
fi

# 2. CPU frequency governor -> performance (locks all 4 Cortex-A76 cores at peak clock, zero ramp lag)
for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [[ -w "$gov" ]] && echo performance > "$gov"
done

# 3. Lower swappiness & persist sysctl so Linux keeps active llama-server weights & KV pages resident in LPDDR4X
sysctl -q -w vm.swappiness=10
mkdir -p /etc/sysctl.d
cat > /etc/sysctl.d/99-vclbot-llm.conf << 'EOF'
vm.swappiness = 10
EOF

# 4. Raise microSD / NVMe sequential read-ahead to 2048 kB (live + persistent across reboots via udev)
for ra in /sys/block/mmcblk*/queue/read_ahead_kb /sys/block/nvme*n*/queue/read_ahead_kb; do
  [[ -w "$ra" ]] && echo 2048 > "$ra"
done
mkdir -p /etc/udev/rules.d
cat > /etc/udev/rules.d/99-vclbot-readahead.rules << 'EOF'
ACTION=="add|change", KERNEL=="mmcblk[0-9]|nvme[0-9]n[0-9]", ATTR{queue/read_ahead_kb}="2048"
EOF

# 5. Grant unlimited memlock so `llama-server --mlock` pins weights in physical RAM (takes effect on next shell login)
mkdir -p /etc/security/limits.d
cat > /etc/security/limits.d/99-vclbot-mlock.conf << 'EOF'
* soft memlock unlimited
* hard memlock unlimited
root soft memlock unlimited
root hard memlock unlimited
EOF

# 6. Safely flush swapped pages (e.g. llama-server VmSwap on microSD) back into physical RAM when headroom permits
avail_kb="$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)"
swap_used_kb="$(awk 'NR>1 {sum += $4} END {print sum+0}' /proc/swaps)"
if (( swap_used_kb > 0 && avail_kb > swap_used_kb + 524288 )); then
  echo "Flushing $(( swap_used_kb / 1024 )) MiB of swapped pages back into physical RAM..."
  swapoff -a && swapon -a
fi

# 7. Stop & disable unneeded background printer/modem/duplicate-LLM daemons to free RAM & stop periodic CPU wakeups
for svc in cups-browsed.service cups.service snap.cups.cups-browsed.service ModemManager.service snap.ollama.listener.service; do
  if systemctl is-active --quiet "$svc" 2>/dev/null; then
    echo "Stopping & disabling idle background daemon: $svc"
    systemctl disable --now "$svc" 2>/dev/null || systemctl stop "$svc" 2>/dev/null || true
  fi
done

echo ""
echo "=== After ==="
echo "THP enabled    : $(cat /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null || echo n/a)"
echo "THP defrag     : $(cat /sys/kernel/mm/transparent_hugepage/defrag 2>/dev/null || echo n/a)"
echo "Governor       : $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo n/a)"
echo "Swappiness     : $(cat /proc/sys/vm/swappiness 2>/dev/null || echo n/a)"
echo "MMC read-ahead : $(cat /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null || echo n/a) kB"
echo "memlock config : /etc/security/limits.d/99-vclbot-mlock.conf (unlimited on new shell login)"
free -m
echo ""
echo "Done! Open a new shell (for unlimited mlock) and run './VCLbot restart' to pin weights in RAM."

#!/usr/bin/env bash
set -euo pipefail

# Install the N1X GPU Quiet Mode helper (~/.local/bin/n1x-gpu-quiet) and narrow
# passwordless sudoers rule for nvidia-smi -lgc 300,1650 / -rgc.
# Only runs on NVIDIA RTX Spark N1X machines (PCI ID 10de:2e03).

root=$(cd "$(dirname "$0")/.." && pwd)
helper="$root/scripts/n1x-gpu-quiet"
bin_dir="${HOME}/.local/bin"
link_path="${bin_dir}/n1x-gpu-quiet"
sudoers_dest="/etc/sudoers.d/n1x-gpu-quiet"

if [[ "${1:-}" != "--force" ]] && ! "$helper" supported; then
  echo "Skipping: NVIDIA RTX Spark N1X (10de:2e03) not detected on this machine." >&2
  exit 0
fi

mkdir -p "$bin_dir"
ln -sfn "$helper" "$link_path"
echo "Linked $link_path -> $helper"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

cat >"$tmp" <<'EOF'
# Allow N1X GPU quiet mode toggle from b.indicators without prompting for a password.
%wheel ALL=(root) NOPASSWD: /usr/bin/nvidia-smi -lgc 300\,1650
%wheel ALL=(root) NOPASSWD: /usr/bin/nvidia-smi -rgc
EOF

chmod 0440 "$tmp"
sudo visudo -cf "$tmp" >/dev/null
sudo install -o root -g root -m 0440 "$tmp" "$sudoers_dest"
echo "Installed $sudoers_dest"

omarchy-shell -q omarchy.indicators refresh >/dev/null 2>&1 || true
echo "Done. Toggle with: n1x-gpu-quiet toggle (or click the feather icon in b.indicators)."

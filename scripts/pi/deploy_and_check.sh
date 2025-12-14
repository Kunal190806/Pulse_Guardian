#!/usr/bin/env bash
set -euo pipefail

# deploy_and_check.sh
# Deploy a pulse_guardian tar.gz package to a Raspberry Pi, enable and start the systemd service,
# and show status + recent logs.
#
# Usage:
#   sudo ./scripts/pi/deploy_and_check.sh /path/to/pulse_guardian-...tar.gz
#
# The script will:
# - Inspect the tarball contents
# - Extract it to a temporary directory
# - Back up any existing /usr/bin/pulse_guardian to /usr/bin/pulse_guardian.bak.<ts>
# - Install files to / using rsync (preserves permissions)
# - Ensure /usr/bin/pulse_guardian is executable
# - Reload systemd, enable and start the `pulse_guardian` service
# - Print service status and recent journal logs

print_usage() {
  cat <<EOF
Usage: sudo $0 /path/to/pulse_guardian-<arch>-<run>-<sha>.tar.gz

Example:
  sudo $0 /tmp/pulse_guardian-rpi-armhf-1234-abcd.tar.gz
EOF
}

if [ $# -ne 1 ]; then
  print_usage
  exit 2
fi

PKG="$1"
if [ ! -f "${PKG}" ]; then
  echo "[pg] ERROR: package not found: ${PKG}" >&2
  exit 3
fi

if [ "$(id -u)" -ne 0 ]; then
  echo "[pg] ERROR: this script should be run with sudo (it will install files to / and control systemd)" >&2
  echo "         Re-run as: sudo $0 ${PKG}" >&2
  exit 4
fi

set -x

TMPDIR=$(mktemp -d)
trap 'rc=$?; set +x; rm -rf "${TMPDIR}"; exit ${rc}' EXIT

echo "[pg] Inspecting package contents..."
tar -tzf "${PKG}" | sed -n '1,200p'

# Quick check for expected binary path inside the tarball
if ! tar -tzf "${PKG}" | grep -qE "(^|/)usr/bin/pulse_guardian$"; then
  echo "[pg] WARNING: package does not contain usr/bin/pulse_guardian. Aborting." >&2
  exit 5
fi

echo "[pg] Extracting package to temporary directory: ${TMPDIR}"
tar -xzf "${PKG}" -C "${TMPDIR}"

# Backup existing binary if present
if [ -f /usr/bin/pulse_guardian ]; then
  TS=$(date +%Y%m%dT%H%M%S)
  BACKUP=/usr/bin/pulse_guardian.bak.${TS}
  echo "[pg] Backing up existing /usr/bin/pulse_guardian -> ${BACKUP}"
  mv /usr/bin/pulse_guardian "${BACKUP}"
fi

# Use rsync to move files into place while preserving attributes
echo "[pg] Installing files to / (rsync)
"
rsync -aHAX --numeric-ids --delete "${TMPDIR}/" "/"

# Ensure executable
if [ -f /usr/bin/pulse_guardian ]; then
  chmod 0755 /usr/bin/pulse_guardian || true
fi

echo "[pg] Reloading systemd and enabling service"
systemctl daemon-reload || true
systemctl enable --now pulse_guardian || true

# Give the service a moment to start
sleep 1

echo "[pg] Service status:"
systemctl status pulse_guardian --no-pager || true

echo "[pg] Recent journal output (last 200 lines):"
journalctl -u pulse_guardian -n 200 --no-pager || true

echo "[pg] Deployment complete. Temporary extraction was: ${TMPDIR} (removed)"

set +x

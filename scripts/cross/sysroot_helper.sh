#!/usr/bin/env bash
set -euo pipefail

# sysroot_helper.sh
# Validate a provided Raspberry Pi sysroot directory or extract a sysroot from a Pi image file.
#
# Usage:
#   Validate an existing sysroot directory:
#     ./scripts/cross/sysroot_helper.sh validate /path/to/sysroot
#
#   Extract a sysroot from a Raspberry Pi image (.img) into a directory:
#     sudo ./scripts/cross/sysroot_helper.sh extract /path/to/raspbian.img /path/to/out_sysroot
#
# Notes:
# - Extraction requires root privileges and uses `losetup --partscan` + `mount` + `rsync`.
# - The script picks the largest partition from the image as the rootfs (typical for Pi images).
# - Ensure you have `losetup`, `lsblk`, `mount`, and `rsync` installed on the host (install via apt).

print_usage() {
    cat <<EOF
Usage:
  Validate an existing sysroot directory:
    ${0} validate /path/to/sysroot

  Extract a sysroot from a Raspberry Pi image (.img) into a directory (requires sudo):
    sudo ${0} extract /path/to/raspbian.img /path/to/out_sysroot

EOF
}

validate_sysroot() {
    local sroot="$1"
    local ok=0

    if [ ! -d "${sroot}" ]; then
        echo "[pg] ERROR: sysroot directory does not exist: ${sroot}" >&2
        return 2
    fi

    echo "[pg] Checking ${sroot}..."

    # Check includes
    if [ -d "${sroot}/usr/include" ] || [ -d "${sroot}/include" ]; then
        echo "[pg] Found include directory"
    else
        echo "[pg] WARNING: include directory not found (expected ${sroot}/usr/include or ${sroot}/include)"
        ok=1
    fi

    # Look for a standard header
    if compgen -G "${sroot}/usr/include/*/stddef.h" >/dev/null 2>&1 || [ -f "${sroot}/usr/include/stdint.h" ] || [ -f "${sroot}/usr/include/stdlib.h" ]; then
        echo "[pg] Found likely C headers in ${sroot}/usr/include"
    else
        echo "[pg] WARNING: common headers not found under ${sroot}/usr/include"
        ok=1
    fi

    # Check libraries
    if compgen -G "${sroot}/lib*/libc.so*" >/dev/null 2>&1 || compgen -G "${sroot}/usr/lib*/libc.so*" >/dev/null 2>&1; then
        echo "[pg] Found libc in sysroot"
    else
        echo "[pg] WARNING: libc not found in sysroot (searching lib*/libc.so*)"
        ok=1
    fi

    # Check for pkg-config dir (optional help)
    if [ -d "${sroot}/usr/lib/pkgconfig" ] || [ -d "${sroot}/lib/pkgconfig" ]; then
        echo "[pg] Found pkg-config directories"
    else
        echo "[pg] NOTE: pkg-config directories not found; some builds may require .pc files"
    fi

    if [ ${ok} -eq 0 ]; then
        echo "[pg] Sysroot appears valid"
        return 0
    else
        echo "[pg] Sysroot may be incomplete. See warnings above." >&2
        return 3
    fi
}

extract_sysroot_from_image() {
    local img="$1"
    local outdir="$2"

    if [ ! -f "${img}" ]; then
        echo "[pg] ERROR: image file not found: ${img}" >&2
        return 2
    fi

    if [ -e "${outdir}" ]; then
        echo "[pg] ERROR: output directory already exists: ${outdir}" >&2
        return 3
    fi

    for cmd in losetup lsblk mount rsync; do
        if ! command -v ${cmd} >/dev/null 2>&1; then
            echo "[pg] ERROR: required command not found: ${cmd}. Install it and retry." >&2
            return 4
        fi
    done

    local workdir
    workdir=$(mktemp -d)
    trap 'rc=$?; set +e; if [ -n "${loopdev:-}" ]; then sudo losetup -d "${loopdev}" || true; fi; rm -rf "${workdir}"; exit ${rc}' EXIT

    echo "[pg] Attaching image and scanning partitions..."
    # Attach loop device with partition scanning
    loopdev=$(sudo losetup --show -Pf "${img}")
    echo "[pg] Loop device: ${loopdev}"

    # List partitions and choose the largest partition (heuristic for rootfs)
    mapfile -t parts < <(lsblk -nr -o NAME,SIZE "${loopdev}" | awk '{print $1" " $2}')
    # parts[0] is the loop device itself; skip it
    largest_part=""
    largest_size=0
    for entry in "${parts[@]:1}" ; do
        name=$(echo "${entry}" | awk '{print $1}')
        size=$(echo "${entry}" | awk '{print $2}')
        # strip non-digits
        size=${size//[^0-9]/}
        if [ -z "${size}" ]; then size=0; fi
        if [ ${size} -gt ${largest_size} ]; then
            largest_size=${size}
            largest_part="/dev/${name}"
        fi
    done

    if [ -z "${largest_part}" ]; then
        echo "[pg] ERROR: could not find a partition inside image" >&2
        return 5
    fi

    echo "[pg] Selected partition for rootfs: ${largest_part} (size=${largest_size})"

    mountdir=$(mktemp -d)
    echo "[pg] Mounting ${largest_part} -> ${mountdir}"
    sudo mount "${largest_part}" "${mountdir}"

    echo "[pg] Copying root filesystem to ${outdir} (this may take a while)..."
    # Preserve permissions, symlinks, devices where possible
    sudo rsync -aHAX --numeric-ids --delete "${mountdir}/" "${outdir}/"

    echo "[pg] Sync complete. Cleaning up..."
    sudo umount "${mountdir}"
    rmdir "${mountdir}"
    sudo losetup -d "${loopdev}"
    loopdev=""
    rm -rf "${workdir}"
    trap - EXIT

    echo "[pg] Extraction complete. You can now validate the sysroot:"
    echo "       ./scripts/cross/sysroot_helper.sh validate ${outdir}"
}

if [ $# -lt 2 ]; then
    print_usage
    exit 1
fi

cmd="$1"
shift

case "${cmd}" in
    validate)
        validate_sysroot "$1"
        ;;
    extract)
        # extract requires sudo
        if [ "$#" -ne 2 ]; then
            echo "[pg] ERROR: extract requires image and outdir" >&2
            print_usage
            exit 1
        fi
        extract_sysroot_from_image "$1" "$2"
        ;;
    *)
        print_usage
        exit 1
        ;;
esac

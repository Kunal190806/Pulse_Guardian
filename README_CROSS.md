Raspberry Pi cross-compilation helper

This repository includes a minimal CMake toolchain file for cross-compiling Pulse Guardian for Raspberry Pi.

Usage (on an Ubuntu host or WSL):

1) Install cross-compilers:

   # 32-bit armhf
   sudo apt update
   sudo apt install -y gcc-arm-linux-gnueabihf g++-arm-linux-gnueabihf

   # 64-bit aarch64
   sudo apt install -y gcc-aarch64-linux-gnu g++-aarch64-linux-gnu

2) Optional: prepare a sysroot by copying headers and libs from a Pi image or using `rsync` from a running Pi.
   If you provide `-DRPI_SYSROOT=/path/to/sysroot` CMake will search headers/libs there.

3) Example cross-build command (armhf):

   cmake -S . -B build/rpi/armhf -DCMAKE_TOOLCHAIN_FILE=cmake/toolchains/rpi_toolchain.cmake -DRPI_ARCH=armhf -DRPI_SYSROOT=/path/to/sysroot
   cmake --build build/rpi/armhf -j4

4) Transfer the produced binary from `build/rpi/armhf/pulse_guardian` to the Raspberry Pi and run it there.

Notes:
- This is intentionally minimal. For production builds prefer a full sysroot and matched libraries, or use Buildroot for a reproducible root filesystem.
- If you need a toolchain file tuned for your cross toolchain location or prefix, update `cmake/toolchains/rpi_toolchain.cmake` accordingly.

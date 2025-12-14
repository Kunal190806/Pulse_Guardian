# Minimal Raspberry Pi cross-compilation toolchain for CMake
# Usage:
#  cmake -S . -B build/rpi -DCMAKE_TOOLCHAIN_FILE=cmake/toolchains/rpi_toolchain.cmake -DRPI_ARCH=armhf [-DRPI_SYSROOT=/path/to/sysroot]

if(NOT DEFINED RPI_ARCH)
  set(RPI_ARCH "armhf" CACHE STRING "Target architecture: 'armhf' or 'aarch64'")
endif()

set(CMAKE_SYSTEM_NAME Linux)

if(RPI_ARCH STREQUAL "armhf")
  # 32-bit Raspberry Pi (armv7/armhf)
  set(CMAKE_SYSTEM_PROCESSOR arm)
  if(NOT DEFINED CMAKE_C_COMPILER)
    set(CMAKE_C_COMPILER   arm-linux-gnueabihf-gcc)
    set(CMAKE_CXX_COMPILER arm-linux-gnueabihf-g++)
  endif()
elseif(RPI_ARCH STREQUAL "aarch64")
  # 64-bit Raspberry Pi
  set(CMAKE_SYSTEM_PROCESSOR aarch64)
  if(NOT DEFINED CMAKE_C_COMPILER)
    set(CMAKE_C_COMPILER   aarch64-linux-gnu-gcc)
    set(CMAKE_CXX_COMPILER aarch64-linux-gnu-g++)
  endif()
else()
  message(FATAL_ERROR "Unsupported RPI_ARCH: ${RPI_ARCH}. Supported: armhf, aarch64")
endif()

# Optional: provide a sysroot (recommended for correct headers/libs)
if(DEFINED RPI_SYSROOT)
  set(CMAKE_SYSROOT "${RPI_SYSROOT}")
  # Prefer finding targets inside the sysroot
  set(CMAKE_FIND_ROOT_PATH "${CMAKE_SYSROOT}")
  set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
  set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
  set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
endif()

# Ensure we don't accidentally use host tools when cross-compiling
set(CMAKE_C_COMPILER_WORKS TRUE CACHE BOOL "" FORCE)
set(CMAKE_CXX_COMPILER_WORKS TRUE CACHE BOOL "" FORCE)

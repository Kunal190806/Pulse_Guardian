cmake_minimum_required(VERSION 3.13)
project(PulseGuardian LANGUAGES CXX)

# Use a modern C++ standard
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Control build type default
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

# Source layout
add_executable(pulse_guardian
  src/main.cpp
)

target_include_directories(pulse_guardian PRIVATE ${CMAKE_SOURCE_DIR}/include)

# Compiler warnings - conservative cross-platform flags
if(MSVC)
  target_compile_options(pulse_guardian PRIVATE /W4 /permissive-)
else()
  target_compile_options(pulse_guardian PRIVATE -Wall -Wextra -Wpedantic -Wconversion)
endif()

# Install target for distribution on Linux/Raspberry Pi
install(TARGETS pulse_guardian RUNTIME DESTINATION bin)
install(FILES packaging/pulse_guardian.service DESTINATION lib/systemd/system)

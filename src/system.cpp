#include "pg/system.h"
#include "pg/logger.h"
#include <thread>
#include <chrono>

namespace pg {

System& System::instance() {
    static System inst;
    return inst;
}

System::System() = default;

void System::start() {
    if (running_.exchange(true)) return;
    Logger::instance().log(Logger::Level::Info, "System starting");
    // In real device this would start subsystems, threads, hardware interfaces
}

void System::stop() {
    if (!running_.exchange(false)) return;
    Logger::instance().log(Logger::Level::Info, "System stopping");
    // Join threads, clean up resources
}

bool System::running() const { return running_.load(); }

} // namespace pg

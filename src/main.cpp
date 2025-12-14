#include "pg/logger.h"
#include "pg/system.h"
#include <csignal>
#include <atomic>
#include <thread>

static std::atomic<bool> g_shutdown{false};

void signal_handler(int signum) {
    (void)signum;
    g_shutdown.store(true);
}

int main() {
    // Install POSIX-style signal handlers
    std::signal(SIGINT, signal_handler);
    std::signal(SIGTERM, signal_handler);

    pg::Logger::instance().log(pg::Logger::Level::Info, "Pulse Guardian starting (C++17, POSIX-safe)");

    pg::System::instance().start();

    // Main device loop - simulates long-running embedded daemon
    while (!g_shutdown.load() && pg::System::instance().running()) {
        // Device work - keep lightweight; in a real system use proper timing and watchdog
        std::this_thread::sleep_for(std::chrono::milliseconds(500));
        pg::Logger::instance().log(pg::Logger::Level::Info, "Heartbeat: system alive");
    }

    pg::System::instance().stop();
    pg::Logger::instance().log(pg::Logger::Level::Info, "Pulse Guardian shutdown complete");
    return 0;
}

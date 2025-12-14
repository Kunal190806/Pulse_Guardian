#include "pg/logger.h"

namespace pg {

Logger& Logger::instance() {
    static Logger inst;
    return inst;
}

void Logger::log(Level lvl, const std::string& msg) {
    const char* lvlStr = "?";
    switch (lvl) {
        case Level::Info: lvlStr = "INFO"; break;
        case Level::Warn: lvlStr = "WARN"; break;
        case Level::Error: lvlStr = "ERROR"; break;
    }

    auto now = std::chrono::system_clock::now();
    auto t = std::chrono::system_clock::to_time_t(now);
    auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(now.time_since_epoch()) % 1000;

    std::lock_guard<std::mutex> lk(instance().mtx_);
    std::tm tm{};
#if defined(_WIN32)
    localtime_s(&tm, &t);
#else
    localtime_r(&t, &tm);
#endif
    std::cout << std::put_time(&tm, "%Y-%m-%d %H:%M:%S") << "." << std::setfill('0') << std::setw(3) << ms.count()
              << " [" << lvlStr << "] " << msg << std::endl;
}

} // namespace pg

#ifndef PG_LOGGER_H
#define PG_LOGGER_H

#include <mutex>
#include <string>
#include <iostream>
#include <chrono>
#include <iomanip>

namespace pg {

class Logger {
public:
    enum class Level { Info, Warn, Error };

    static Logger& instance();

    void log(Level lvl, const std::string& msg);

private:
    Logger() = default;
    std::mutex mtx_;
};

} // namespace pg

#endif // PG_LOGGER_H

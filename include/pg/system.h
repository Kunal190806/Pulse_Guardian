#ifndef PG_SYSTEM_H
#define PG_SYSTEM_H

#include <atomic>

namespace pg {

class System {
public:
    static System& instance();

    void start();
    void stop();
    bool running() const;

private:
    System();
    std::atomic<bool> running_{false};
};

} // namespace pg

#endif // PG_SYSTEM_H

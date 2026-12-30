#pragma once
#include <functional>
#include <memory>
#include <string>
class MacPower final {
public:
    enum class LoginStatus { Off, On, Approval, Unsupported, Missing };
    static LoginStatus loginStatus();
    static bool setLogin(bool enable, std::string &message);
    static void openLoginSettings();
    static bool setMenuOnly(bool enabled);
    static void activate();
    enum class Event { Sleep, Wake, Power };
    explicit MacPower(std::function<void(Event)> onEvent);
    ~MacPower();
    bool onAC() const;
    bool setIdleBlock(bool enable);
private:
    struct Impl;
    std::unique_ptr<Impl> state;
};

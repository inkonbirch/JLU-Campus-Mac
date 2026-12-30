#pragma once
// No networking here. Only an established session may be resumed.
class Recovery {
public:
    enum class Next { Nothing, Wait, Connect, Expired };
    bool session=false, sleeping=false, pending=false, draining=false;
    int attempts=0, polls=0;
    void connected() { session=true; pending=false; draining=false; attempts=polls=0; }
    void cancel() { session=pending=draining=false; attempts=polls=0; }
    void beforeSleep(bool enabled, bool worker) {
        sleeping=true;
        if (enabled && session) { pending=true; attempts=polls=0; }
        else cancel();
        draining=worker;
    }
    void wake(bool enabled, bool worker) {
        if (!sleeping && session && enabled && !pending) beforeSleep(enabled,worker);
        sleeping=false;
    }
    int delay() const { return attempts==0?2500:(attempts==1?5000:12000); }
    Next poll(bool ready) {
        if (sleeping || draining || !pending || !session) return Next::Nothing;
        if (attempts>=3 || (!ready && ++polls>=60)) {cancel();return Next::Expired;}
        if (!ready) return Next::Wait;
        ++attempts;return Next::Connect;
    }
    bool retry() {
        if(!session || attempts>=3) return false;
        pending=true;
        return true;
    }
    bool keepAwake(bool enabled,bool pluggedOnly,bool ac) const {
        return enabled && session && !sleeping && (!pluggedOnly || ac);
    }
};

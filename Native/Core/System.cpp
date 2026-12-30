#include "../Bridge.h"
#include "MacPower.hpp"
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <net/if_dl.h>
#include <unistd.h>
#include <cstdio>
#include <cstring>

namespace {
std::unique_ptr<MacPower> power;
std::string route, mac;

// Ask macOS which interface would reach the campus service. No traffic is sent.
void refresh() {
    route.clear();
    mac.clear();
    sockaddr_in peer{}, local{};
    peer.sin_len=sizeof(peer);
    peer.sin_family=AF_INET;
    peer.sin_port=htons(61440);
    inet_pton(AF_INET,"10.100.61.3",&peer.sin_addr);
    int fd=socket(AF_INET,SOCK_DGRAM,0);
    if (fd<0) return;
    socklen_t n=sizeof(local);
    bool valid=connect(fd,(sockaddr*)&peer,sizeof(peer))==0 &&
               getsockname(fd,(sockaddr*)&local,&n)==0;
    close(fd);
    auto address=ntohl(local.sin_addr.s_addr);
    if (!valid || !address || (address>>24)==127 || (address>>16)==0xa9fe) return;

    ifaddrs *list=nullptr;
    if (getifaddrs(&list)) return;
    std::string name;
    for (auto *p=list; p; p=p->ifa_next) {
        if (!p->ifa_addr || p->ifa_addr->sa_family!=AF_INET || !p->ifa_netmask ||
            !(p->ifa_flags & IFF_UP) || !(p->ifa_flags & IFF_RUNNING) ||
            ((sockaddr_in*)p->ifa_addr)->sin_addr.s_addr!=local.sin_addr.s_addr) continue;
        auto mask=ntohl(((sockaddr_in*)p->ifa_netmask)->sin_addr.s_addr);
        if (!mask) continue;
        name=p->ifa_name;
        route=name+"/"+std::to_string(address & mask)+"/"+std::to_string(mask);
        break;
    }
    for (auto *p=list; p; p=p->ifa_next) {
        if (!p->ifa_addr || p->ifa_addr->sa_family!=AF_LINK || name!=p->ifa_name) continue;
        auto *link=(sockaddr_dl*)p->ifa_addr;
        if (link->sdl_alen!=6) continue;
        auto *b=(unsigned char*)LLADDR(link);
        char output[18];
        snprintf(output,sizeof(output),"%02X:%02X:%02X:%02X:%02X:%02X",
                 b[0],b[1],b[2],b[3],b[4],b[5]);
        if (strcmp(output,"00:00:00:00:00:00")) mac=output;
        break;
    }
    freeifaddrs(list);
}
}
const char *campusRoute() { refresh(); return route.c_str(); }
const char *campusMAC() { return mac.c_str(); }
void powerStart(void *context, PowerChange handler) {
    power.reset(new MacPower([=](MacPower::Event event){ handler(context,(int)event); }));
}
void powerEnd() { power.reset(); }
bool powerAC() { return power && power->onAC(); }
bool powerKeep(bool enable) { return power && power->setIdleBlock(enable); }
bool menuOnly(bool enable) { return MacPower::setMenuOnly(enable); }
void bringForward() { MacPower::activate(); }
int launchState() { return (int)MacPower::loginStatus(); }
bool launchSet(bool enable) {
    std::string error;
    return MacPower::setLogin(enable,error);
}
void launchSettings() { MacPower::openLoginSettings(); }

// Offer registered adapters as well as the current route. No data leaves the Mac.
const char *campusAdapters() {
    static std::string options;
    options.clear();
    ifaddrs *list=nullptr;
    if (getifaddrs(&list)) return "";
    for (auto *p=list; p; p=p->ifa_next) {
        if (!p->ifa_addr || p->ifa_addr->sa_family!=AF_LINK ||
            strncmp(p->ifa_name,"en",2)!=0) continue;
        auto *link=(sockaddr_dl*)p->ifa_addr;
        if (link->sdl_alen!=6) continue;
        auto *b=(unsigned char*)LLADDR(link);
        char address[18];
        snprintf(address,sizeof(address),"%02X:%02X:%02X:%02X:%02X:%02X",
                 b[0],b[1],b[2],b[3],b[4],b[5]);
        if (!strcmp(address,"00:00:00:00:00:00")) continue;
        options+=std::string(p->ifa_name)+" "+address+"\n";
    }
    freeifaddrs(list);
    return options.c_str();
}

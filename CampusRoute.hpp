#pragma once
#include <QNetworkInterface>
#include <QHostAddress>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <unistd.h>
#include "constants.h"

// A UDP connect/getsockname pair asks the kernel to select a local
// address. No datagram is written and no DNS request is needed.
inline QString campusRoute() {
    sockaddr_in peer{}, local{};
#ifdef __APPLE__
    peer.sin_len=sizeof(peer);
#endif
    peer.sin_family=AF_INET;
    peer.sin_port=htons(PORT_DEST);
    if (::inet_pton(AF_INET,SERVER_IP.toLatin1().constData(),&peer.sin_addr)!=1) return {};
    const int fd=::socket(AF_INET,SOCK_DGRAM,0);
    if (fd<0) return {};
    socklen_t n=sizeof(local);
    bool ok=::connect(fd,reinterpret_cast<const sockaddr*>(&peer),sizeof(peer))==0 &&
            ::getsockname(fd,reinterpret_cast<sockaddr*>(&local),&n)==0;
    ::close(fd);
    if (!ok) return {};
    const QHostAddress ip(ntohl(local.sin_addr.s_addr));
    if (!ip.toIPv4Address() || ip.isLoopback() || ip.isLinkLocal()) return {};
    for (const auto &nic : QNetworkInterface::allInterfaces()) {
        if (!nic.flags().testFlag(QNetworkInterface::IsUp) ||
            !nic.flags().testFlag(QNetworkInterface::IsRunning)) continue;
        for (const auto &entry : nic.addressEntries()) {
            if (entry.ip()!=ip || entry.prefixLength()<=0) continue;
            auto network=ip.toIPv4Address() & entry.netmask().toIPv4Address();
            return nic.name()+"/"+QString::number(network)+"/"+QString::number(entry.prefixLength());
        }
    }
    return {};
}

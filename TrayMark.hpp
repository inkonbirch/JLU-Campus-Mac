#pragma once
#include <QIcon>
#include <QPainter>
#include <QPainterPath>
#include <QPixmap>

namespace TrayMark {
enum class Mode { Online, Pending, Offline };
// Monochrome campus portico. Let the menu bar tint the template.
inline QIcon icon(Mode mode) {
    QIcon result;
    for (int k : {1,2,3}) {
        QPixmap bitmap(22*k,22*k);
        bitmap.fill(Qt::transparent);
        QPainter p(&bitmap);
        p.setRenderHint(QPainter::Antialiasing);
        p.scale(k,k);
        p.setPen(Qt::NoPen);
        p.setBrush(Qt::black);
        QPainterPath roof;
        roof.moveTo(2.4,7.15);
        roof.lineTo(10.25,3.12);
        roof.quadTo(11,2.73,11.75,3.12);
        roof.lineTo(19.6,7.15);
        roof.cubicTo(20.56,7.67,20.2,8.95,19.15,8.95);
        roof.lineTo(2.85,8.95);
        roof.cubicTo(1.80,8.95,1.44,7.67,2.4,7.15);
        roof.closeSubpath();
        roof.addEllipse(QPointF(11,6.35),1.06,1.06);
        p.drawPath(roof);
        if (mode==Mode::Pending) {
            for (int x : {6,11,16}) p.drawEllipse(QPointF(x,13),1.32,1.32);
        } else {
            for (double x : {4.0,8.0,12.0,16.0})
                p.drawRoundedRect(QRectF(x,10.1,2,5.95),0.72,0.72);
        }
        p.drawRoundedRect(QRectF(2,17.15,18,1.95),0.97,0.97);
        if (mode==Mode::Offline) {
            p.setCompositionMode(QPainter::CompositionMode_Clear);
            p.setPen(QPen(Qt::black,4.15,Qt::SolidLine,Qt::RoundCap));
            p.drawLine(QPointF(3,3),QPointF(19,19));
            p.setCompositionMode(QPainter::CompositionMode_SourceOver);
            p.setPen(QPen(Qt::black,1.8,Qt::SolidLine,Qt::RoundCap));
            p.drawLine(QPointF(3,3),QPointF(19,19));
        }
        p.end();
        bitmap.setDevicePixelRatio(k);
        result.addPixmap(bitmap);
    }
    result.setIsMask(true);
    return result;
}
}

#include "interruptiblesleeper.h"
#include <QDebug>

InterruptibleSleeper::InterruptibleSleeper(QObject *parent) : QObject(parent)
{
	qDebug() << "InterruptibleSleeper Constructor";
}

bool InterruptibleSleeper::Sleep(int timeout) {
    return !wake.tryAcquire(1, timeout);
}
void InterruptibleSleeper::Interrupt() { wake.release(); }

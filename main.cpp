#include "mainwindow.h"
#include <singleapplication.h>
#include <QTranslator>
#include <QDebug>
#include <QFile>
#include <QDateTime>
#include <QDir>

#include <QSettings>
#include "constants.h"
#include <QProcess>
#include <QVariant>
static int runClient(int argc, char *argv[], QString &relaunch)
{

	Q_INIT_RESOURCE(DrCOM_JLU_Qt);
	SingleApplication a(argc, argv);

	//release模式输出日志到文件
	// 因为调用了QApplication::applicationDirPath()
	// 要在QApplication实例化之后调用
QCoreApplication::setOrganizationName("local.shawn");
    QCoreApplication::setApplicationName("JLUCampus");
    QGuiApplication::setApplicationDisplayName(QStringLiteral("吉大校园网"));

	SingleApplication::setQuitOnLastWindowClosed(false);
    // SingleApplication::setAttribute(Qt::AA_EnableHighDpiScaling);

	qDebug() << "...main...";

	// Use the current macOS font.

	QTranslator translator;
    if (!translator.load(":/ts/DrCOM_zh_CN.qm")) {
        qWarning() << "Failed to load translation file!";
    }
	a.installTranslator(&translator);

    MainWindow w(&a);
	QObject::connect(&a, &SingleApplication::instanceStarted, [&w]() {
		qDebug() << "One instance had started. Its window will be shown by the next line of the source code.";
		w.ShowLoginWindow();
	});

    w.PresentAtLaunch();
    const int result = a.exec();
    if (a.property("campusRestart").toBool()) relaunch = a.applicationFilePath();
    return result;
}

int main(int argc, char *argv[]) {
    QString relaunch;
    const int status = runClient(argc, argv, relaunch);
    if (!relaunch.isEmpty() && !QProcess::startDetached(relaunch, QStringList{})) return 1;
    return status;
}

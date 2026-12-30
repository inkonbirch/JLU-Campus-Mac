#include "mainwindow.h"
#include "ui_mainwindow.h"
#include <QtNetwork/QNetworkInterface>
#include <QList>
#include <QComboBox>
#include <QDebug>
#include <QMessageBox>
#include <QValidator>
#include <QRegularExpression>
#include <QSettings>
#include <QWindow>
#include "constants.h"
#include <QMessageBox>
#include <QDesktopServices>
#include <QUrl>
#include <QCloseEvent>
#include <QProcess>
#include <QTimer>
#include <QClipboard>
#include <QSignalBlocker>

#include "CampusKeychain.h"
#include "CampusUI.h"
#include "TrayMark.hpp"
#include "CampusRoute.hpp"

MainWindow::MainWindow(SingleApplication *parentApp, QWidget *parent) :
    QDialog(parent),
    ui(new Ui::MainWindow),
    app(parentApp)
{
    // 关机时接收退出信号，释放socket
    QObject::connect(app, &SingleApplication::aboutToQuit, this, &MainWindow::QuitDrcom);

    qDebug()<<"MainWindow constructor";
	ui->setupUi(this);

	CURR_STATE = STATE_OFFLINE;

	// 记住窗口大小功能
	QSettings settings;
	restoreGeometry(settings.value("mainWindowGeometry").toByteArray());

	// 获取mac地址
	foreach(QNetworkInterface i, QNetworkInterface::allInterfaces()) {
		if (!i.flags().testFlag(QNetworkInterface::IsLoopBack)) {
            if (i.hardwareAddress().length() == 17)
                ui->comboBoxMAC->addItem(i.hardwareAddress() + " " + i.name());
		}
	}
	ui->comboBoxMAC->addItem(CUSTOM_MAC);

	// 重启功能
	restartAction = new QAction(tr("Re&start"), this);
	connect(restartAction, &QAction::triggered, this, &MainWindow::RestartDrcomByUser);

	// 创建托盘菜单和图标
	// 托盘菜单选项
	restoreAction = new QAction(tr("&Restore"), this);
	connect(restoreAction, &QAction::triggered, this, &MainWindow::ShowLoginWindow);
	logOutAction = new QAction(tr("&Logout"), this);
	connect(logOutAction, &QAction::triggered, this, &MainWindow::UserLogOut);
	quitAction = new QAction(tr("&Quit"), this);
	connect(quitAction, &QAction::triggered, this, &MainWindow::QuitDrcom);
	// 新建菜单
	trayIconMenu = new QMenu(this);
	stateAction=trayIconMenu->addAction(QStringLiteral("未连接"));
    stateAction->setEnabled(false);
    trayIconMenu->addSeparator();
    restoreAction->setText(QStringLiteral("打开吉大校园网"));
    logOutAction->setText(QStringLiteral("断开连接"));
    restartAction->setText(QStringLiteral("重新启动"));
    quitAction->setText(QStringLiteral("退出吉大校园网"));
    quitAction->setMenuRole(QAction::NoRole);
    trayIconMenu->addAction(restoreAction);
    connectAction=trayIconMenu->addAction(QStringLiteral("连接校园网"));
    connect(connectAction,&QAction::triggered,this,[this]{
        if (CURR_STATE!=STATE_OFFLINE || recovery.pending) return;
        if (ui->lineEditAccount->text().trimmed().isEmpty() || ui->lineEditPass->text().isEmpty())
            ShowLoginWindow();
        else ui->pushButtonLogin->click();
    });
    trayIconMenu->addAction(logOutAction);
    copyAction=trayIconMenu->addAction(QStringLiteral("复制 IP 地址"));
    connect(copyAction,&QAction::triggered,this,[this]{
        if (CURR_STATE==STATE_ONLINE && !ui->labelIp->text().isEmpty())
            QApplication::clipboard()->setText(ui->labelIp->text());
    });
    trayIconMenu->addSeparator();
    wakeAction=trayIconMenu->addAction(QStringLiteral("唤醒自动重连"));
    keepAction=trayIconMenu->addAction(QStringLiteral("保持在线"));
    acAction=trayIconMenu->addAction(QStringLiteral("仅接电源时保持在线"));
    trayIconMenu->addSeparator();
    auto *options=trayIconMenu->addMenu(QStringLiteral("启动与显示"));
    loginAction=options->addAction(QStringLiteral("登录 Mac 时启动"));
    menuAction=options->addAction(QStringLiteral("仅在菜单栏运行"));
    auto *settingsAction=options->addAction(QStringLiteral("管理系统登录项…"));
    settingsAction->setMenuRole(QAction::NoRole);
    connect(settingsAction,&QAction::triggered,this,[]{MacPower::openLoginSettings();});
    trayIconMenu->addAction(restartAction);
    trayIconMenu->addAction(quitAction);

// 新建托盘图标
	trayIcon = new QSystemTrayIcon(this);
	trayIcon->setContextMenu(trayIconMenu);
	// 设置托盘菜单响应函数
	connect(trayIcon, &QSystemTrayIcon::activated, this, &MainWindow::IconActivated);
	// 设置托盘图标和窗口图标
	SetIcon(false);
	// 显示出来托盘图标
	trayIcon->show();

	// 创建窗口菜单
	aboutAction = new QAction(QStringLiteral("关于与致谢…"), this);
    aboutAction->setMenuRole(QAction::NoRole);
    options->addSeparator();
    options->addAction(aboutAction);
	connect(aboutAction, &QAction::triggered, this, &MainWindow::AboutDrcom);
	windowMenu = new QMenu(QStringLiteral("帮助"), this);
	windowMenu->addAction(aboutAction);
	windowMenu->addAction(logOutAction);
	ui->menuBar->addMenu(windowMenu);
	// 重启是个专门的菜单按钮
	ui->menuBar->addAction(restartAction);

	// 读取配置文件
	LoadSettings();
    CampusUI::setup(this, ui);
    SetupOptions();

	// 设置回调函数
	dogcomController = new DogcomController();
	connect(dogcomController, &DogcomController::HaveBeenOffline,
		this, &MainWindow::HandleOffline);
	connect(dogcomController, &DogcomController::HaveLoggedIn,
		this, &MainWindow::HandleLoggedIn);
	connect(dogcomController, &DogcomController::HaveObtainedIp,
		this, &MainWindow::HandleIpAddress);

	// 验证手动输入的mac地址
    macValidator = new QRegularExpressionValidator(QRegularExpression("[0-9a-fA-F]{2}(:[0-9a-fA-F]{2}){5}"), this);
	ui->lineEditMAC->setValidator(macValidator);

	// 尚未登录 不可注销
	DisableLogOutButton(true);

	QSettings s(SETTINGS_FILE_NAME);
    s.remove(ID_RESTART_TIMES);
    startupTimer.setSingleShot(true);
    connect(&startupTimer,&QTimer::timeout,this,&MainWindow::TryStartup);
    if (bAutoLogin && bRemember) startupTimer.start(0);
    auto cancel=[this]{
        if (!startupTimer.isActive()) return;
        startupTimer.stop();
        ResetOffline(QStringLiteral("未连接"));
    };
    connect(ui->lineEditAccount,&QLineEdit::textEdited,this,cancel);
    connect(ui->lineEditPass,&QLineEdit::textEdited,this,cancel);
    connect(ui->lineEditMAC,&QLineEdit::textEdited,this,cancel);
    connect(ui->comboBoxMAC,&QComboBox::currentTextChanged,this,cancel);
    connect(ui->checkBoxAutoLogin,&QCheckBox::toggled,this,cancel);
}

void MainWindow::TryStartup() {
    startupTimer.stop();
    if (bQuit || bRestart || CURR_STATE!=STATE_OFFLINE || recovery.pending ||
        !ui->checkBoxAutoLogin->isChecked() || !ui->checkBoxRemember->isChecked()) return;
    const QString expected=QSettings(SETTINGS_FILE_NAME).value("knownRoute").toString();
    if (expected.isEmpty() || ui->lineEditPass->text().isEmpty()) {
        ResetOffline(QStringLiteral("请先手动连接一次"));
        ShowLoginWindow();
        return;
    }
    if (recovery.sleeping || campusRoute()!=expected) {
        if (++startupChecks>=30) {ResetOffline(QStringLiteral("未匹配上次网络"));return;}
        const auto msg=QStringLiteral("等待校园网");
        CampusUI::status(this,msg);
        UpdateTray(msg,false);
        startupTimer.start(2000);
        return;
    }
    startupLogin=true;
    ui->pushButtonLogin->click();
    if (CURR_STATE==STATE_OFFLINE) startupLogin=false;
}

void MainWindow::PresentAtLaunch() {
    QSettings s(SETTINGS_FILE_NAME);
    const bool first=!s.value("seenMenu12",false).toBool();
    s.setValue("seenMenu12",true);
    if (first || !ui->checkBoxHideLoginWindow->isChecked() ||
        !trayIcon->isVisible() || (!menuAction->isChecked() && !bAutoLogin))
        ShowLoginWindow();
}

void MainWindow::SyncLogin() {
    using Status=MacPower::LoginStatus;
    auto status=MacPower::loginStatus();
    const QString text=status==Status::Approval ? QStringLiteral("待批准登录项…") :
        (status==Status::Unsupported ? QStringLiteral("管理登录项…") : QStringLiteral("登录 Mac 时启动"));
    loginBox->setText(text);
    loginAction->setText(text);
    loginAction->setChecked(status==Status::On);
    loginBox->setChecked(status==Status::On);
}

void MainWindow::ChangeLogin(bool enable) {
    const auto status=MacPower::loginStatus();
    if (status==MacPower::LoginStatus::Unsupported || status==MacPower::LoginStatus::Approval) {
        MacPower::openLoginSettings();
    } else if (enable!=(status==MacPower::LoginStatus::On)) {
        std::string error;
        if (!MacPower::setLogin(enable,error)) {
            QMessageBox box(QMessageBox::Warning,QStringLiteral("系统登录项"),
                QStringLiteral("未能修改登录项。可在系统设置中手动添加或移除 JLU Campus。"),
                QMessageBox::Cancel,this);
            box.setInformativeText(QString::fromStdString(error));
            auto *open=box.addButton(QStringLiteral("打开系统设置"),QMessageBox::AcceptRole);
            box.exec();
            if (box.clickedButton()==open) MacPower::openLoginSettings();
        } else if (enable && MacPower::loginStatus()==MacPower::LoginStatus::Approval) {
            MacPower::openLoginSettings();
        }
    }
    SyncLogin();
}

void MainWindow::ApplyMenu(bool enabled) {
    bool available=trayIcon->isVisible();
#ifdef Q_OS_MACOS
    available=available && QSystemTrayIcon::isSystemTrayAvailable();
#endif
    if (!available || !MacPower::setMenuOnly(enabled)) {
        if (!available) MacPower::setMenuOnly(false);
        QSignalBlocker guard(menuAction);
        bool fallback=available && !enabled;
        menuAction->setChecked(fallback);
        findChild<QCheckBox*>("menuOnly")->setChecked(fallback);
        QSettings(SETTINGS_FILE_NAME).setValue("menuOnly",fallback);
        ShowLoginWindow();
    }
}

void MainWindow::SetupOptions() {
    auto *divider=new QFrame(this);
    divider->setFrameShape(QFrame::HLine);
    divider->setFrameShadow(QFrame::Plain);
    divider->setForegroundRole(QPalette::Mid);
    auto *box=new QGridLayout;
    box->setVerticalSpacing(7);
    box->setHorizontalSpacing(14);
    auto add=[&](QAction *a, const QString &caption, const QString &key, bool value,int row,int col) {
        auto *b=new QCheckBox(caption,this);
        b->setObjectName(key);
        a->setCheckable(true);
        a->setChecked(QSettings(SETTINGS_FILE_NAME).value(key,value).toBool());
        b->setChecked(a->isChecked());
        connect(b,&QCheckBox::toggled,a,&QAction::setChecked);
        connect(a,&QAction::toggled,b,&QCheckBox::setChecked);
        connect(a,&QAction::toggled,this,[key](bool on){QSettings(SETTINGS_FILE_NAME).setValue(key,on);});
        box->addWidget(b,row,col);
        return b;
    };
    auto *wake=add(wakeAction,QStringLiteral("唤醒自动重连"),"resumeOnWake",true,0,0);
    wake->setToolTip(QStringLiteral("只恢复睡眠前已连接的会话。手动断开后不会重连。"));
    auto *hold=add(keepAction,QStringLiteral("保持在线"),"stayOnline",false,0,1);
    hold->setToolTip(QStringLiteral("连接时阻止闲置睡眠，仍可锁屏和熄屏。"));
    auto *menu=add(menuAction,QStringLiteral("仅在菜单栏运行"),"menuOnly",true,1,0);
    menu->setToolTip(QStringLiteral("隐藏 Dock 图标。关闭窗口后，从菜单栏可再次打开或退出。"));
    connect(menuAction,&QAction::toggled,this,&MainWindow::ApplyMenu);
    ApplyMenu(menuAction->isChecked());
    loginBox=new QCheckBox(this);
    loginBox->setToolTip(QStringLiteral("登录 macOS 时启动本应用。自动连接校园网需要单独开启。"));
    box->addWidget(loginBox,1,1);
    loginAction->setCheckable(true);
    connect(loginBox,&QCheckBox::clicked,this,&MainWindow::ChangeLogin);
    connect(loginAction,&QAction::triggered,this,&MainWindow::ChangeLogin);
    connect(trayIconMenu,&QMenu::aboutToShow,this,&MainWindow::SyncLogin);
    connect(qApp,&QGuiApplication::applicationStateChanged,this,[this](Qt::ApplicationState st){
        if (st==Qt::ApplicationActive) SyncLogin();
    });
    SyncLogin();
    auto *ac=add(acAction,QStringLiteral("仅接电源时"),"pluggedOnly",false,2,1);
    ac->setVisible(keepAction->isChecked());
    acAction->setEnabled(keepAction->isChecked());
    connect(keepAction,&QAction::toggled,ac,&QCheckBox::setVisible);
    connect(keepAction,&QAction::toggled,acAction,&QAction::setEnabled);
    powerLabel=new QLabel(this);
    powerLabel->setWordWrap(true);
    auto tint=powerLabel->font();
    tint.setPointSizeF(qMax(11.,tint.pointSizeF()-1));
    powerLabel->setFont(tint);
    box->addWidget(powerLabel,3,0,1,2);
    const int index=ui->verticalLayoutOutside->indexOf(ui->pushButtonLogin);
    ui->verticalLayoutOutside->insertWidget(index,divider);
    ui->verticalLayoutOutside->insertLayout(index+1,box);
    retryTimer.setSingleShot(true);
    connect(&retryTimer,&QTimer::timeout,this,&MainWindow::TryRecover);
    power=std::make_unique<MacPower>([this](MacPower::Event e){PowerEvent(e);});
    connect(keepAction,&QAction::toggled,this,&MainWindow::RefreshPower);
    connect(acAction,&QAction::toggled,this,&MainWindow::RefreshPower);
    connect(wakeAction,&QAction::toggled,this,[this](bool on){
        if (!on && recovery.pending) CancelRecovery();
    });
    RefreshPower();
    adjustSize();
}

void MainWindow::RefreshPower() {
    bool want=keepAction->isChecked(), acOnly=acAction->isChecked();
    bool ac=!acOnly || power->onAC();
    bool active=recovery.keepAwake(want,acOnly,ac) && !bQuit && !bRestart;
    bool ok=power->setIdleBlock(active);
    QString hint;
    if (!ok) hint=QStringLiteral("系统未能切换睡眠设置，请重试。");
    else if (!want) hint=QStringLiteral("允许 Mac 在闲置时睡眠。");
    else if (!ac) hint=QStringLiteral("电池供电中，接入电源后生效。");
    else if (!active) hint=QStringLiteral("连接后防止闲置睡眠，仍可锁屏和熄屏。");
    else hint=QStringLiteral("已阻止闲置睡眠。合盖或手动睡眠可能断网。");
    if (powerLabel->text()!=hint) powerLabel->setText(hint);
    keepAction->setText(!ok ? QStringLiteral("保持在线（设置失败）") :
        (want && !ac ? QStringLiteral("保持在线（等待接电）") : QStringLiteral("保持在线")));
}

void MainWindow::PowerEvent(MacPower::Event e) {
    if (bQuit || bRestart) return;
    if (e==MacPower::Event::Power) {RefreshPower();return;}
    const bool worker=CURR_STATE!=STATE_OFFLINE;
    if (e==MacPower::Event::Sleep) {
        if (recovery.sleeping) return;
        retryTimer.stop();
        recovery.beforeSleep(wakeAction->isChecked(),worker);
        if (worker) dogcomController->LogOut();
        if (recovery.pending) WaitForNetwork(0);
    } else {
        bool previouslySleeping=recovery.sleeping;
        recovery.wake(wakeAction->isChecked(),worker);
        if (!previouslySleeping && recovery.draining && worker) dogcomController->LogOut();
        if (recovery.pending) WaitForNetwork(2500);
    }
    RefreshPower();
}

void MainWindow::WaitForNetwork(int ms) {
    retryTimer.stop();
    if (!recovery.pending) return;
    SetDisableInput(true);
    ui->labelIp->hide();
    ui->pushButtonLogin->setText(QStringLiteral("取消重连"));
    ui->pushButtonLogin->setEnabled(true);
    logOutAction->setText(QStringLiteral("取消重连"));
    logOutAction->setEnabled(true);
    const QString message=recovery.sleeping?QStringLiteral("等待唤醒"):QStringLiteral("等待校园网");
    CampusUI::status(this,message);
    UpdateTray(message,true);
    if (!recovery.sleeping && !recovery.draining && CURR_STATE==STATE_OFFLINE)
        retryTimer.start(ms);
}

void MainWindow::TryRecover() {
    if (bQuit || bRestart || CURR_STATE!=STATE_OFFLINE || !recovery.pending) return;
    const auto route=campusRoute();
    switch(recovery.poll(!route.isEmpty() && route==lastRoute)) {
    case Recovery::Next::Nothing: return;
    case Recovery::Next::Wait: WaitForNetwork(2000);return;
    case Recovery::Next::Expired: ResetOffline(QStringLiteral("请检查校园网"));return;
    case Recovery::Next::Connect: break;
    }
    account=ui->lineEditAccount->text();
    password=ui->lineEditPass->text();
    account=account.trimmed();
    if (account.isEmpty() || password.isEmpty() || mac_addr.size()!=17) {
        ResetOffline(QStringLiteral("请重新登录"));return;
    }
    CURR_STATE=STATE_LOGGING;
    const QString message=QStringLiteral("正在重连 · %1/3").arg(recovery.attempts);
    CampusUI::status(this,message);
    UpdateTray(message,true);
    dogcomController->Login(account,password,mac_addr);
}

void MainWindow::CancelRecovery() {
    retryTimer.stop();
    recovery.cancel();
    RefreshPower();
    if (CURR_STATE!=STATE_OFFLINE) {
        manualStop=true;
        ui->pushButtonLogin->setEnabled(false);
        logOutAction->setEnabled(false);
        dogcomController->LogOut();
    } else ResetOffline(QStringLiteral("未连接"));
}

void MainWindow::ResetOffline(const QString &message) {
    retryTimer.stop();
    recovery.cancel();
    manualStop=false;
    CURR_STATE=STATE_OFFLINE;
    ui->pushButtonLogin->setText(QStringLiteral("连接校园网"));
    ui->labelIp->hide();
    ui->labelIp->clear();
    SetDisableInput(false);
    logOutAction->setText(QStringLiteral("断开连接"));
    DisableLogOutButton(true);
    CampusUI::status(this,message);
    UpdateTray(message,false);
    RefreshPower();
}

void MainWindow::AboutDrcom() {
	QMessageBox::about(this,QStringLiteral("吉大校园网"),
        QStringLiteral("<h3>JLU Campus 1.2.0</h3>Apple Silicon · 非官方社区版"
        "<p>基于 <a href='https://github.com/jsy061030/drcom-jlu-qt-macOS'>jsy061030 的 macOS 分支</a>（4ccf68e），"
        "源自 <a href='https://github.com/code4lala/drcom-jlu-qt'>code4lala/drcom-jlu-qt</a>。</p>"
        "<p>感谢 mchome/dogcom、drcoms、Itay Grudev 和所有贡献者。</p>"
        "<p>许可与源码见应用包 Contents/Resources 下的 NOTICE.md 和 Source.zip。</p>"));
}

void MainWindow::closeEvent(QCloseEvent *event) {
	QSettings settings;
	settings.setValue("mainWindowGeometry", saveGeometry());
	if (menuAction->isChecked() && trayIcon->isVisible()) {
        hide();
        event->ignore();
        return;
    }
	if (CURR_STATE == STATE_OFFLINE && !recovery.pending) {
		QuitDrcom();
	}
}

void MainWindow::ShowLoginWindow() {
    if (bQuit || bRestart) return;
    MacPower::activate();
    showNormal();
    raise();
    activateWindow();
}

void MainWindow::RestartDrcom()
{
    if (CURR_STATE == STATE_LOGGING) return;
    bRestart=true;
    retryTimer.stop(); recovery.cancel(); RefreshPower();
    if(CURR_STATE==STATE_ONLINE)
        dogcomController->LogOut();
    else if(CURR_STATE==STATE_OFFLINE){
        qDebug() << "quiting current instance...";
        qApp->quit();
        qDebug() << "Restarting Drcom...";
        qApp->setProperty("campusRestart", true);
        qDebug() << "Restart done.";
    }
    // else if(CURR_STATE==STATE_LOGGING)
    // 正在登录时候退出，假装没看到，不理
}

void MainWindow::QuitDrcom() {
    if (bRestart) return;
	// 退出之前恢复重试计数
    QSettings s(SETTINGS_FILE_NAME);
    s.setValue(ID_RESTART_TIMES, 0);
	qDebug() << "QuitDrcom";

    // TODO : release socket
    bQuit=true;
    retryTimer.stop(); recovery.cancel(); RefreshPower();
    if(CURR_STATE!=STATE_OFFLINE)
        dogcomController->LogOut();
    else
        // qApp->quit();
        QTimer::singleShot(0, qApp, SLOT(quit()));
    // else if(CURR_STATE==STATE_LOGGING)
    // 正在登录时候退出，假装没看到，不理

    // qApp->quit()调用放到了注销响应那块
}

void MainWindow::RestartDrcomByUser()
{
	// 重启之前恢复重试计数
	QSettings s(SETTINGS_FILE_NAME);
	s.setValue(ID_RESTART_TIMES, 0);
	RestartDrcom();
}

void MainWindow::IconActivated(QSystemTrayIcon::ActivationReason reason)
{
	switch (reason) {
	case QSystemTrayIcon::DoubleClick: {
		restoreAction->activate(restoreAction->Trigger);
		break;
	}
	default:
		break;
	}
}

void MainWindow::LoadSettings() {
	QSettings s(SETTINGS_FILE_NAME);
	account = s.value(ID_ACCOUNT, "").toString();
	mac_addr = s.value(ID_MAC, "").toString();
    bRemember = s.value(ID_REMEMBER, false).toBool();
    bAutoLogin = s.value(ID_AUTO_LOGIN, false).toBool();
    bHideWindow = s.value(ID_HIDE_WINDOW, true).toBool();
    bNotShowWelcome = s.value(ID_NOT_SHOW_WELCOME, true).toBool();
	ui->lineEditAccount->setText(account);
	SetMAC(mac_addr);
    QSignalBlocker blockRemember(ui->checkBoxRemember), blockAuto(ui->checkBoxAutoLogin);
    if (bRemember)
		ui->checkBoxRemember->setCheckState(Qt::CheckState::Checked);
	else
		ui->checkBoxRemember->setCheckState(Qt::CheckState::Unchecked);
    if (bAutoLogin)
		ui->checkBoxAutoLogin->setCheckState(Qt::CheckState::Checked);
	else
		ui->checkBoxAutoLogin->setCheckState(Qt::CheckState::Unchecked);
    if(bHideWindow)
        ui->checkBoxHideLoginWindow->setCheckState(Qt::CheckState::Checked);
    else
        ui->checkBoxHideLoginWindow->setCheckState(Qt::CheckState::Unchecked);
    if(bNotShowWelcome)
        ui->checkBoxNotShowWelcome->setCheckState(Qt::CheckState::Checked);
    else
        ui->checkBoxNotShowWelcome->setCheckState(Qt::CheckState::Unchecked);

    // 密码加密处理
    password = bRemember ? CampusKeychain::read(account) : QString();
    if (bRemember && password.isEmpty()) {
        bAutoLogin = false;
        bRemember = false;
        ui->checkBoxAutoLogin->setChecked(false);
        ui->checkBoxRemember->setChecked(false);
        s.setValue(ID_AUTO_LOGIN, false);
        s.setValue(ID_REMEMBER, false);
        s.setValue(ID_RESTART_TIMES, 0);
        s.setValue(ID_HIDE_WINDOW, false);
        ui->checkBoxHideLoginWindow->setChecked(false);
        QMessageBox::warning(this, APP_NAME, QStringLiteral("未能读取钥匙串。请手动登录，或在钥匙串访问中检查授权。"));
    }
    ui->lineEditPass->setText(password);
}

void MainWindow::SaveSettings() {
	QSettings s(SETTINGS_FILE_NAME);
	s.setValue(ID_ACCOUNT, account);
	s.setValue(ID_MAC, mac_addr);
    s.setValue(ID_REMEMBER, bRemember);
    s.setValue(ID_AUTO_LOGIN, bAutoLogin);

    // 密码加密处理
    s.remove(ID_PASSWORD);
    if (bRemember && !lastRoute.isEmpty()) s.setValue("knownRoute",lastRoute);
    else s.remove("knownRoute");
    const OSStatus result = bRemember ? CampusKeychain::save(account,password) : CampusKeychain::forget();
    if (result != errSecSuccess) {
        const bool wasSaving = bRemember;
        bRemember = bAutoLogin = false;
        s.setValue(ID_REMEMBER, false);
        s.setValue(ID_AUTO_LOGIN, false);
        ui->checkBoxRemember->setChecked(false);
        ui->checkBoxAutoLogin->setChecked(false);
        QMessageBox::warning(this, APP_NAME, wasSaving ?
            QStringLiteral("钥匙串保存失败。已关闭自动登录。") :
            QStringLiteral("无法删除钥匙串记录，请在钥匙串访问中搜索 local.shawn.JLUCampus.credential.v1 并手动删除。"));
    }
}

void MainWindow::SetMAC(const QString &m)
{
	for (int i = 0; i < ui->comboBoxMAC->count(); i++) {
		QString s = ui->comboBoxMAC->itemText(i);
		if (!s.compare(CUSTOM_MAC))continue;
		if (s.indexOf(m) != -1) {
			//当前列表中有该mac地址
			ui->comboBoxMAC->setCurrentIndex(i);
			return;
		}
	}
	// 当前列表中没有该mac地址，填充到输入框中
	ui->comboBoxMAC->setCurrentText(CUSTOM_MAC);
	ui->lineEditMAC->setText(m);
}

MainWindow::~MainWindow()
{
    qDebug()<<"MainWindow destructor";
	retryTimer.stop();
    power.reset();
    delete ui;
    delete restartAction;
    delete restoreAction;
    delete logOutAction;
    delete quitAction;
    delete trayIconMenu;
    delete trayIcon;
    delete aboutAction;
    delete windowMenu;
    delete dogcomController;
    delete macValidator;
}

void MainWindow::on_checkBoxAutoLogin_toggled(bool checked)
{
	if (!checked || (bRemember && CURR_STATE==STATE_ONLINE)) {
        bAutoLogin=checked;
        QSettings(SETTINGS_FILE_NAME).setValue(ID_AUTO_LOGIN,checked);
    }
    if (checked) {
        ui->checkBoxRemember->setChecked(true);
	}
}

void MainWindow::on_checkBoxRemember_toggled(bool checked) {
    if (!checked) {
        QSettings settings(SETTINGS_FILE_NAME);
        settings.setValue(ID_AUTO_LOGIN, false);
        settings.setValue(ID_REMEMBER, false);
        settings.remove("knownRoute");
        if (CampusKeychain::forget() != errSecSuccess)
            QMessageBox::warning(this, APP_NAME, QStringLiteral("未能移除钥匙串记录。请在钥匙串访问中删除 local.shawn.JLUCampus.credential.v1。"));
		ui->checkBoxAutoLogin->setChecked(false);
	}
}

void MainWindow::on_comboBoxMAC_currentTextChanged(const QString &arg1)
{
	if (!arg1.compare(CUSTOM_MAC)) {
		ui->lineEditMAC->setDisabled(false);
	}
	else {
		ui->lineEditMAC->setDisabled(true);
	}
}

void MainWindow::on_pushButtonLogin_clicked()
{
    startupTimer.stop();
	if (recovery.pending) { CancelRecovery(); return; }
    if (recovery.sleeping || bQuit || bRestart) return;
    if (CURR_STATE == STATE_ONLINE) {
        ui->pushButtonLogin->setDisabled(true);
        CampusUI::status(this, QStringLiteral("正在断开…"));
        UserLogOut();
        return;
    }
    if (CURR_STATE != STATE_OFFLINE) return;
    GetInputs();
    account = account.trimmed();
    if (account.toUtf8().size() > 36 || password.toUtf8().size() > 16 ||
        password.toUtf8().size() != password.size() || account.toUtf8().size() != account.size()) {
        QMessageBox::warning(this, APP_NAME, QStringLiteral("此版支持最多 36 个 ASCII 字符的用户名和 16 个 ASCII 字符的密码。请核对账号格式。"));
        showNormal();
        return;
    }
	if (!account.compare("")
		|| !password.compare("")
        || !mac_addr.compare("")) {
		QMessageBox::warning(this, APP_NAME, tr("Input can not be empty!"));
		return;
	}
	if (mac_addr.length() != 17) {
		QMessageBox::warning(this, APP_NAME, tr("Illegal MAC address!"));
		return;
	}
	// 输入无误，执行登录操作
	// 先禁用输入框和按钮
	SetDisableInput(true);
	CURR_STATE = STATE_LOGGING;
    manualStop=false;
    UpdateTray(QStringLiteral("正在连接"),true);
    CampusUI::status(this, QStringLiteral("正在连接…"));
    ui->pushButtonLogin->setText(QStringLiteral("正在验证账号…"));
	dogcomController->Login(account, password, mac_addr);
}

void MainWindow::SetDisableInput(bool yes)
{
	ui->lineEditAccount->setDisabled(yes);
	ui->lineEditPass->setDisabled(yes);
	ui->comboBoxMAC->setDisabled(yes);
	ui->lineEditMAC->setDisabled(yes);
	ui->checkBoxRemember->setDisabled(yes);
	ui->checkBoxAutoLogin->setDisabled(yes);
	ui->pushButtonLogin->setDisabled(yes);
	if (!yes) {
		// 要启用输入框
		if (ui->comboBoxMAC->currentText().compare(CUSTOM_MAC)) {
			// 当前选的不是自定义mac地址
			ui->lineEditMAC->setDisabled(true);
		}
	}
}

void MainWindow::SetIcon(bool online) {
    UpdateTray(online?QStringLiteral("已连接"):QStringLiteral("未连接"),false);
}
void MainWindow::UpdateTray(const QString &message, bool busy) {
    const auto mode=busy ? TrayMark::Mode::Pending :
        (CURR_STATE==STATE_ONLINE ? TrayMark::Mode::Online : TrayMark::Mode::Offline);
    if (trayIcon->property("campusMode").toString()!=QString::number(int(mode))) {
        trayIcon->setIcon(TrayMark::icon(mode));
        trayIcon->setProperty("campusMode",QString::number(int(mode)));
    }
    const QString text=QStringLiteral("吉大校园网 · ")+message;
    trayIcon->setToolTip(text);
    stateAction->setText(text);
    connectAction->setVisible(!busy && CURR_STATE==STATE_OFFLINE);
    logOutAction->setVisible(CURR_STATE==STATE_ONLINE || recovery.pending);
    copyAction->setVisible(CURR_STATE==STATE_ONLINE && !busy && !ui->labelIp->text().isEmpty());
    restartAction->setEnabled(!busy);
}

void MainWindow::GetInputs() {
	account = ui->lineEditAccount->text();
	password = ui->lineEditPass->text();
	if (ui->lineEditMAC->isEnabled()) {
		mac_addr = ui->lineEditMAC->text();
	}
	else {
		mac_addr = ui->comboBoxMAC->currentText();
	}
	mac_addr = mac_addr.remove(17, mac_addr.length()).toUpper();
    bRemember = ui->checkBoxRemember->checkState();
    bAutoLogin = ui->checkBoxAutoLogin->checkState();
}

void MainWindow::HandleOffline(int reason) {
    CURR_STATE=STATE_OFFLINE;
    const bool background=startupLogin && !isVisible();
    startupLogin=false;
    if (bQuit) { qApp->quit();return; }
    if (bRestart) { qApp->setProperty("campusRestart",true);qApp->quit();return; }
    if (manualStop) { ResetOffline(QStringLiteral("未连接"));return; }
    const bool temporary=reason==OFF_CHALLENGE_FAILED || reason==OFF_TIMEOUT ||
        reason==OFF_SERVER_BUSY || reason==OFF_BIND_FAILED;
    if (background && temporary && !recovery.draining) { ResetOffline(QStringLiteral("自动登录失败"));return; }
    if (recovery.draining) {
        recovery.draining=false;
        if (recovery.pending && (temporary || reason==OFF_USER_LOGOUT)) {
            WaitForNetwork(2500);
            return;
        }
        ResetOffline(QStringLiteral("未连接"));return;
    }
    if (temporary && recovery.retry()) { WaitForNetwork(recovery.delay());return; }
    bool quiet=recovery.pending || recovery.sleeping;
    ResetOffline(quiet?QStringLiteral("重连已停止"):QStringLiteral("未连接"));
    if (reason==OFF_USER_LOGOUT || (quiet && temporary)) return;
    switch(reason) {
    case OFF_BIND_FAILED:
        QMessageBox::warning(this,APP_NAME,QStringLiteral("认证端口被占用，请退出其他校园网客户端。"));break;
    case OFF_CHALLENGE_FAILED:
        QMessageBox::warning(this,APP_NAME,QStringLiteral("认证服务器未响应，请检查是否已连接校园网。"));break;

case OFF_CHECK_MAC: {
		QMessageBox::critical(this, tr("Login failed"), tr("Someone is using this account with wired"));
		break;
	}
	case OFF_SERVER_BUSY: {
		QMessageBox::critical(this, tr("Login failed"), tr("The server is busy, please log back in again"));
		break;
	}
	case OFF_WRONG_PASS: {
		QMessageBox::critical(this, tr("Login failed"), tr("Account and password not match"));
		break;
	}
	case OFF_NOT_ENOUGH: {
		QMessageBox::critical(this, tr("Login failed"), tr("The cumulative time or traffic for this account has exceeded the limit"));
		break;
	}
	case OFF_FREEZE_UP: {
		QMessageBox::critical(this, tr("Login failed"), tr("This account is suspended"));
		break;
	}
	case OFF_NOT_ON_THIS_IP: {
		QMessageBox::critical(this, tr("Login failed"), tr("IP address does not match, this account can only be used in the specified IP address"));
		break;
	}
	case OFF_NOT_ON_THIS_MAC: {
		QMessageBox::critical(this, tr("Login failed"), tr("MAC address does not match, this account can only be used in the specified IP and MAC address"));
		break;
	}
	case OFF_TOO_MUCH_IP: {
		QMessageBox::critical(this, tr("Login failed"), tr("This account has too many IP addresses"));
		break;
	}
	case OFF_UPDATE_CLIENT: {
		QMessageBox::critical(this, tr("Login failed"), tr("The client version is incorrect"));
		break;
	}
	case OFF_NOT_ON_THIS_IP_MAC: {
		QMessageBox::critical(this, tr("Login failed"), tr("This account can only be used on specified MAC and IP address"));
		break;
	}
	case OFF_MUST_USE_DHCP: {
		QMessageBox::critical(this, tr("Login failed"), tr("Your PC set up a static IP, please change to DHCP, and then re-login"));
		break;
	}
	case OFF_TIMEOUT:
        QMessageBox::warning(this,APP_NAME,QStringLiteral("校园网认证超时，请检查网络后重试。"));break;

case OFF_UNKNOWN:
	default:
		QMessageBox::critical(this, tr("You have been offline"), tr("Unknow reason"));
		break;
	}
	if (reason == OFF_WRONG_PASS) {
        ui->lineEditPass->clear();
        ui->checkBoxRemember->setChecked(false);
        ui->checkBoxAutoLogin->setChecked(false);
		// 清除已保存的密码
		account = "";
		password = "";
        bRemember = false;
        bAutoLogin = false;
		SaveSettings();
	}
	// 重新启用输入
	SetDisableInput(false);
	SetIcon(false);
	// 禁用注销按钮
	DisableLogOutButton(true);
	// 显示出窗口
	ShowLoginWindow();
}

void MainWindow::HandleLoggedIn() {
    if (recovery.draining || recovery.sleeping || bQuit || bRestart || manualStop) {
        dogcomController->LogOut();return;
    }
    startupLogin=false;
    bool restored=recovery.pending;
    recovery.connected();
    const auto now=campusRoute();
    if (!restored || !now.isEmpty()) lastRoute=now;
    retryTimer.stop();
    CURR_STATE=STATE_ONLINE;
    CampusUI::status(this,QStringLiteral("已连接"));
    ui->pushButtonLogin->setText(QStringLiteral("断开连接"));
    ui->pushButtonLogin->setEnabled(true);
    logOutAction->setText(QStringLiteral("断开连接"));
    SetIcon(true);
    DisableLogOutButton(false);
    RefreshPower();
    ui->checkBoxAutoLogin->setEnabled(bRemember);
    if (restored) return;
    QSettings s(SETTINGS_FILE_NAME);
    if (!s.value(ID_NOT_SHOW_WELCOME,true).toBool())
        QDesktopServices::openUrl(QUrl("http://login.jlu.edu.cn/notice.php"));
    if (!bRemember) {account.clear();password.clear();}
    SaveSettings();
}

void MainWindow::HandleIpAddress(const QString &ip)
{
	ui->labelIp->setText(ip);
    ui->labelIp->show();
    copyAction->setVisible(CURR_STATE==STATE_ONLINE && !ip.isEmpty());
}

void MainWindow::UserLogOut() {
    if (recovery.pending) { CancelRecovery();return; }
    if (CURR_STATE!=STATE_ONLINE) return;
    manualStop=true;
    recovery.cancel();
    retryTimer.stop();
    RefreshPower();
    CampusUI::status(this,QStringLiteral("正在断开…"));
    UpdateTray(QStringLiteral("正在断开"),true);
    ui->pushButtonLogin->setEnabled(false);
    DisableLogOutButton(true);
    dogcomController->LogOut();
}

void MainWindow::DisableLogOutButton(bool yes) {
	if (yes) {
		logOutAction->setDisabled(true);
	}
	else {
		logOutAction->setEnabled(true);
	}
}

void MainWindow::on_checkBoxNotShowWelcome_toggled(bool checked)
{
    QSettings s(SETTINGS_FILE_NAME);
    s.setValue(ID_NOT_SHOW_WELCOME, checked);
}

void MainWindow::on_checkBoxHideLoginWindow_toggled(bool checked)
{
    QSettings s(SETTINGS_FILE_NAME);
    s.setValue(ID_HIDE_WINDOW, checked);
}

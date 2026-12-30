#pragma once
#include <QApplication>
#include <QLabel>
#include <QDialog>
#include <QHBoxLayout>
#include <QComboBox>
#include <QIcon>
#include <QMenu>
#include <QAction>
#include <QPushButton>

namespace CampusUI {
template<class Form>
void setup(QDialog *dialog, Form *ui) {
    dialog->setWindowTitle(QStringLiteral("吉大校园网"));
    dialog->setMinimumWidth(394);
    ui->verticalLayout->setContentsMargins(14,8,14,12);
    ui->verticalLayoutOutside->setSpacing(15);
    ui->gridLayoutInput->setHorizontalSpacing(14);
    ui->gridLayoutInput->setVerticalSpacing(10);
    ui->gridLayoutCheck->setVerticalSpacing(7);
    ui->gridLayoutCheck->setHorizontalSpacing(14);
    auto *headline = new QHBoxLayout;
    auto *logo = new QLabel(dialog);
    logo->setFixedSize(50,50);
    auto *title = new QLabel(QStringLiteral("吉大校园网"), dialog);
    QFont bold = QApplication::font();
    bold.setPointSize(19);
    bold.setWeight(QFont::DemiBold);
    title->setFont(bold);
    auto *state = new QLabel(QStringLiteral("未连接"), dialog);
    state->setObjectName("campusState");
    headline->addWidget(logo);
    headline->addSpacing(6);
    headline->addWidget(title);
    headline->addStretch();
    headline->addWidget(state);
    ui->verticalLayoutOutside->insertLayout(0,headline);
    QIcon icon(QCoreApplication::applicationDirPath() + "/../Resources/Campus.png");
    logo->setPixmap(icon.pixmap(QSize(50,50), dialog->devicePixelRatioF()));
    QApplication::setWindowIcon(icon);
    ui->labelAccount->setText(QStringLiteral("账号"));
    ui->labelPass->setText(QStringLiteral("密码"));
    ui->labelMAC->setText(QStringLiteral("网卡"));
    ui->lineEditAccount->setPlaceholderText(QStringLiteral("吉大邮箱用户名（不含 @ 后缀）"));
    ui->lineEditPass->setFont(QApplication::font());
    ui->lineEditPass->setPlaceholderText(QStringLiteral("校园网密码"));
    ui->lineEditMAC->setPlaceholderText(QStringLiteral("登记的网卡地址"));
    ui->comboBoxMAC->setSizeAdjustPolicy(QComboBox::AdjustToMinimumContentsLengthWithIcon);
    ui->comboBoxMAC->setMinimumContentsLength(19);
    ui->lineEditMAC->setVisible(ui->lineEditMAC->isEnabled());
    QObject::connect(ui->comboBoxMAC, &QComboBox::currentTextChanged, dialog,
                     [ui](const QString &) { ui->lineEditMAC->setVisible(ui->lineEditMAC->isEnabled()); });
    ui->checkBoxRemember->setText(QStringLiteral("存入钥匙串"));
    ui->checkBoxAutoLogin->setText(QStringLiteral("自动登录校园网"));
    ui->checkBoxHideLoginWindow->setText(QStringLiteral("启动时隐藏窗口"));
    ui->checkBoxNotShowWelcome->setText(QStringLiteral("跳过欢迎页"));
    ui->pushButtonLogin->setText(QStringLiteral("连接校园网"));
    ui->pushButtonLogin->setDefault(true);
    ui->pushButtonLogin->setMinimumHeight(37);
    ui->pushButtonLogin->setStyleSheet(
        "QPushButton {background:#1764c1;color:white;border:0;border-radius:9px;font-weight:600;}"
        "QPushButton:hover {background:#1d71d6;}"
        "QPushButton:pressed {background:#114b94;}"
        "QPushButton:disabled {background:#607a99;color:white;}");
    ui->labelIp->clear();
    ui->labelIp->setTextFormat(Qt::PlainText);
    ui->labelIp->setVisible(false);
    dialog->adjustSize();
}
inline void status(QDialog *dialog, const QString &message) {
    if (auto *label = dialog->findChild<QLabel *>("campusState")) label->setText(message);
}
}

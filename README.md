<p align="center">
  <img src="./Campus.png" width="112" height="112" alt="JLU Campus 蓝色校园图标">
</p>

<h1 align="center">JLU Campus</h1>

<p align="center">
  <strong>菜单栏里一键连接，睡醒后自动重连。</strong><br>
  吉林大学非官方 DrCOM 客户端，专为 Apple 芯片 Mac 构建。
</p>

<p align="center">
  <kbd>macOS 12+</kbd> &nbsp; <kbd>Apple Silicon · arm64</kbd> &nbsp; <kbd>v1.2.0 正式版</kbd>
</p>

<p align="center">
  <a href="https://github.com/shawnmark325/JLU-Campus-Mac/releases/download/v1.2.0/JLU-Campus-1.2.0-arm64.dmg"><strong>下载 v1.2.0 · Apple Silicon</strong></a> &nbsp; · &nbsp;
  <a href="#快速开始">快速开始</a> &nbsp; · &nbsp;
  <a href="#常见问题">常见问题</a> &nbsp; · &nbsp;
  <a href="./CHANGELOG.md">更新日志</a>
</p>

<p align="center">
  <a href="./images/v1.2-login.png"><img src="./images/v1.2-login.png" width="322" alt="登录窗口，显示账号、密码、网卡和启动设置"></a>
  &nbsp;
  <a href="./images/v1.2-online.png"><img src="./images/v1.2-online.png" width="303" alt="已连接校园网，已开启保持在线和仅接电源时"></a>
</p>

<p align="center">
  <strong>登录校园网　·　连接成功</strong><br>
  <sub>v1.2.0 测试环境截图 · 使用示例数据，控件外观与 macOS 略有不同。点击图片可放大。</sub>
</p>

---

## 为什么做这个版本

最初的理由很简单，我觉得学校版客户端有点丑。登录窗口每天只看几秒，菜单栏里那个彩色图标却要看一整天。更麻烦的是，午休合上电脑，回来打开 Mac，时常得先重新登录校园网。

于是我在开源客户端的 Mac 分支上，重点改了两件事。

### 让它更像一款 Mac 应用

我重新排了登录窗口，把账号、网卡和常用开关分组，换上以校园建筑和网络信号为元素的蓝色应用图标。菜单栏则只留一枚单色小门廊，随系统背景切换深浅，靠形状区分连接状态。

<p align="center">
  <img src="./images/menu-bar.png" width="297" alt="菜单栏图标的浅色与深色效果，从左到右为已连接、连接中、未连接"><br>
  <sub>从左到右依次为已连接、连接中、未连接</sub>
</p>

平时不占 Dock。点一下门廊就能连接、断开或复制本机 IP，不必反复打开登录窗口。

### 打开电脑，少一次手动登录

睡眠前已经在线，唤醒后应用会先等网络恢复，再检查网卡和 IPv4 网段。与上次匹配时，最多尝试重连三次。**如果是你主动断开的，应用会保持离线。**

如果只想在锁屏下载时保持连接，可以打开「保持在线」。它允许屏幕熄灭，同时阻止 Mac 因闲置而睡眠。合盖或主动睡眠仍可能断网，此时由唤醒重连来恢复会话。

<details>
<summary>查看唤醒后「等待校园网」的界面</summary>

<p align="center">
  <a href="./images/v1.2-waking.png"><img src="./images/v1.2-waking.png" width="332" alt="唤醒后等待校园网恢复，窗口下方显示取消重连按钮"></a><br>
  <sub>测试环境截图 · 等待期间，点「取消重连」即可停止本次尝试。</sub>
</p>

</details>

## 按使用习惯设置

| 日常场景 | 怎么设置 |
| --- | --- |
| 登录 Mac 后就想上网 | 打开「登录 Mac 时启动」和「自动登录校园网」，并将密码存入钥匙串。两项自动化可以分开使用。 |
| 午休后打开电脑 | 「唤醒自动重连」默认开启。睡前已连接时，应用会在原网卡和网段上尝试恢复，最多三次。 |
| 锁屏后还要继续下载 | 打开「保持在线」，阻止 Mac 因闲置而睡眠。用电池时想省电，可勾选「仅接电源时」。 |

## 快速开始

1. 在 [Releases](https://github.com/shawnmark325/JLU-Campus-Mac/releases) 的 **Assets** 中下载以 `arm64.dmg` 结尾的安装包。当前版本仅支持 Apple 芯片 Mac，无需 Rosetta。
2. 退出其他 DrCOM 客户端，打开磁盘映像，将 **JLU Campus** 拖到「应用程序」，再从那里启动。
3. 连上校园网络，选择登记的网卡，输入账号和密码，点 **连接校园网**。初次使用或从旧版升级后，请先手动成功连接一次。
4. 此后点击菜单栏图标即可管理连接。要重新显示 Dock 图标，在 **启动与显示** 中取消勾选「仅在菜单栏运行」。

> [!NOTE]
> v1.2.0 使用本地临时签名，未经 Apple 公证，macOS 可能提示无法验证开发者。请先核对来源和版本页的 SHA-256。本版本已由维护者完成 Mac 真机测试。

## 常见问题

<details>
<summary><strong>打开了自启动，为什么没有自动联网？</strong></summary>

「登录 Mac 时启动」只负责打开应用。还需勾选「自动登录校园网」和「存入钥匙串」。macOS 13 起可在应用里申请注册登录项。若系统要求批准或注册失败，请在系统的「登录项」中检查或手动添加。

应用启动时会等待约一分钟，检查网卡和 IPv4 网段是否与上次连接成功时一致。如果换了宿舍、网卡或网络，请在确认网络可信后手动连接。网段匹配本身无法验证网络身份。

</details>

<details>
<summary><strong>锁屏、合盖和睡眠有什么区别？</strong></summary>

「保持在线」默认关闭。开启后，连接期间仍允许锁屏和熄屏，但会阻止因闲置而进入系统睡眠。合盖、主动睡眠或网络变化仍可能导致断线。手动断开连接后，唤醒时不会主动重连。

</details>

<details>
<summary><strong>账号和密码保存在哪里？</strong></summary>

勾选「存入钥匙串」后，密码保存在本机 macOS 钥匙串中。升级后系统可能再次请求授权。本地偏好设置可能包含账号、网卡地址和上次连接的网段。分享截图前，请遮挡账号、IP 和 MAC 地址。

当前版本支持最长 36 个 ASCII 字符的账号和 16 个 ASCII 字符的密码。

</details>

## 项目来源与开源致谢

JLU Campus 从 [jsy061030 的 macOS 分支](https://github.com/jsy061030/drcom-jlu-qt-macOS/tree/4ccf68ef514cb3ada798134228e65863269840b9)（`4ccf68e`）继续开发。感谢 **jsy061030** 的 macOS 适配，感谢 [code4lala/drcom-jlu-qt](https://github.com/code4lala/drcom-jlu-qt) 的作者和贡献者提供 Qt 客户端基础。

上游注明登录部分采用了 [mchome/dogcom](https://github.com/mchome/dogcom) 的 JLU 实现。也感谢 [drcoms](https://github.com/drcoms/jlu-drcom-client) 的协议资料、[Itay Grudev](https://github.com/itay-grudev/SingleApplication) 的单实例组件和 [lyj3516](https://github.com/lyj3516) 的上游图标。

本分支主要改进菜单栏交互、钥匙串存储、登录项管理、睡眠恢复与 Apple 芯片打包。项目由社区独立维护，与吉林大学及网络服务商无隶属关系。

## 构建与许可

[Mac 构建指南](./BUILD-MAC.txt) · [打包脚本](./package-mac.sh) · [第三方声明](./NOTICE.md) · [Qt 组件许可](./docs/Qt-notices.txt) · [上游 README](./docs/UPSTREAM-README.md)

上游 [LICENSE](./LICENSE) 为 GPLv3，原 README 标注 AGPLv3，dogcom 当前采用 [AGPLv3](./AGPL-3.txt)。本仓库保留原始声明，相关代码的许可范围仍待确认。再次分发前，请核对所用版本及 Qt 等依赖的授权条件。

---

<p align="center">感谢吉林大学公共卫生学院，给了我这段值得珍藏的求学时光。</p>

<h2 align="center">致我亲爱的文哥和小闹钟</h2>

<p align="center">
  有时候觉得，缘分是一件很奇妙的事情。
</p>

<p align="center">
  我比你们早来这世上好些年。<br>
  我们在不同的年份出发，走过各自的人生，<br>
  却偏偏在长春相遇，在吉大相识，<br>
  又恰好有幸，陪彼此走过这样一段温柔的时光。
</p>

<p align="center">
  <strong>谢谢你们一直把我当作同龄人。</strong><br>
  和你们在一起，我常常忘了我们之间还隔着一些年岁。<br>
  原来，笑到一块儿去的人，连时间也分不出谁先谁后。
</p>

<p align="center">
  谢谢你们陪我早起，等这座城市慢慢苏醒，<br>
  陪我在健身房里挥汗如雨，在人间烟火里共享三餐（其实最多两餐哈哈哈，早餐文哥起不来...不过我也不吃）<br>
  陪我把一首歌唱成三个人的故事，<br>
  把一杯酒喝成往后许多年都值得回味的月光。<br>
  还有那些明明说好了「最后一局」，<br>
  却谁也不肯放下手柄的夜晚。<br>
  以及，你扶着我，我扶着你的时刻。
</p>

<p align="center">
  我尤其想感谢你们，温柔地守护过那个并不总是快乐的我。
</p>

<p align="center">
  有时候，我把难过说得很轻，你们却听得很清楚。<br>
  于是想尽办法逗我开心，陪我胡闹，陪我大笑。<br>
  常常是心里的雨还没来得及停，<br>
  嘴角却已经先有了晴天。
</p>

<p align="center">
  谢谢你们在我偶尔怀疑自己的时候，依然毫无保留地相信我。<br>
  谢谢你们无条件的支持与信任，<br>
  谢谢你们，在我内心深处，为我留了一盏始终亮着的灯。<br>
  也谢谢你 递给我的纸，不管它拭去的是什么。
</p>

<p align="center">
  <strong>于我而言，遇见你们，是求学岁月里最温柔的意外，<br>
  也是命运赠予我的、无比珍贵的浪漫。</strong>
</p>

<p align="center">·　·　·</p>

<p align="center">
  说来有趣，你们两个都不用这个客户端。<br>
  所以我也不知道，这些藏在也许是屎山代码间的文字，<br>
  究竟会在哪一天，被你们偶然发现。
</p>

<p align="center">
  也许是明天，也许是很多年以后。<br>
  如果有一天，你们恰好读到这里，<br>
  就把它当作我偷偷准备的一份惊喜吧。<br>
  一封没有约定投递日期的信，一份藏在互联网角落里的惦念。
</p>

<p align="center">
  如果始终没有看到，也没有关系。<br>
  <strong>文字或许会留在这里，但祝福比文字更认得路。</strong>
</p>

<p align="center">
  愿你们前程似锦，都能在喜欢的城市，找到各自心仪的工作。<br>
  愿那些认真备考（往后加油）的时刻、用心准备的面试，<br>
  最后都等来一句让你们忍不住笑出声的「恭喜」。
</p>

<p align="center">
  愿你们的智慧有人欣赏，付出的心血有回报，<br>
  身边有合拍的同事，手里有值得投入的事。<br>
  愿你们既有挑选远方的底气，也有过好寻常日子的闲心。<br>
  下了班，仍有力气去健身，有兴致去唱歌，<br>
  还有朋友等着和你们一起，慢慢吃顿晚饭。<br>
  愿你们，健康。健康就好。
</p>

<p align="center">
  至于很多年以后，你们还记不记得我，其实一点也不重要。<br>
  <strong>我更盼着，有一天你们走在下班回家的路上，<br>
  晚风吹过来，忽然觉得，眼下的生活，正是当年在吉大时憧憬的模样。</strong>
</p>

<p align="center">
  到那时，无论我身在何界，离你们有多远，<br>
  今天写在这里的祝福，就算是送到了。
</p>

<p align="center">·　·　·</p>

<p align="center">
  总有一天，我会最后一次连上吉大的校园网，<br>
  也终将忘记那串曾经熟悉的密码。<br>
  所以，我想把你们的名字，留在这几行代码之间。
</p>

<p align="center">
  <em>愿很多年后，当我若有机会再次打开这个小小的项目，<br>
  长春的雪依旧在下，桌上的饭菜还热着，<br>
  酒杯里盛着月光，音响里放着我们曾经唱过的歌。</em>
</p>

<p align="center">
  <em>我相信我会看见你们坐在身旁，笑着递给我一只手柄。</em>
</p>

<h3 align="center">「再来一局？」</h3>

<p align="center">
  <em>我相信我会听见你对着我说</em>
</p>

<h3 align="center"><em>“第一，你菜；第二，我强；第三，我非常之强。”</h3>

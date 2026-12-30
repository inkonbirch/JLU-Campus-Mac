<p align="center">
  <img src="./Campus.png" width="104" alt="JLU Campus 蓝色校园图标">
</p>

<h1 align="center">JLU Campus</h1>

<p align="center">
  <strong>在菜单栏连上吉大校园网，合上电脑再打开，自动接着用。</strong><br>
  为 Apple 芯片 Mac 开发的非官方 DrCOM 客户端。
</p>

<p align="center">
  <kbd>v2.0.0</kbd>　<kbd>macOS 13+</kbd>　<kbd>Apple Silicon</kbd>　<kbd>SwiftUI</kbd>
</p>

<p align="center">
  <a href="https://github.com/shawnmark325/JLU-Campus-Mac/releases/download/v2.0.0/JLU-Campus-2.0.0-arm64.dmg"><strong>下载 Mac 安装包 · 3.7 MB</strong></a>　·　<a href="#快速开始">快速开始</a>　·　<a href="./CHANGELOG.md">更新日志</a>　·　<a href="./Native/README.md">构建指南</a>
</p>

<p align="center">
  <a href="./images/v2-panels.jpg"><img src="./images/v2-panels.jpg" width="960" alt="从左至右为登录面板、在线状态与偏好设置。蓝绿色状态卡片上绘有吉林大学鼎新图书馆。"></a><br>
  <sub>登录　·　已连接　·　偏好设置<br>v2.0.0 界面演示截图，使用示例数据。实际字体和控件随 macOS 版本略有不同。</sub>
</p>

## 一次改版，从每天都要点的那个图标开始

最初的理由很简单，我觉得学校版客户端有点丑。登录窗口每天只看几秒，菜单栏里那个彩色图标却要看一整天。更麻烦的是，午休合上电脑，回来打开 Mac，时常得先重新登录校园网。

到了 2.0，我用 SwiftUI 和 AppKit 重写了界面。点开菜单栏的小门廊，登录、看在线时长、复制 IP 和断开连接都在同一处。状态卡片上画的是吉大的鼎新图书馆。菜单栏图标也保留了第一版屋顶上的小圆点，深浅色背景下都能看清。

<p align="center">
  <img src="./images/menu-bar.png" width="248" alt="浅色与深色菜单栏上的三种状态，屋顶中央有镂空圆点"><br>
  <sub>已连接　·　连接中　·　未连接</sub>
</p>

新版沿用了原有的 C++ 认证核心，去掉了 Qt 运行库。安装包从 1.2 版的约 16 MB 缩小到约 3.7 MB，无需 Rosetta。

## 快速开始

1. 退出旧版和其他校园网认证客户端。打开 [v2.0.0 安装包](https://github.com/shawnmark325/JLU-Campus-Mac/releases/tag/v2.0.0)，将 **JLU Campus 2** 拖入「应用程序」并从那里打开。
2. 接入校园网，按系统提示允许访问本地网络。点菜单栏的门廊，输入吉大邮箱用户名（不含 @ 及后缀）和密码，点「连接校园网」。
3. 默认自动识别网卡。如需核对地址，在未连接时点「网卡」。新用户可点「首次使用帮助」，查看开户、变更 MAC 和报修入口。

**从 1.2 升级**　新版使用独立的设置和钥匙串条目，首次需要重新登录。建议先关闭旧版的登录自启。仍在使用 macOS 12 的 Apple 芯片用户可以下载 [v1.2.0](https://github.com/shawnmark325/JLU-Campus-Mac/releases/tag/v1.2.0)。

**安装提示**　应用使用本地临时签名，未经 Apple 公证。macOS 可能提示无法验证开发者，请先核对下载来源和 [发布页中的 SHA-256](https://github.com/shawnmark325/JLU-Campus-Mac/releases/tag/v2.0.0)。

## 按使用习惯设置

| 想做什么 | 在哪里设置 |
| --- | --- |
| 合盖后再打开，恢复之前的连接 | 「偏好设置 → 唤醒后自动重连」默认开启。仅恢复睡前在线的会话，网卡与 IPv4 网段匹配后最多尝试三次。主动断开后不会自动重连。 |
| 锁屏后继续联网 | 打开「保持在线」可阻止空闲睡眠。默认仅接通电源时生效，合盖和手动睡眠仍可能断网。 |
| 登录 Mac 后自动联网 | 勾选「记住密码」和「启动时自动连接」，手动成功登录一次，再开启「登录 Mac 时启动」。 |
| 让它安静地待在菜单栏 | 开启「只在菜单栏显示」和「启动时不展开面板」。点齿轮，再点左下角的「关于」可查看版本。 |

## 常见问题

<details>
<summary>换了电脑或 USB 网卡，为什么有线网络连不上？</summary>

有线网络需要核对学校登记的网卡地址和分配的 IP 参数。客户端可以读取、复制或选择本机网卡地址，无法替你更改学校的绑定记录。请前往[校园网自助服务平台](https://ip.jlu.edu.cn/pay/)核对，或参考[校方说明](https://nic.jlu.edu.cn/info/1018/1785.htm)。

</details>

<details>
<summary>唤醒后一直显示「等待网络」怎么办？</summary>

先确认已连回原来的校园网。应用会等待约两分钟，网卡或网段发生变化时，请确认网络可信后手动连接。网段一致不能证明网络身份，建议只在可信环境开启自动连接。

</details>

<details>
<summary>账号和密码保存在哪里？</summary>

只有勾选「记住密码」并成功手动登录后，应用才会将凭据保存到这台 Mac 的钥匙串。手动指定的网卡地址和上次连接的网段会保存在本地偏好设置中。分享截图前请遮挡账号、IP 和 MAC 地址。

</details>

## 项目来源与开源致谢

JLU Campus 从 [jsy061030 的 macOS 分支](https://github.com/jsy061030/drcom-jlu-qt-macOS/tree/4ccf68ef514cb3ada798134228e65863269840b9)（`4ccf68e`）继续开发。感谢 **jsy061030** 的 macOS 适配，感谢 [code4lala/drcom-jlu-qt](https://github.com/code4lala/drcom-jlu-qt) 的作者和贡献者提供 Qt 客户端基础。

上游注明登录部分采用了 [mchome/dogcom](https://github.com/mchome/dogcom) 的 JLU 实现。也感谢 [drcoms](https://github.com/drcoms/jlu-drcom-client) 的协议资料、[Itay Grudev](https://github.com/itay-grudev/SingleApplication) 的单实例组件和 [lyj3516](https://github.com/lyj3516) 的上游图标。

本分支主要改进菜单栏交互、钥匙串存储、登录项管理、睡眠恢复与 Apple 芯片打包。项目由社区独立维护，与吉林大学及网络服务商无隶属关系。

## 构建与许可

2.0 的界面和构建脚本位于 [Native](./Native)。在安装了 Xcode 命令行工具的 Mac 上运行 `bash Native/test.sh` 和 `bash Native/build.sh`。安装包内也附有对应的 `Contents/Resources/Source.zip`。

[Swift 版构建与来源](./Native/README.md) · [上游声明](./NOTICE.md) · [LICENSE](./LICENSE) · [AGPL-3.txt](./AGPL-3.txt) · [旧版 Qt 构建说明](./BUILD-MAC.txt)

保留原项目的许可与作者声明。上游仓库附有 GPLv3 正文，原 README 标注 AGPLv3，具体适用范围请核对相应历史版本。Qt 依赖说明仅适用于旧版。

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

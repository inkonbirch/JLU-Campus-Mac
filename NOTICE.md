# 来源、许可与第三方声明

JLU Campus 1.2.0 · 非官方社区版 · 修改日期 2026-12-30

- 直接基础为 [jsy061030/drcom-jlu-qt-macOS](https://github.com/jsy061030/drcom-jlu-qt-macOS/tree/4ccf68ef514cb3ada798134228e65863269840b9)，提交 4ccf68ef514cb3ada798134228e65863269840b9。运行库来自其 [manual-2026.05.24-182135](https://github.com/jsy061030/drcom-jlu-qt-macOS/releases/tag/manual-2026.05.24-182135) 的 Mac 发布包。
- 原 Qt 客户端由 [code4lala/drcom-jlu-qt](https://github.com/code4lala/drcom-jlu-qt) 及贡献者开发。原项目与 Mac 分支均随附 GPLv3 正文。Mac 分支 README 的许可标题为 AGPLv3。上游说明登录部分复制自 [mchome/dogcom](https://github.com/mchome/dogcom) 的 JLU 实现。其当前 AGPLv3 正文另附于 AGPL-3.txt，具体采用的历史版本与范围尚待确认。保留 LICENSE 原件。本说明不改变任何上游授权。
- 感谢 [drcoms/jlu-drcom-client](https://github.com/drcoms/jlu-drcom-client/blob/master/jlu-drcom-java/jlu-drcom-protocol.md) 的协议资料，以及 [lyj3516](https://github.com/lyj3516) 的上游图标。历史图标在 images 中保留，本版使用独立的应用图标与菜单栏模板。
- [SingleApplication](https://github.com/itay-grudev/SingleApplication) © Itay Grudev 2015–2018（详见各文件），MIT。许可原文见 singleinstance/LICENSE。感谢 Alexander Peslyak 与 Steve Reid，相关声明见 encrypt 下各源文件。
- Qt 6.5.3 © The Qt Company Ltd. 及贡献者。动态链接 Qt Core、Gui、Widgets、Network 及配套运行库和插件，含 DBus 与 SVG。随包保留 LGPL-3.txt 与 GPLv3 原文。Qt 只保留 arm64 架构并重新临时签名。可替换兼容的动态库后自行重新签名。本版本对应的 Qt 源码和组件声明见下文。
- 版本号仅代表本分支。使用者需遵守校园网规定。学校和上游作者未对修改版提供官方认证或支持。

应用内许可文本在 Contents/Resources，完整项目及原始声明在该目录的 Source.zip 内。

## v1.2.0 对应源码

- 应用源码可从 [v1.2.0 标签](https://github.com/shawnmark325/JLU-Campus-Mac/tree/v1.2.0) 获取。安装包内的 `Contents/Resources/Source.zip` 保留了编译时的原始快照，发布前更新了仓库文档及图示，未改动程序。安装包内的测试状态说明为构建时记录，之后维护者已完成 Mac 真机测试。
- 查看 [构建说明](./BUILD-MAC.txt)、[打包脚本](./package-mac.sh) 和 [Qt 第三方组件声明](./docs/Qt-notices.txt)。Qt 动态库可由用户替换为兼容版本，并在本地重新签名。保留为修改和调试这些库所需的权利。
- 可从 Qt 官方归档免费下载下列对应源码。两个压缩包均按官方 SHA-256 校验。Qt 运行库使用上游随包部署的 Apple 芯片架构，未改动 Qt 源码。

| Qt 6.5.3 源码 | SHA-256 |
| --- | --- |
| [Qt Base](https://download.qt.io/archive/qt/6.5/6.5.3/submodules/qtbase-everywhere-src-6.5.3.tar.xz) | `df2f4a230be4ea04f9798f2c19ab1413a3b8ec6a80bef359f50284235307b546` |
| [Qt SVG](https://download.qt.io/archive/qt/6.5/6.5.3/submodules/qtsvg-everywhere-src-6.5.3.tar.xz) | `fc41c47b69ca1f80473cd4b11996394155781105345392961d064d04f95d5bef` |

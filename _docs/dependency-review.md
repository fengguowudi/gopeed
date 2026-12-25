# 依赖审查 · v2.0.2

2026-12-25 UTC，基线 v2.0.1，目标 Windows、Linux、macOS。以仓库的 go.mod、pubspec.lock 和各端的插件注册清单为准。版本落后、长期没有新版本、官方明确停维、已撤回是不同信号。未将下载次数或提交频率等同于可靠性。

## 处理结果

- **Go**：基线 37 个直接模块逐条列在下表；11 个直接模块版本发生变化（含依赖解析联动）。两个改为间接，现有 35 个直接模块。最终模块图 404 项（不含主模块），撤回版本和查询错误均为 0。解析候选时发现 LZ4 v4.1.27 因部分读取后可能丢失数据被撤回，未采纳，锁定 v4.2.0。见 [LZ4 维护者说明](https://github.com/pierrec/lz4/pull/251)。
- **Flutter**：219 个锁定包，含 204 个 pub.dev 包、10 个 Git 子包和 5 个 SDK 包。44 个应用依赖、7 个开发依赖及另 6 个 override 子包。只提升原约束允许的 10 个直接包，升级后仍有 9 个需调整约束组合；未强制整体跨主版本。
- **仍需迁移**：逐项查 pub.dev 元数据后有 5 个已停维的传递包，均为托盘或显示器旧后端。未用不兼容的新二进制替换，也未把它们记为已解决。Go 模块图中另有 10 个标记废弃的传递模块，见下文。
- 本次是依赖选择与兼容性核对，不等于对每个第三方库实现的审计。主线 Flutter 3.41.6 / Dart 3.11.4，Go 1.27.4；Windows ARM64 沿用工作流独立工具链。移动端仅核对依赖与配置，不构建、不发布。

## Go 直接模块

版本时间来自 Go 模块服务；仓库活动取 GitHub 项目的 pushed_at（可能来自其他分支），非 GitHub 模块不猜测。候选指当前模块路径下 go list 给出的更新，不跨主模块。破折号代表未报告更新或无对应 GitHub 日期。版本为本次前后对照。

| 模块 | 版本 | 版本日期 | 仓库活动 | 仍有候选 | 取舍 |
|---|---|---|---|---|---|
| `codeberg.org/gruf/go-ffmpreg` | v0.6.23-0.20260827095416-df1836cb5be0 | 2026-08-27 | — | — | 媒体运行时；升级需验证 WASM 合并与取消。 |
| `github.com/GopeedLab/webview_go` | v0.0.0-20261206135242-1426ed21a877 | 2026-12-06 | 2026-12-06 | — | 项目原生 WebView 桥接，保留定制接口。 |
| `github.com/Microsoft/go-winio` | v0.6.2 → v0.6.4 | 2026-10-13 | 2026-12-20 | — | 补丁更新；Windows 本地通信。 |
| `github.com/RoaringBitmap/roaring/v2` | v2.16.0 | 2026-03-19 | 2026-12-25 | v2.36.0 | BT 分片位图；不跨多个小版本改内存布局及序列化。 |
| `github.com/anacrolix/generics` | v0.3.0 | 2026-11-29 | 2026-11-30 | — | BT 泛型工具，随 torrent 维护。 |
| `github.com/anacrolix/torrent` | v1.66.2 | 2026-12-16 | 2026-12-20 | — | BT 引擎；改用其 Windows 经典文件 I/O，保持元数据与恢复格式。 |
| `github.com/andybalholm/brotli` | v1.2.0 → v1.2.2 | 2026-04-11 | 2026-12-12 | v1.3.0 | 随归档栈更新；复核 HTTP 内容解码。 |
| `github.com/armon/go-socks5` | v0.0.0-20160902184237-e75332964ef5 | 2016-09-02 | 2024-06-14 | — | 长期低频维护。用于代理服务和测试，x/net/proxy 仅客户端，不可直接替换；另测 FTP 与代理兼容后迁移。 |
| `github.com/bodgit/sevenzip` | v1.6.1 → v1.6.5 | 2026-07-10 | 2026-12-25 | — | 归档读取补丁；另排除关联 LZ4 撤回版。 |
| `github.com/dop251/goja` | v0.0.0-20260106131823-651366fbe6e3 | 2026-01-06 | 2026-12-24 | v0.0.0-20261224144934-61795315d335 | 扩展脚本引擎；仅有提交版更新，需与 Node 兼容层和扩展事件一起验证。 |
| `github.com/dop251/goja_nodejs` | v0.0.0-20240728170619-29b559befffc | 2024-07-28 | 2026-12-04 | v0.0.0-20261204204235-85041cb04762 | 扩展运行时兼容层，与 goja 联动，不单追提交。 |
| `github.com/fclairamb/ftpserverlib` | v0.31.0 | 2026-05-16 | 2026-12-24 | v0.35.1 | FTP 测试服务器；不进入本次 Windows 三个构建入口。 |
| `github.com/go-git/go-git/v5` | v5.19.2 → v5.19.5 | 2026-12-16 | 2026-12-20 | — | 补丁更新；验证扩展安装与镜像更新。 |
| `github.com/google/jsonschema-go` | v0.4.3 → v0.4.4 | 2026-12-08 | 2026-12-23 | — | 补丁更新；接口模型与序列化。 |
| `github.com/gorilla/handlers` | v1.5.1 → v1.5.2 | 2023-10-18 | 2024-02-20 | — | 升级到可用补丁；中间件替换需单独验证 CORS 行为。 |
| `github.com/gorilla/mux` | v1.8.0 → v1.8.1 | 2023-10-18 | 2024-08-15 | — | 升级到可用补丁；迁移到 ServeMux 前需验证路由及变量提取。 |
| `github.com/imroc/req/v3` | v3.58.0 | 2026-06-29 | 2026-09-11 | v3.61.0 | HTTP 传输依赖代理、重定向、连接池兼容，保持现有基线。 |
| `github.com/jlaffaye/ftp` | v0.2.4 | 2026-08-22 | 2026-12-22 | — | FTP 客户端，当前模块路径无可选升级。 |
| `github.com/klauspost/compress` | v1.18.2 → v1.19.0 | 2026-06-30 | 2026-12-23 | v1.21.0 | 随归档栈提升；复核解压行为，不单追最新。 |
| `github.com/matoous/go-nanoid/v2` | v2.0.0 | 2020-11-19 | 2025-12-03 | v2.1.0 | ID 格式用于任务和分组，不因版本年龄更改。 |
| `github.com/mattn/go-ieproxy` | v0.0.12 | 2024-05-22 | 2024-05-22 | — | 系统代理探测，环境变量代理不能覆盖同等功能。 |
| `github.com/mholt/archives` | v0.1.5 | 2025-10-09 | 2026-08-05 | — | 归档抽象，保留格式识别和流式提取逻辑。 |
| `github.com/modelcontextprotocol/go-sdk` | v1.7.0 | 2026-07-27 | 2026-12-22 | v1.9.1 | MCP 协议和工具定义升级需独立的客户端兼容验证。 |
| `github.com/monkeyWie/goed2k` | v0.0.0-20260317100435-7a7575cf2447 | 2026-03-17 | 2026-06-02 | v0.0.0-20260602122456-f2a71d599dee | ED2K 定制实现，缺少独立可复现的传输对照，不切换提交。 |
| `github.com/pkg/browser` | v0.0.0-20240102092130-5ac0b6a4141c | 2024-01-02 | 2024-01-02 | — | 打开系统链接和更新后重启，保留跨平台实现。 |
| `github.com/pkg/errors` | v0.9.1 | 2020-01-14 | 2026-03-27 | — | 转间接；应用使用标准库错误链及调试栈，BT 和日志等仍引用。 |
| `github.com/rs/dnscache` | v0.0.0-20230804202142-fc85eb664529 | 2023-08-04 | 2023-08-04 | — | 低频更新；标准 Resolver 不等价于具备生命周期的缓存。 |
| `github.com/rs/zerolog` | v1.31.0 | 2023-09-25 | 2026-12-14 | v1.35.1 | 日志事件和错误栈需兼容，不切换日志框架。 |
| `github.com/spf13/afero` | v1.15.0 | 2025-09-08 | 2026-12-25 | v1.16.1 | 文件系统抽象，保留现有后端与测试适配。 |
| `github.com/tetratelabs/wazero` | v1.12.0 | 2026-05-28 | 2026-12-07 | — | WASM 执行器，随媒体运行时维护，不改 ABI。 |
| `github.com/xiaoqidun/setft` | v0.0.0-20220310121541-be86327699ad | 2022-03-10 | 2026-01-07 | v0.0.0-20260107025329-a2375ceaf613 | 保留时间戳实现；更新需核对三端时间精度和文件属性。 |
| `go.etcd.io/bbolt` | v1.4.3 | 2025-08-19 | — | v1.5.1 | 现有任务库；不在维护版改变数据库引擎和恢复路径。 |
| `golang.org/x/exp` | v0.0.0-20260410095643-746e56fc9e2f | 2026-04-10 | — | v0.0.0-20261221221335-b60be12c2001 | 转间接；BT 泛型等上层包仍需要。 |
| `golang.org/x/net` | v0.60.0 → v0.64.0 | 2026-12-08 | — | v0.65.0 | 随模块解析提升，复核 HTTP 和代理。 |
| `golang.org/x/sys` | v0.48.0 → v0.50.0 | 2026-11-06 | — | v0.51.0 | 随模块解析提升，覆盖原生接口与构建。 |
| `golang.org/x/text` | v0.42.0 → v0.44.0 | 2026-11-09 | — | v0.45.0 | 随模块解析提升，不另切换字符编码栈。 |
| `golang.org/x/time` | v0.15.0 | 2026-02-11 | — | v0.16.0 | 计时与速率工具，保持共享重试语义。 |

### 间接引用

- 应用不再直接导入 github.com/pkg/errors，错误用标准库包装，REST 的 panic 日志保留堆栈。zerolog 和 BT 依赖链仍会引入该包。golang.org/x/exp 仍由 anacrolix/generics 使用。未从模块图强删这两项。
- 下列废弃模块由上层依赖带入。Windows amd64 的桌面引擎、host、updater 用 nosqlite 标签执行 go list -deps 的集合中未见这些模块。不能由此推断其他平台或构建标签也不使用。按父依赖升级，不使用 replace 篡改模块路径。

  - `github.com/GoogleCloudPlatform/opentelemetry-operations-go/detectors/gcp` v1.30.0
  - `github.com/GoogleCloudPlatform/opentelemetry-operations-go/exporter/metric` v0.53.0
  - `github.com/charmbracelet/bubbles` v1.0.0
  - `github.com/charmbracelet/bubbletea` v1.3.10
  - `github.com/charmbracelet/lipgloss` v1.1.0
  - `github.com/golang/protobuf` v1.5.4
  - `go.opentelemetry.io/contrib/processors/baggage/baggagetrace` v0.1.0
  - `go.opentelemetry.io/contrib/propagators/ot` v1.38.0
  - `go.opentelemetry.io/otel/exporters/otlp/internal/retry` v1.11.1
  - `go.opentelemetry.io/otel/exporters/otlp/otlpmetric` v0.33.0

## Flutter 直接依赖

版本列以锁文件为准。正式版及发布日期来自 pub.dev；Git 固定提交与同名正式版不一定等价。SDK 包没有独立版本。

| 包 | 用途 | 版本 | pub.dev 最新 / 日期 | 处理依据 |
|---|---|---|---|---|
| `android_id` | 应用 | 0.5.2+1 | 1.0.0 / 2026-11-16 | 移动端标识接口，1.x 是跨主版本迁移。 |
| `app_links` | 应用 | 6.4.1 | 7.2.2 / 2026-10-06 | 可解 7.0.0；需对照深链、冷启动及平台接口后迁移。 |
| `app_links_platform_interface` | 开发 | 2.0.2 | 2.0.4 / 2026-07-09 | 与深链实现及测试替身同升，避免接口错配。 |
| `build_runner` | 开发 | 2.15.1 | 2.17.2 / 2026-12-16 | 与生成器及 analyzer 版本联动，不单升。 |
| `crypto` | 应用 | 3.0.7 → 3.0.8 | 3.0.8 / 2026-10-26 | 补丁升级，保留客户端安装前完整性校验。 |
| `cupertino_icons` | 应用 | 1.0.9 | 2.0.0 / 2026-09-29 | 图标资源，2.x 需重新对照字形。 |
| `dart_ipc` | 应用 | 2.0.2 | 2.0.2 / 2026-09-06 | 桌面进程通信；保留 2.x，旧版句柄报告见 #1598。 |
| `desktop_drop` | 应用 | 0.4.4 | 0.9.2 / 2026-10-20 | 可解 0.8.0，先验证多文件拖放和 URI 处理。 |
| `desktop_multi_window` | 应用 | 0.3.0 → 0.3.1 | 0.3.1 / 2026-08-26 | 补丁新增 macOS SPM 支持；未切换 CocoaPods。 |
| `device_info_plus` | 应用 | 13.2.0 → 13.3.0 | 13.3.0 / 2026-10-01 | 同主版本升级，复核平台信息读取。 |
| `dio` | 应用 | 5.11.0 → 5.11.1 | 5.11.1 / 2026-09-04 | HTTP 客户端补丁，运行更新来源和下载测试。 |
| `external_path` | 应用 | 2.2.0 | 3.1.0 / 2026-11-24 | 移动存储路径，3.x 需重测各版本权限。 |
| `ffi` | 应用 | 2.2.0 | 2.2.0 / 2026-02-11 | 原生绑定，与当前 Go 动态库接口配套。 |
| `ffigen` | 开发 | 21.0.0 | 23.0.0 / 2026-10-06 | 跨主版本影响 C 绑定生成；不改既有 ABI。 |
| `file_picker` | 应用 | 12.2.0 | 13.6.3 / 2026-12-13 | 固定版本；13.x 需一起检查 Linux 对话框、移动权限与 Darwin 插件。 |
| `flutter` | 应用 | SDK | — | 固定构建工具链，见下文。 |
| `flutter_foreground_task` | 应用 | 8.17.0 | 11.0.3 / 2026-09-07 | 可解 10.0.0；仅移动前台服务，需实机验证系统生命周期。 |
| `flutter_inappwebview` | 应用 / Git | 6.1.5 | 6.1.5 / 2024-10-08 | 保留多平台补丁组，不能仅凭同版本号移除覆盖。 |
| `flutter_launcher_icons` | 开发 | 0.14.4 | 0.14.4 / 2025-06-10 | 开发期资产生成，暂无同路径更新。 |
| `flutter_lints` | 开发 | 6.0.0 | 6.0.0 / 2025-05-27 | 遵循当前分析基线。 |
| `flutter_local_notifications` | 应用 / Git | 22.2.0 | 23.2.0 / 2026-12-15 | 保留 Windows 服务不可用时的防崩溃补丁。 |
| `flutter_localizations` | 应用 | SDK | — | 随 Flutter SDK。 |
| `flutter_markdown_plus` | 应用 | 1.0.12 → 1.1.0 | 1.1.0 / 2026-12-10 | 同约束更新；复核发行说明渲染。 |
| `flutter_riverpod` | 应用 | 3.3.2 | 3.5.0 / 2026-11-06 | 状态管理与生成器联动，保留框架基线。 |
| `flutter_svg` | 应用 | 2.3.4 | 2.6.0 / 2026-12-11 | 保留当前可解渲染版本，避免改变图标输出。 |
| `flutter_test` | 开发 | SDK | — | 随 SDK；含桌面和移动布局用例。 |
| `go_router` | 应用 | 16.3.0 | 18.2.1 / 2026-12-14 | 可解 17.5.0；需验证深链、返回栈和子窗口导航。 |
| `google_fonts` | 应用 | 6.3.3 | 9.0.0 / 2026-09-28 | 可解 8.2.1；跨主版本，需比较本地字形与回退。 |
| `install_plugin` | 应用 / Git | 2.1.0 | 2.1.0 / 2023-07-11 | 移动安装入口，不进入桌面原生注册。 |
| `json_annotation` | 应用 | 4.12.0 | 4.12.0 / 2026-05-15 | 和 json_serializable 成组管理。 |
| `json_serializable` | 开发 | 6.14.1 | 6.15.2 / 2026-10-20 | 生成期依赖，与 analyzer、注解包成组更新。 |
| `launch_at_startup` | 应用 / Git | 0.6.0 | 0.6.0 / 2026-12-04 | 保留注册表兼容补丁；修复带空格 Windows 路径的引用。 |
| `logger` | 应用 | 2.8.0 | 2.8.0 / 2026-09-05 | 沿用上一版迁移后的 2.x。 |
| `open_filex` | 应用 | 4.7.0 | 5.0.0 / 2026-10-15 | 5.x 需核对跨端文件启动与错误映射；定位目录使用独立逻辑。 |
| `package_info_plus` | 应用 | 10.2.1 → 10.2.2 | 10.2.2 / 2026-10-01 | 补丁更新；复核版本与更新通道。 |
| `path` | 应用 | 1.9.1 | 1.9.1 / 2024-10-17 | 纯 Dart 路径语义；无同路径更新。 |
| `path_provider` | 应用 | 2.1.6 | 2.1.7 / 2026-12-17 | 目录服务与平台子包联动；不改变数据落点。 |
| `permission_handler` | 应用 | 11.4.0 | 13.1.1 / 2026-12-07 | 可解 13.0.2；保留现有系统权限语义及正式 Windows 子包。 |
| `pub_semver` | 应用 | 2.2.0 → 2.2.1 | 2.2.1 / 2026-08-28 | 补丁更新，复核稳定版筛选和版本比较。 |
| `screen_retriever` | 应用 | 0.2.2 | 0.4.2 / 2026-12-01 | 旧平台实现已停维；新后端须与窗口工具链联合迁移。 |
| `shadcn_flutter` | 应用 | 0.0.53 | 0.0.55 / 2026-10-01 | 固定设计系统，0.x 更新需对照多尺寸及主题。 |
| `share_handler` | 应用 | 0.0.25 | 0.0.25 / 2025-07-29 | 移动分享入口，保留平台注册。 |
| `share_plus` | 应用 | 13.3.0 → 13.3.1 | 13.3.1 / 2026-10-01 | 补丁更新，保留原分享调用。 |
| `tray_manager` | 应用 | 0.5.3 | 0.9.2 / 2026-12-01 | 菜单子包已停维；需验证后继原生实现的兼容性。 |
| `uri_content` | 应用 | 3.1.3 | 4.0.1 / 2026-07-21 | 4.x 涉及跨端 URI 读取与文件访问语义。 |
| `url_launcher` | 应用 | 6.3.2 → 6.3.3 | 6.3.3 / 2026-10-02 | 补丁更新，复核系统链接及更新跳转。 |
| `uuid` | 应用 | 4.6.0 → 4.7.0 | 4.7.0 / 2026-12-09 | 同主版本更新，保留标识接口。 |
| `web` | 应用 | 1.1.1 | 1.1.2 / 2026-10-23 | 受 SDK 与互操作依赖约束，未单独迁移。 |
| `win32_registry` | 应用 | 3.0.3 | 3.0.3 / 2026-04-11 | 自启动 fork 要求 3.x。 |
| `window_manager` | 应用 | 0.5.2 | 0.7.2 / 2026-12-01 | 与屏幕信息、托盘协同升级，不能只换平台子包。 |
| `xdg_desktop_portal` | 应用 | 0.1.14 | 0.1.15 / 2026-10-27 | 0.1.15 需改变当前约束组合；待 Linux 沙盒与文件选择实机对照。 |

### 停维项与 Git 固定原因

- tray_manager 0.5.3 → [menu_base 0.1.1](https://pub.dev/packages/menu_base)（2022-06-01，已停维）。0.6 系列虽有满足 SDK 下限的版本，但当前完整依赖组合下求解器仍返回 0.5.3。需联测托盘点击、菜单事件与退出回调，不能直接删掉菜单模型。
- window_manager 0.5.2 → screen_retriever 0.2.2 → [screen_retriever_linux](https://pub.dev/packages/screen_retriever_linux)、[screen_retriever_macos](https://pub.dev/packages/screen_retriever_macos)、[screen_retriever_platform_interface](https://pub.dev/packages/screen_retriever_platform_interface)、[screen_retriever_windows](https://pub.dev/packages/screen_retriever_windows)，均为 0.2.2（2026-07-04，已停维）。后继版本转向 nativeapi；screen_retriever 0.3、window_manager 0.6 起要求 Flutter ≥3.47 / Dart ≥3.13，最新稳定版要求 Flutter ≥3.50 / Dart ≥3.14。下次 SDK 迁移要成组处理并检查多屏、混合缩放、窗口恢复和 Linux 托盘。不能只覆盖平台子包。
- [launch_at_startup](https://github.com/GopeedLab/launch_at_startup/commit/7ac6f842be974aa08dcd21cab6efa66a3749f2b2)：2026-09-06 的 fork 适配 win32_registry 3；同名 0.6.0 正式版改用 nativeapi，要求 Flutter 3.50。Windows 路径引号在调用点处理，保留旧启动项的识别，不擅自改写系统开关。
- [flutter_local_notifications](https://github.com/MaikuB/flutter_local_notifications/pull/2813)：截至快照 Windows 推送服务不可用的修复 PR 尚未合并；主包与 Windows 子包同固定在 2026-08-07 的补丁。实际锁定 22.2.0，非被覆盖的声明值 20.1.0；新版 23.2.0 还要求 Flutter ≥3.44。合并且发布后再撤 override。
- [flutter_inappwebview](https://github.com/GopeedLab/flutter_inappwebview/commit/0b96308862b7068ea49d871cff82723500f5762c)：2026-11-26 固定整组主包、平台接口和 Android、iOS、macOS、Windows 实现；使用配置目录和代理接口，保留 Windows 原生注册禁用与 Web 声明移除。切回正式版要先验证接口和原生创建窗口行为。
- [install_plugin](https://github.com/hui-z/flutter_install_plugin/commit/cf08af829f4a4145634f8a047108f505fdbe5eaa)：最后核对的提交 2024-10-17 调整 Android 编译 SDK，正式包停在 2023 年。应用只在 Android 安装分支使用，待移动端用系统安装入口或已维护插件对照升级、取消和权限，不在桌面维护中删除。

## 原生插件与打包链

从 flutter pub get 生成的插件元数据筛选 native_build，记录实际编译插件；纯 Dart、FFI 运行时及平台接口包未必出现在这里。

| 平台 | 原生注册项 |
|---|---|
| windows | `app_links`、`desktop_drop`、`desktop_multi_window`、`flutter_local_notifications_windows`、`jni`、`permission_handler_windows`、`screen_retriever_windows`、`share_plus`、`tray_manager`、`uri_content`、`url_launcher_windows`、`window_manager` |
| linux | `desktop_drop`、`desktop_multi_window`、`gtk`、`jni`、`screen_retriever_linux`、`tray_manager`、`uri_content`、`url_launcher_linux`、`window_manager` |
| macos | `app_links`、`desktop_drop`、`desktop_multi_window`、`device_info_plus`、`file_picker_darwin`、`flutter_inappwebview_macos`、`flutter_local_notifications`、`package_info_plus`、`screen_retriever_macos`、`share_plus`、`shared_preferences_foundation`、`tray_manager`、`uri_content`、`url_launcher_macos`、`window_manager` |
| android | `android_file_picker`、`android_id`、`app_links`、`desktop_drop`、`device_info_plus`、`external_path`、`flutter_foreground_task`、`flutter_inappwebview_android`、`flutter_local_notifications`、`install_plugin`、`jni`、`jni_flutter`、`open_filex`、`package_info_plus`、`permission_handler_android`、`share_handler_android`、`share_plus`、`shared_preferences_android`、`uri_content`、`url_launcher_android` |
| ios | `app_links`、`device_info_plus`、`external_path`、`file_picker_darwin`、`flutter_foreground_task`、`flutter_inappwebview_ios`、`flutter_local_notifications`、`install_plugin`、`open_filex`、`package_info_plus`、`permission_handler_apple`、`share_handler_ios`、`share_plus`、`shared_preferences_foundation`、`uri_content`、`url_launcher_ios` |

- Windows：CMake 复制 libgopeed.dll，工作流补 VC++ 与当前 CGo 运行库；权限子包为正式版 0.2.4，无 open_dir。两个架构仍沿用各自工具链。
- Linux：CMake 要求 GTK 3，DEB / RPM / AppImage 复用已验证的打包路线。macOS：Podfile.lock 的外部 OrderedSet 为 6.0.3，插件的 Pod 版本不等于 Dart 包版本；macOS 打包仍校验 Intel、Apple Silicon 和通用架构。
- Android：Gradle 8.14、AGP 8.11.1、Kotlin 2.2.20、desugar_jdk_libs 2.1.4、项目本地 AAR。iOS：锁文件仍有旧 file_picker 和图库相关 Pod，而新插件表使用 file_picker_darwin；需在 Apple 环境做一次 iOS 依赖重解和相册/分享回归，未手改 Pod 锁。
- 扩展脚本的 JS polyfill 另有独立锁，未改变现有生成物。npm 元数据的稳定版与本地锁对照如下；前四项是运行库，后三项是构建工具，跨主版本需重建并测试扩展运行时。

| npm | 锁定 | 最新 | 发布日期 |
|---|---|---|---|
| abortcontroller-polyfill | 1.7.8 | 1.7.8 | 2024-12-10 |
| blob-polyfill | 7.0.20220408 | 9.0.20240710 | 2024-07-10 |
| event-target-shim | 6.0.2 | 6.0.2 | 2021-01-07 |
| fastestsmallesttextencoderdecoder | 1.0.22 | 1.0.22 | 2020-06-09 |
| patch-package | 8.0.1 | 8.0.1 | 2025-09-29 |
| webpack | 5.105.4 | 5.114.4 | 2026-12-25 |
| webpack-cli | 5.1.4 | 8.0.0 | 2026-12-25 |

## 复查

在仓库根运行 `go mod tidy -diff`、`go list -m -u -json all` 和 `go list -tags nosqlite -deps ./bind/desktop ./cmd/host ./cmd/updater`。Flutter 目录运行 `flutter pub get --enforce-lockfile`、`flutter pub outdated --no-transitive` 及 `flutter pub outdated --json`。另按锁内所有 hosted 包读取 pub.dev 的 isDiscontinued、replacedBy 和最新发布时间；单看 outdated 列表会漏掉没有更新的停维项。核对 Git 固定版本时以仓库提交和插件源文件为准。

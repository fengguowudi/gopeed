# 上游 Issue 筛选 · v2.0.2

**2026-12-25 UTC，360 个开放 Issue，16 个开放 PR 不计入。** [上游列表](https://github.com/GopeedLab/gopeed/issues?q=is%3Aissue+is%3Aopen) 是动态的。本表按仓库接口分页、剔除 PR，再用独立搜索条件 `repo:GopeedLab/gopeed is:issue is:open` 比较编号集合：360 个唯一编号，缺项、重复和多余项均为 0。每条按标题、标签及可用的脱敏正文初筛，未遍历每条评论、附件和原始站点；安全披露只登记问题类别。

这是本分支的工作清单，**不是 360 项修复声明**。优先级按报告的影响分配，不代表当前版本必现。每行最后一栏是已核对的依据或下一步，不是已执行步骤的统一声明。未替上游关闭问题。

- [P0 · 崩溃、文件与数据完整性](#p0)：23 项
- [P1 · 传输失败、性能和资源占用](#p1)：106 项
- [P2 · 平台兼容与使用体验](#p2)：64 项
- [P3 · 需求与咨询](#p3)：167 项

| 结论 | 项数 | 含义 |
|---|---:|---|
|本版修复|2|有改动和本地回归，测试边界见各行。|
|部分处理|4|处理了可证实的相关情形；没有把完整的原始环境报告标成已解决。|
|已有覆盖|23|当前代码、用例或发行资产已有相应能力，不代表原环境复测成功。|
|待复现|76|保留明确的复测条件，本轮无充分证据归因。|
|需补充|61|缺少版本、协议、重现步骤或已脱敏的诊断材料。|
|合并跟踪|27|保留原编号，相关问题共用验证方案。|
|需求候选|80|需要产品取舍或独立设计，不在维护版直接引入。|
|使用说明|12|现有行为或使用入口可解释。|
|范围外|51|移动、部署、浏览器或第三方服务专属。|
|单独评估|24|需独立的平台、数据保护或维护者流程。|

## 离线回归与限制

- **文件清理**：#996 首次删除失败后同路径重建，再删旧记录会误删新文件。新增失败重试和重启后嵌套目录回归；按已准备任务的路径保护共享输出。只跟踪本下载器已知的任务目标，不声称能识别用户在外部替换的同名文件。#1026 区分“删除记录”和“清理文件”，外部调用者仍须明确指定筛选条件。
- **队列**：复现两条等待项在全部继续后变四条，以及下调并发上限时新任务越限；修复配置读写竞态。模拟 10 条本地 HTTP 请求、5 个并发名额、1 条 404（仅测试禁用重试），其余 9 个文件逐个核对内容。未改变生产重试策略和连接上限。
- **后台扫描**：在 Windows amd64、i7-9750H 上，500 / 5,000 条已完成记录的每轮进度扫描热路径，从逐项查表改为检查任务删除标记。5 轮中位数分别由 378,432 / 49,370,200 ns 降到 11,124 / 112,002 ns。只计成员判断与加锁，不含任务快照、Flutter、网络和做种，不能换算成整机 CPU 降幅。复跑：`go test -tags nosqlite -run '^$' -bench '^BenchmarkIdleProgressScan$' -benchtime=300ms -count=5 ./pkg/download`。旧路径用同一基准将 tryLockProgress 判断替换为 GetTask 查找和 TryLock。
- **BT**：Windows 本地夹具复现未选文件的临时文件被占用和同名冲突无法人工恢复；改用能释放写句柄的存储方式，保留原有文件完整性检查。选择下载、冲突重试、进度、上传统计、暂停与冷启动恢复等 8 个测试各通过 3 轮。未使用公网种群。
- **其他**：#1338 验证了含空格和中文的 Windows 启动路径格式；#1553 用本地服务核对请求头。三端原生窗口行为、用户设备上的异常及第三方来源未做通用修复声明。依赖取舍见[依赖审查](dependency-review.md)。

## P0

| 上游 | 平台 / 范围 | 问题 | 结论 | 复核依据或下一步 |
|---|---|---|---|---|
| [#1787](https://github.com/GopeedLab/gopeed/issues/1787) | Linux DEB | 升级 2.0 后启动立即崩溃。 | 需补充 | 需发行版、架构、显示会话和启动错误，区分系统库加载与图形初始化。 |
| [#1750](https://github.com/GopeedLab/gopeed/issues/1750) | Windows | 崩溃后高内存进程残留约十分钟。 | 合并跟踪 | 与 1667 保留同一崩溃线索，另核对退出时间、系统转储和回收过程。 |
| [#1724](https://github.com/GopeedLab/gopeed/issues/1724) | 未说明 | ISO 被标记完成却不能启动。 | 待复现 | 当前本地断流回归验证逐字节一致，仍需对照源文件、镜像写入及实际引导步骤，不能据此认定原问题已修。 |
| [#1667](https://github.com/GopeedLab/gopeed/issues/1667) | Windows 11 | 运行中偶发退出且缺少应用日志。 | 待复现 | 需要匹配版本的系统崩溃记录，并对照是否启用扩展、操作顺序和长时间运行状态。 |
| [#1591](https://github.com/GopeedLab/gopeed/issues/1591) | Android 平板 | 系统清理后配置损坏且已有任务不能继续。 | 单独评估 | 需在隔离的平板存储中比较清理前后配置和任务记录，不能直接清空用户数据库。 |
| [#1590](https://github.com/GopeedLab/gopeed/issues/1590) | BT | 涉及下载目录边界的安全报告。 | 单独评估 | 仅登记公开标题，交由维护者在受控流程核对，不在公开清单展开细节。 |
| [#1400](https://github.com/GopeedLab/gopeed/issues/1400) | Android | 切换网络时应用闪退，随后任务消失且设置重置。 | 单独评估 | 涉及移动端崩溃和状态丢失，交移动端优先区分存储未加载与实际丢失，再判断是否涉及共用持久化层。 |
| [#1385](https://github.com/GopeedLab/gopeed/issues/1385) | Windows 10 LTSC | 1.9.3下载系统镜像时闪退，网页、安装和便携版本均有报告。 | 待复现 | 在21H2环境用本地大文件分阶段核对进程退出时点，优先比较三种入口共用的下载核心。 |
| [#1327](https://github.com/GopeedLab/gopeed/issues/1327) | 未说明 | 同一压缩包经客户端下载两次均损坏且摘要与浏览器结果不同。 | 待复现 | 固定内容本地 HTTP 的断流、重试与续传回归通过，但未取得报告中的原始压缩包和响应条件。 |
| [#1176](https://github.com/GopeedLab/gopeed/issues/1176) | Linux（AppImage） | 升级到 1.8.2 后应用启动时图形初始化失败，无法进入界面。 | 待复现 | 报告称 1.8.1 可用，需在相同图形驱动和显示会话下对比旧版及 2.0.2 的首帧显示与进程状态。 |
| [#1033](https://github.com/GopeedLab/gopeed/issues/1033) | Arch Linux | 图形上下文找不到可用像素格式，桌面界面初始化失败。 | 合并跟踪 | 与 949 一并排查图形启动问题，保留像素格式不匹配这一分支并补充显卡驱动和显示会话。 |
| [#1026](https://github.com/GopeedLab/gopeed/issues/1026) | 服务端 | 批量删除接口未指定任务时据报连同全部文件一起删除。 | 部分处理 | TestDeleteAllTasksKeepsFilesWithoutForce 验证无过滤器且 force=false 会清空记录、保留文件。Flutter 选中删除遇空列表或 null 现不再发请求。旧版文件丢失未复现。 |
| [#996](https://github.com/GopeedLab/gopeed/issues/996) | 未说明 | 旧任务删除失败后重建同路径任务，再删旧任务时新文件也被删除。 | 本版修复 | TestDeletePreservesReusedOutput 原先丢失新任务文件，现重试删除只清理旧记录；重载目录与嵌套任务另有回归。 |
| [#949](https://github.com/GopeedLab/gopeed/issues/949) | Linux（AppImage） | 1.6.10 桌面包启动时图形初始化失败，应用无法打开。 | 待复现 | 需在相同显卡驱动及显示会话下对照 AppImage 与其他安装包，确认图形实现不可用时的启动表现。 |
| [#884](https://github.com/GopeedLab/gopeed/issues/884) | Windows 11 | 便携版随移动存储换机后所有配置消失。 | 待复现 | 用两套系统和测试配置对照盘符变化前后的数据库位置与内容，区分读错目录和实际丢失。 |
| [#790](https://github.com/GopeedLab/gopeed/issues/790) | Windows 10 x64 | 便携版最小化到任务栏后经常意外退出。 | 待复现 | 以 1.6.1 便携版为对照，反复最小化并核对进程、托盘图标和在途任务是否仍在。 |
| [#655](https://github.com/GopeedLab/gopeed/issues/655) | Windows 11 x64 | 镜像下载量超过标称大小，重启后虽显示完成但文件内容错误。 | 待复现 | 本地 HTTP 在 4,294,967,419 字节暂停，序列化检查点后用新下载器实例续传，4,303,355,941 字节逐字节一致；未复现旧便携版的进程重启与源站条件。 |
| [#652](https://github.com/GopeedLab/gopeed/issues/652) | macOS 15.1 测试版 | 通过浏览器扩展添加系统镜像下载时应用闪退。 | 待复现 | 以 1.5.8 为基线，用同一本地镜像对照扩展投递与手动添加，并区分测试版和正式系统。 |
| [#631](https://github.com/GopeedLab/gopeed/issues/631) | Android 14 | 粘贴带换行和附文的磁力链接后任务列表清空，重新添加也无法恢复进度。 | 单独评估 | 1.5.7 涉及已完成记录及未完成进度，需用隔离测试库区分界面清空、记录丢失与已有文件未识别。 |
| [#569](https://github.com/GopeedLab/gopeed/issues/569) | Android 14 GrapheneOS | 种子任务停滞后切换网络并重启，已下载进度归零。 | 单独评估 | 以 internal/protocol/bt/download_test.go 的冷启动续传测试为参照，核对文件是否仍在及重新校验后进度是否恢复。 |
| [#485](https://github.com/GopeedLab/gopeed/issues/485) | 未说明 | 启动第五个任务后出现弹窗，点击按钮随即崩溃退出。 | 待复现 | 优先用五个本地任务核对并发上限切换，补充系统、版本、任务协议及弹窗按钮含义。 |
| [#436](https://github.com/GopeedLab/gopeed/issues/436) | Android 12 | 同一播放列表从特定来源下载后乱码且校验值改变，换来源或下载器则正常。 | 待复现 | 桌面尚未验证，优先用固定字节的本地样本对照不同响应编码及分段方式，逐项比对共用核心的落盘内容。 |
| [#357](https://github.com/GopeedLab/gopeed/issues/357) | 桌面系统未说明、OpenWrt | 下载时电脑处理器占用超过八成，路由器满载并崩溃。 | 待复现 | 1.5.3报告未说明协议与并发数，先在隔离的本地下载环境测量客户端负载和连接数，不以路由器崩溃为测试目标。 |

## P1

| 上游 | 平台 / 范围 | 问题 | 结论 | 复核依据或下一步 |
|---|---|---|---|---|
| [#1857](https://github.com/GopeedLab/gopeed/issues/1857) | 桌面端 | 无活动任务时后台 CPU 在 0–2% 间波动。 | 部分处理 | 复现有大量历史记录时每轮进度扫描重复查表，已改为线性扫描。空任务托盘时的整机 CPU 占用需另测。 |
| [#1844](https://github.com/GopeedLab/gopeed/issues/1844) | Android | 升级 2.0 后速度数秒内明显下降。 | 范围外 | 需在相同网络和源站下比较前台、后台及系统节电状态，桌面构建不能验证手机限速。 |
| [#1843](https://github.com/GopeedLab/gopeed/issues/1843) | 未说明 | ED2K 任务一直显示下载中但无速度。 | 需补充 | 需区分未发现来源、连接等待与传输停滞，并补充版本和可用源数量。 |
| [#1800](https://github.com/GopeedLab/gopeed/issues/1800) | Fedora、Flatpak | 关闭下载进度窗后界面失效，通知也无法发送。 | 待复现 | 现有进度窗测试在 Linux 禁用自动弹出；仍需在 Wayland 双显卡环境分别验证子窗口销毁与通知权限。 |
| [#1781](https://github.com/GopeedLab/gopeed/issues/1781) | 第三方网站 | 特定来源返回拒绝访问。 | 范围外 | 站点要求交互验证，不能把未获授权的响应判作普通下载重试故障。 |
| [#1780](https://github.com/GopeedLab/gopeed/issues/1780) | 第三方网站 | 预期大文件，实际取得很小的文件。 | 需补充 | 先核对响应类型、扩展匹配结果及是否为分享页，未复测该网站。 |
| [#1738](https://github.com/GopeedLab/gopeed/issues/1738) | 未说明 | 驱动下载中断，刷新来源后才能重试。 | 待复现 | 用本地可过期的重定向响应对照原地址重试和分段续传，不请求报告中的链接。 |
| [#1666](https://github.com/GopeedLab/gopeed/issues/1666) | Windows | 扩展合并下载时内存峰值高，完成后不回落。 | 待复现 | 分别采样普通 HTTP、内存数据源及本地合并任务的堆和进程私有内存，不以峰值单独判断泄漏。 |
| [#1652](https://github.com/GopeedLab/gopeed/issues/1652) | Windows 11 | 特定来源始终只显示一个连接。 | 待复现 | 需核对分段响应、文件大小、剩余区间及来源并发能力；不会为此提高连接上限。 |
| [#1646](https://github.com/GopeedLab/gopeed/issues/1646) | BT、服务端 | 多文件种子进度及上下行速度虚高。 | 已有覆盖 | 本地 BT 测试分别核对已校验进度、共享分片、上下行统计；不能据此推断原公网种群速度。 |
| [#1632](https://github.com/GopeedLab/gopeed/issues/1632) | Linux | 测试版提示找不到下载源。 | 需补充 | 需协议、输入形式、扩展版本和失败阶段，截图不能区分源站和解析失败。 |
| [#1621](https://github.com/GopeedLab/gopeed/issues/1621) | Windows 11 | 界面空闲时仍有持续 CPU 开销，曾运行 BT。 | 合并跟踪 | 与 1857 对照完全空闲、后台做种和已停止任务的 CPU 采样。 |
| [#1602](https://github.com/GopeedLab/gopeed/issues/1602) | 桌面端 | 启用系统代理后扩展仍安装失败。 | 需补充 | 需区分目录获取、仓库下载及安装错误，并确认系统代理类型与应用配置。 |
| [#1600](https://github.com/GopeedLab/gopeed/issues/1600) | Windows、HTTP | 预取完整文件后从头重下。 | 已有覆盖 | prefetch_copy_test.go 覆盖接管、短写和目标缺失，完整预取进度另有回归；未按原报告重跑超大远程文件。 |
| [#1598](https://github.com/GopeedLab/gopeed/issues/1598) | Windows | 旧版命名管道句柄不断增加。 | 已有覆盖 | 报告针对 dart_ipc 1.0.1，当前锁定 2.0.2；未做同等时长句柄采样。 |
| [#1579](https://github.com/GopeedLab/gopeed/issues/1579) | 未说明 | 出现客户端未初始化异常后无法下载。 | 合并跟踪 | 关联 1089，需平台、版本及首次触发路径，不能仅凭字段名确定同一原因。 |
| [#1574](https://github.com/GopeedLab/gopeed/issues/1574) | Windows 11、exFAT | 外置启动盘下载大文件时磁盘与资源管理器失去响应。 | 待复现 | 需同一外盘、分配单元及文件大小下的对照测试；普通临时目录不足以验证。 |
| [#1533](https://github.com/GopeedLab/gopeed/issues/1533) | 未说明 | 电驴任务创建后进度一直为零。 | 需补充 | 请说明客户端版本、等待时长、是否发现来源及其他有源任务能否传输，以区分无源和启动失败。 |
| [#1502](https://github.com/GopeedLab/gopeed/issues/1502) | 未说明 | 点击打开日志目录后程序失去响应。 | 需补充 | 请补充桌面系统、版本、文件管理器是否弹出及界面能否自行恢复，以定位阻塞阶段。 |
| [#1473](https://github.com/GopeedLab/gopeed/issues/1473) | 未说明 | 经 OpenList 挂载的非公开对象存储文件可在浏览器下载，但客户端停在零进度后失败。 | 待复现 | 用本地模拟存储响应对照浏览器转交与直接建任务，区分跳转、文件探测和首段传输失败。 |
| [#1449](https://github.com/GopeedLab/gopeed/issues/1449) | 未说明 | OpenList 大文件下载停速后删除任务会暂时卡住弹窗，恢复后文件仍在。 | 待复现 | 用本地慢响应模拟传输中断，核对取消等待时间、任务移除顺序与不保留文件时的磁盘清理。 |
| [#1432](https://github.com/GopeedLab/gopeed/issues/1432) | 未说明 | 用户称某地址提交后没有下载反应。 | 需补充 | 正文仅有图片与地址占位，需确认实际版本号、协议、任务是否生成及首个可见异常。 |
| [#1428](https://github.com/GopeedLab/gopeed/issues/1428) | Debian 13 服务端 | 低内存设备运行网页版时即使空闲也出现内存高占用并失去响应。 | 单独评估 | 报告的2GB设备内存峰值约1.6GB，建议离线对比空任务库下服务端与桌面共用核心的驻留内存变化。 |
| [#1420](https://github.com/GopeedLab/gopeed/issues/1420) | Docker 服务端 | 同一网盘分享解析扩展在容器内失败而在 Windows 桌面正常。 | 范围外 | 已有桌面正常的对照，先由容器部署侧核对镜像和扩展版本，尚无共用核心故障证据。 |
| [#1419](https://github.com/GopeedLab/gopeed/issues/1419) | 跨平台 | 1.9.3桌面端新建任务未触发扩展解析，而网页版可触发。 | 待复现 | 旧版桌面表单与网页表现不同，需要普通链接与磁力链接分开核对，核心扩展匹配测试不能证明桌面投递正常。 |
| [#1411](https://github.com/GopeedLab/gopeed/issues/1411) | Docker 服务端 | 旧容器版本开启启动续传后重启仍将未完成任务留在暂停状态。 | 已有覆盖 | pkg/download/downloader.go 已检查顶层启动选项，pkg/download/downloader_test.go 区分旧扩展字段和顶层字段，需留意旧配置迁移。 |
| [#1406](https://github.com/GopeedLab/gopeed/issues/1406) | 未说明 | 浏览器可正常获取 AMD 驱动而客户端无法下载。 | 需补充 | 需说明是浏览器接管还是手动建任务，并补充失败发生在文件名解析前还是开始传输后。 |
| [#1405](https://github.com/GopeedLab/gopeed/issues/1405) | 未说明 | 十余个种子在本客户端均无速度，其他工具可正常下载。 | 需补充 | 请提供版本及同一网络下的节点发现、连接数量和元数据获取状态，区分发现失败与连接后停速。 |
| [#1393](https://github.com/GopeedLab/gopeed/issues/1393) | 未说明 | 提取直链后下载速度仍低于另一款下载器。 | 需补充 | 需给出同设备同网络下的稳定吞吐、连接数、文件大小和分段支持情况，排除测试条件不同。 |
| [#1390](https://github.com/GopeedLab/gopeed/issues/1390) | 未说明 | 1.9.3接管 OneDrive 文件夹打包下载后仅得到空压缩包。 | 待复现 | 用本地动态打包响应对照单文件与文件夹下载，检查未知长度响应是否被提前判定完成。 |
| [#1386](https://github.com/GopeedLab/gopeed/issues/1386) | 未说明 | 添加电驴链接时出现空指针异常，任务无法识别。 | 待复现 | 以离线合成样例比较粘贴文本和规范输入的解析结果，确认异常是否仅限建任务失败或会退出进程。 |
| [#1383](https://github.com/GopeedLab/gopeed/issues/1383) | Windows | 1.9.3便携版下载期间资源管理器明显卡顿甚至无响应。 | 待复现 | 系统名称与构建号描述不一致，先确认实际版本，再对比下载目录打开与关闭时的磁盘负载和界面响应。 |
| [#1377](https://github.com/GopeedLab/gopeed/issues/1377) | 未说明 | 用户称 Civitai 模型下载均无法完成。 | 需补充 | 当前仅指向单一站点，需区分点击后未接管、任务解析失败和已建任务无数据三种情况。 |
| [#1349](https://github.com/GopeedLab/gopeed/issues/1349) | 未说明 | 硬件监测软件官网的下载在两个下载器中失败，但 Edge 可完成。 | 需补充 | 需对照浏览器直接下载与接管后的文件探测结果，判断是否仅为该站点的交付方式差异。 |
| [#1342](https://github.com/GopeedLab/gopeed/issues/1342) | 未说明 | 已开启启动续传，但每次启动客户端仍不恢复未完成任务。 | 合并跟踪 | 与1411共查顶层配置持久化，桌面端需区分真正退出重启与从托盘重新打开窗口。 |
| [#1341](https://github.com/GopeedLab/gopeed/issues/1341) | 未说明 | 下载启动后路由器上的 UPnP 端口映射很快消失。 | 待复现 | 同一路由器下其他客户端能维持映射，需记录映射存续时间及消失时 BT 任务是否仍活跃。 |
| [#1339](https://github.com/GopeedLab/gopeed/issues/1339) | Ubuntu 22.04 | 长时间运行时 Gopeed 进程显存占用偏高。 | 待复现 | 1.9.3 的单次采样约为 2.5 GB，需对比窗口显示、最小化及空闲期间的显存趋势，判断是否持续增长。 |
| [#1330](https://github.com/GopeedLab/gopeed/issues/1330) | Ubuntu Server（Docker） | 容器空闲时 CPU 占用反而高于并行下载时。 | 待复现 | 已去除大量历史任务时的重复遍历；仍需容器内按任务数量、BT 活动及网页订阅情况采样。 |
| [#1300](https://github.com/GopeedLab/gopeed/issues/1300) | 浏览器 | 获取 YouTube 资源后只显示未知文件。 | 范围外 | 现有信息仅指向特定站点的资源提取，缺少独立直链在桌面核心中解析异常的证据。 |
| [#1292](https://github.com/GopeedLab/gopeed/issues/1292) | Windows 11 ARM64 | 未使用 BT 时应用在后台仍持续占用约一成 CPU。 | 待复现 | 本轮修复历史列表扫描，尚需 ARM64 实机分别采样窗口呈现、托盘和后台传输线程。 |
| [#1288](https://github.com/GopeedLab/gopeed/issues/1288) | 未说明 | 做种方观察到 Gopeed 对端接收数倍文件体积却一直显示零进度。 | 需补充 | 仅有对端统计且版本标识为开发版，需在本地受控种群比对接收端已校验分片与发送端累计流量。 |
| [#1283](https://github.com/GopeedLab/gopeed/issues/1283) | 浏览器 | 需要站点交互验证的文件长时间停在解析页面。 | 范围外 | 站点验证流程不属于通用下载核心，可另提解析超时后明确提示需要用户处理的体验需求。 |
| [#1250](https://github.com/GopeedLab/gopeed/issues/1250) | 未说明 | 特定资源站的大文件此前可以下载，近期被服务器拒绝。 | 需补充 | 需区分浏览器同时下载相同资源是否也被拒绝，以及失败发生在解析还是传输阶段。 |
| [#1245](https://github.com/GopeedLab/gopeed/issues/1245) | 未说明 | 单个资源下载速度过慢，用户希望改善吞吐。 | 需补充 | 缺少可比较的速率数据，需补充协议、连接数和同一时段浏览器下载同一文件的平均速度。 |
| [#1210](https://github.com/GopeedLab/gopeed/issues/1210) | iOS | 手机端下载本人网盘中的文件仍被提示资源归属不符。 | 范围外 | 现象涉及移动端网盘服务的资源识别，未报告普通文件下载也失败。 |
| [#1208](https://github.com/GopeedLab/gopeed/issues/1208) | macOS | 添加下载链接时客户端尚未初始化，导致任务创建失败。 | 待复现 | 分别在冷启动后立即添加及主界面就绪后添加本地文件链接，比较首次请求能否正常提交。 |
| [#1195](https://github.com/GopeedLab/gopeed/issues/1195) | iOS | 离开应用后正在进行的下载停止。 | 范围外 | 需由 iOS 端区分后台挂起与返回前台后不能继续，和 1112 的后台能力需求关联。 |
| [#1167](https://github.com/GopeedLab/gopeed/issues/1167) | 浏览器 | 扩展延迟提示创建成功，但客户端未出现对应下载任务。 | 需补充 | 需提供浏览器、扩展与桌面版版本，并确认当时是否开启下载前确认及任务是否进入其他分类。 |
| [#1160](https://github.com/GopeedLab/gopeed/issues/1160) | Windows 10 x64 | Firefox 拦截后仅唤起主页或白屏，未进入新建任务界面。 | 待复现 | 1.8.2 配合扩展 1.1.1 时报告本地通信组件被占用，需对比首次启动与已运行时的任务交接。 |
| [#1147](https://github.com/GopeedLab/gopeed/issues/1147) | Debian 13 | Firefox 和 Edge 扩展都无法正常接管下载。 | 合并跟踪 | 与 1124 一起核对 Linux 浏览器接管链路，保留桌面版 1.8.2 和扩展 1.1.1 这组版本条件。 |
| [#1143](https://github.com/GopeedLab/gopeed/issues/1143) | 未说明 | BT 任务能列出文件但在 1.8.1 中没有下载速度。 | 待复现 | 报告称退回 1.8.0 后恢复，适合使用相同本地种子和固定做种端比较各版首片到达时间。 |
| [#1142](https://github.com/GopeedLab/gopeed/issues/1142) | iOS | 预期数百兆的文件瞬间完成，实际只有数百千字节。 | 范围外 | 仅有 iOS 安装包环境反馈，需移动端先确认保存的是目标文件还是小体积响应页面。 |
| [#1140](https://github.com/GopeedLab/gopeed/issues/1140) | 未说明 | 首次下载速度正常，第二次下载却逐渐降速直至停滞。 | 待复现 | 其他客户端仍有正常吞吐，需区分第二次为新建还是续传，并对照固定本地资源的两轮速度变化。 |
| [#1134](https://github.com/GopeedLab/gopeed/issues/1134) | 未说明 | 报告涉及下载异常，但脱敏后无法判断具体表现。 | 需补充 | 请补充非敏感的任务类型及失败阶段，说明是无法创建、无法传输还是完成结果异常。 |
| [#1124](https://github.com/GopeedLab/gopeed/issues/1124) | Ubuntu 22.04 | Chrome 和 Firefox 仍由浏览器自身下载，未交给桌面端。 | 待复现 | 1.7.1 和 1.8.0 搭配扩展 1.0.3 均有反馈，需按浏览器安装来源对比拦截和客户端唤起两个阶段。 |
| [#1120](https://github.com/GopeedLab/gopeed/issues/1120) | 未说明 | 办公系统导出大量数据时仅下载到入口文件，未得到预期表单。 | 待复现 | 用本地延迟返回附件的样例对比小批量与长等待场景，区分响应超时和误保存中间页面。 |
| [#1089](https://github.com/GopeedLab/gopeed/issues/1089) | NixOS | 安装后出现客户端未初始化错误。 | 合并跟踪 | 与 1208 归入客户端初始化问题，需补充 NixOS 包版本和首次触发操作以区分打包差异。 |
| [#1083](https://github.com/GopeedLab/gopeed/issues/1083) | Windows 11 24H2 | Vivaldi 安装扩展后仍不能捕获下载。 | 待复现 | 以 Vivaldi 7.5 和扩展 1.03 为旧版对照，比较同机其他 Chromium 浏览器能否将本地样例交给桌面端。 |
| [#1074](https://github.com/GopeedLab/gopeed/issues/1074) | 未说明 | 下载临近完成时明显降速，删除弹窗的保留文件选项也容易误解。 | 待复现 | 先按协议记录尾段剩余分片和写盘耗时，删除交互另核对勾选含义与默认行为。 |
| [#1073](https://github.com/GopeedLab/gopeed/issues/1073) | 未说明 | 网页资源未能下载且识别出的文件名不正确。 | 需补充 | 需说明提交的是网页还是文件直链，并提供脱敏的响应类型、文件名来源和失败阶段。 |
| [#1063](https://github.com/GopeedLab/gopeed/issues/1063) | Windows | 调整通信协议并重启后配置归零、任务列表为空，但默认目录仍可下载。 | 待复现 | 报告基于 1.7.1，切换协议前后应分别检查配置和任务查询是否连接到同一实例。 |
| [#1061](https://github.com/GopeedLab/gopeed/issues/1061) | 未说明 | 提交下载时提示协议不受支持。 | 需补充 | 现有文字不能确定协议类型，需补充协议名称、客户端版本及任务创建入口。 |
| [#1048](https://github.com/GopeedLab/gopeed/issues/1048) | Debian 12 | 使用 Unix 套接字通信时无法捕获下载，切换到 HTTP 后可用。 | 待复现 | 需固定浏览器与客户端版本，对比两种通信方式下捕获请求是否到达桌面实例。 |
| [#1042](https://github.com/GopeedLab/gopeed/issues/1042) | 服务端 | 同类下载在服务端比客户端慢，怀疑与服务配置有关。 | 需补充 | 需给出同一资源在两端的并发数、出口带宽、存储类型及实测吞吐。 |
| [#1038](https://github.com/GopeedLab/gopeed/issues/1038) | Windows 11（Firefox） | 浏览器可捕获其他站点下载，但无法捕获特定归档站的下载。 | 范围外 | Firefox 138 与扩展 1.0.3 下登录前后均有站点差异，交扩展项目检查捕获兼容性。 |
| [#1037](https://github.com/GopeedLab/gopeed/issues/1037) | 跨平台 | 删除 BT 任务并保留文件后疑似未向追踪器通知停止。 | 待复现 | 用本地模拟追踪器对比两种删除选项下的停止事件和做种状态，确认文件保留与任务释放互不影响。 |
| [#1036](https://github.com/GopeedLab/gopeed/issues/1036) | 跨平台 | 添加种子后取消文件选择，已开始的追踪器会话疑似没有结束。 | 待复现 | 用离线种子和模拟追踪器记录预解析至取消的事件顺序，区别于已建任务的删除流程。 |
| [#1034](https://github.com/GopeedLab/gopeed/issues/1034) | 未说明 | 下载安装包比浏览器慢很多，完成时也未收到提示。 | 需补充 | 需对照同一文件的分段支持、并发设置和速度单位，通知部分另确认桌面系统及通知权限。 |
| [#1024](https://github.com/GopeedLab/gopeed/issues/1024) | 未说明 | 从 1.6.9 升级到 1.7 后并发设置归零且重启后修改丢失。 | 合并跟踪 | 与 1063 共查设置读取异常，保留旧配置升级且不切换通信协议的独立对照组。 |
| [#1010](https://github.com/GopeedLab/gopeed/issues/1010) | 跨平台 | 同一磁力资源换目录新建后直接显示完成，但新目录没有文件。 | 待复现 | 用本地测试种子保留首个已完成任务，再分别核对第二个任务的保存路径、完成状态和实际文件。 |
| [#1007](https://github.com/GopeedLab/gopeed/issues/1007) | 未说明 | 升级至 1.7.0 后原可用的 Real Debrid 下载链接失效。 | 需补充 | 需区分解析失败与传输失败，并补充前后版本的响应类别及链接有效期以判断是否为核心回归。 |
| [#998](https://github.com/GopeedLab/gopeed/issues/998) | 未说明 | 1.7.0 再次出现下载自动暂停，期间服务端反复提示请求过频。 | 待复现 | 可用本地模拟限流响应检查重试间隔、重试上限以及最终任务状态是否与暂停提示一致。 |
| [#997](https://github.com/GopeedLab/gopeed/issues/997) | 服务端（Docker） | 挂载硬盘并发下载大文件时界面速率远高于实际写入速度。 | 合并跟踪 | 与 987 共查并发写盘，保留 1.7.0 下五任务八线程和挂载目录条件，分开统计接收与落盘字节。 |
| [#992](https://github.com/GopeedLab/gopeed/issues/992) | 未说明 | 仅说明 1.6.11 可正常使用，未描述其他版本的异常。 | 需补充 | 需先明确受影响版本、具体操作和预期结果，不能仅据旧版可用判定与相邻报告相同。 |
| [#991](https://github.com/GopeedLab/gopeed/issues/991) | 未说明 | 更新后无法下载，正文未交代具体表现。 | 需补充 | 需用文字说明升级前后版本、资源协议及任务是在创建时还是传输时失败。 |
| [#987](https://github.com/GopeedLab/gopeed/issues/987) | 未说明 | 多个大文件并发下载时磁盘持续满载，系统卡顿且吞吐明显下降。 | 待复现 | 离线对照单任务与多任务的写入模式、磁盘队列和响应延迟，逐步调整单任务连接数。 |
| [#976](https://github.com/GopeedLab/gopeed/issues/976) | 浏览器（Edge） | Edge 使用 1.0.3 扩展时无法接管下载。 | 需补充 | 需明确桌面端版本、扩展连接状态以及手动发送任务是否可用，以定位浏览器与客户端的分界。 |
| [#970](https://github.com/GopeedLab/gopeed/issues/970) | iOS | 此前可下载的磁力资源近期也全部请求超时。 | 需补充 | 1.6.10 和 1.6.11 均受影响，需区分元数据获取与实际传输超时，并对照同网络桌面表现。 |
| [#892](https://github.com/GopeedLab/gopeed/issues/892) | iPadOS 18.2 | 应用切到后台后下载立即停止。 | 范围外 | 报告来自 1.6.7 平板端，需由移动端核对后台执行条件。 |
| [#874](https://github.com/GopeedLab/gopeed/issues/874) | iOS 18.2.1 | 锁屏或切后台会中断下载，另希望刷新非种子链接。 | 合并跟踪 | 与 784 的 1.6.7 移动端报告一致，换链续传需求另并入 658。 |
| [#869](https://github.com/GopeedLab/gopeed/issues/869) | Windows 11 专业版 | 下载期间处理器频繁满载，任务完成后退出仍有明显卡顿。 | 待复现 | 针对 1.6.6 的现象分别记录本地 HTTP 与 BT 任务运行、完成及退出耗时和处理器占用。 |
| [#829](https://github.com/GopeedLab/gopeed/issues/829) | Android 14 | 无法识别第三方网盘的文件夹。 | 范围外 | 报告仅涉及 1.6.3 安卓端特定网盘目录解析，未涉及桌面直链传输。 |
| [#809](https://github.com/GopeedLab/gopeed/issues/809) | Windows 11 | 种子下载完成后调高分享率导致处理器满载。 | 待复现 | 按 1.6.1 的分享率从 10 调至 20 的条件，对照固定节点数下做种前后占用。 |
| [#789](https://github.com/GopeedLab/gopeed/issues/789) | 未说明 | 报告某社交平台内容无法下载。 | 需补充 | 仅有简短标题，需说明客户端版本、使用的解析扩展及失败发生在解析还是传输阶段。 |
| [#784](https://github.com/GopeedLab/gopeed/issues/784) | iOS 18.2.1 | 应用转入后台或锁屏后下载失败，并希望更新普通下载链接。 | 范围外 | 1.6.7 的锁屏问题交移动端跟踪，跨平台换链需求可参照 658。 |
| [#781](https://github.com/GopeedLab/gopeed/issues/781) | Windows 10、Android | 同一站点的 BT 任务在两端表现不同，用户怀疑与客户端标识有关。 | 需补充 | 共用实现 internal/protocol/bt/storage.go 使用 anacrolix 依赖，需补 Windows 版本和同种子两端连接情况，选档及安卓目录另议。 |
| [#770](https://github.com/GopeedLab/gopeed/issues/770) | Windows 11 24H2 | 程序启动后无法打开界面且只能强制结束。 | 待复现 | 1.6.0 及更早版本均有报告，需对照空配置冷启动与已有后台实例时的窗口状态。 |
| [#768](https://github.com/GopeedLab/gopeed/issues/768) | 浏览器与桌面端 | 网盘脚本投递不兼容且直链无速度，另有站点链接未被捕获。 | 需补充 | 需分别确认脚本所用接口与同一有效直链手动添加的结果，页面捕获问题交扩展侧。 |
| [#758](https://github.com/GopeedLab/gopeed/issues/758) | Debian 12 | 限时链接过期后队列阻塞，后续任务无法开始。 | 部分处理 | 本地 404 终止后后续任务能启动；已修复等待队列重复及陈旧项占位，不把过期链接自动换源。 |
| [#756](https://github.com/GopeedLab/gopeed/issues/756) | Debian 12 网页端 | 数万项任务混在下载列表中引发卡顿且难以清理等待项。 | 需求候选 | 以万级模拟任务比较按状态分页与独立等待页的刷新耗时，保留等待项批量删除能力。 |
| [#734](https://github.com/GopeedLab/gopeed/issues/734) | 未说明 | 下载仍有速度但已下载字节数与进度条反复回退。 | 需补充 | 需提供协议、版本、是否存在重试及最终文件大小，以区分重复传输和界面计数异常。 |
| [#725](https://github.com/GopeedLab/gopeed/issues/725) | Windows 10 专业版 | 未完成任务隔日继续时从头下载。 | 需补充 | internal/protocol/http/fetcher_test.go 区分续传与不支持范围请求时重下，需确认 1.5.8 原任务协议和源端分段能力。 |
| [#661](https://github.com/GopeedLab/gopeed/issues/661) | Fedora 40 Flatpak | 保存到外接硬盘时下载无反应，主目录则正常。 | 待复现 | 按 1.5.8 的目录差异对照沙盒可写范围、外盘挂载方式及同一文件在普通安装包中的表现。 |
| [#657](https://github.com/GopeedLab/gopeed/issues/657) | Windows 11 23H2 | 任务开始有正常速度但很快降到零。 | 需补充 | 1.5.8 x64 报告未说明协议，需补降速持续时间、并发设置以及暂停恢复后的表现。 |
| [#653](https://github.com/GopeedLab/gopeed/issues/653) | Windows 11 家庭版 23H2 | 多个下载任务在八至九成进度时停滞。 | 需补充 | 请补 1.5.8 下是否跨来源出现、最后活动分段的状态及降低并发后的结果。 |
| [#586](https://github.com/GopeedLab/gopeed/issues/586) | Ubuntu 24.04 Snap | 本地添加和扩展投递的任务均停滞，切换通信方式也无效。 | 待复现 | 针对 1.5.7 Snap 包，使用本地测试源和可写目录对照非沙盒版本，先排除扩展投递差异。 |
| [#564](https://github.com/GopeedLab/gopeed/issues/564) | 未说明 | 百度网盘下载速度很低且间歇归零。 | 需补充 | 需补客户端版本、链接生成方式和其他来源的速度对照，不能仅凭单站表现认定设置错误。 |
| [#559](https://github.com/GopeedLab/gopeed/issues/559) | Linux 网页端 | 并发上限为五时首批五项完成后其余五项未自动启动。 | 部分处理 | 重复继续可使两条等待任务重复入队，已修复。TestQueueDrainsAfterHTTPFailure 以 5 个名额跑 10 条本地请求，1 条失败、9 条内容正确；未复现原网页会话。 |
| [#509](https://github.com/GopeedLab/gopeed/issues/509) | Windows 11 | 文件下载和扩展安装均失败。 | 需补充 | 1.5.6还出现配置读取异常和订阅服务错误，需分别确认本地任务能否创建及扩展失败所处阶段。 |
| [#507](https://github.com/GopeedLab/gopeed/issues/507) | 未说明 | 经多节点负载均衡代理下载时越接近完成速度越低。 | 待复现 | 用同一分段文件对照单路径和多条不同带宽路径，记录尾段剩余连接数与各段完成时间。 |
| [#494](https://github.com/GopeedLab/gopeed/issues/494) | Ubuntu 22.04 | Chrome扩展不能接管下载，Firefox接管后未启动任务。 | 需补充 | 报告只给出0.0.4，需补桌面版版本及两种浏览器分别搭配Deb和Flatpak时是否出现新任务。 |
| [#484](https://github.com/GopeedLab/gopeed/issues/484) | Windows | 浏览器接管群晖远程下载后显示完成，但不同文件均只保存相同的小块内容。 | 范围外 | 异常限定在群晖远程网页接管链路，浏览器直接下载正常，先由扩展侧核对交接前后的文件类型与大小。 |
| [#467](https://github.com/GopeedLab/gopeed/issues/467) | Windows 11 | 没有运行任务时进程仍频繁分配和释放内存。 | 待复现 | 对照1.5.6描述，在空列表及保留历史任务两种状态下观察内存基线、波动周期和处理器占用。 |
| [#459](https://github.com/GopeedLab/gopeed/issues/459) | 未说明 | 报告下载异常但仅附截图，无法判断失败阶段。 | 需补充 | 请用文字说明系统、应用版本、任务协议及创建后是否开始传输。 |
| [#421](https://github.com/GopeedLab/gopeed/issues/421) | 未说明 | 粘贴阿里云盘直链创建下载总是失败。 | 需补充 | 需区分分享页面与文件直链，说明链接有效期内浏览器能否直接下载及任务失败阶段。 |
| [#355](https://github.com/GopeedLab/gopeed/issues/355) | 桌面系统未说明 | 传输中未经暂停直接从任务栏退出，重启后原任务无法继续。 | 待复现 | 用可续传的本地文件对照先暂停再退出和直接退出，核对重启后的任务状态、已下载长度及恢复操作结果。 |

## P2

| 上游 | 平台 / 范围 | 问题 | 结论 | 复核依据或下一步 |
|---|---|---|---|---|
| [#1841](https://github.com/GopeedLab/gopeed/issues/1841) | Windows | 禁用集显后通过远程桌面打开应用时窗口空白。 | 待复现 | 需对比本地会话、远程会话和显卡启用状态，核对渲染首帧。 |
| [#1809](https://github.com/GopeedLab/gopeed/issues/1809) | Edge、桌面端 | 浏览器传入 GitHub 下载后大小一直未知。 | 待复现 | 对照直接粘贴和插件投递，检查重定向后是否返回长度及任务是否刷新估计值。 |
| [#1767](https://github.com/GopeedLab/gopeed/issues/1767) | Android | 安装时 Google Play 显示警告。 | 范围外 | 需由移动发行方核对安装渠道、签名来源与平台反馈，不更改桌面包。 |
| [#1739](https://github.com/GopeedLab/gopeed/issues/1739) | Fedora | 每次启动都出现黑窗。 | 需补充 | 需桌面会话、图形驱动和包类型；黑窗本身不能证明与 1800 同因。 |
| [#1727](https://github.com/GopeedLab/gopeed/issues/1727) | Debian KDE | 1.9.3 无法升级到 2.0。 | 需补充 | 需区分 DEB、AppImage 及失败环节；本仓库的新更新源不改变上游旧客户端。 |
| [#1718](https://github.com/GopeedLab/gopeed/issues/1718) | iOS | 应用无法安装。 | 范围外 | 移动端报告未注明签名渠道、系统版本或具体安装阶段。 |
| [#1707](https://github.com/GopeedLab/gopeed/issues/1707) | Docker、Web | 升级后旧浏览器仍显示旧界面且不能登录。 | 范围外 | WebAssets 测试覆盖静态资源再验证；旧浏览器残留缓存仍需按真实容器升级路径检查。 |
| [#1685](https://github.com/GopeedLab/gopeed/issues/1685) | Linux DEB | 上游测试版发行说明中的 DEB 下载链接失效。 | 已有覆盖 | 本仓库 v2.0.1 有 amd64、arm64 两种 DEB，发布流程检查文件；不修改上游历史发行说明。 |
| [#1647](https://github.com/GopeedLab/gopeed/issues/1647) | iOS | 希望修改移动端通信端口。 | 范围外 | 仅涉及 iOS 的接口配置和系统生命周期。 |
| [#1616](https://github.com/GopeedLab/gopeed/issues/1616) | Web | 未加载已存偏好时可能提前发送使用统计。 | 已有覆盖 | downloader_config_init_test.dart 验证配置读取失败时默认关闭统计，以及成功读取时尊重用户选项。 |
| [#1560](https://github.com/GopeedLab/gopeed/issues/1560) | 桌面端 | 高分屏下文件名过小，希望支持缩放。 | 需求候选 | 先记录屏幕缩放率并验证列表行高、截断及多语言布局。 |
| [#1559](https://github.com/GopeedLab/gopeed/issues/1559) | Firefox | 浏览器扩展在 157 版无法启用。 | 范围外 | 浏览器加载扩展阶段的问题，需要对应扩展版本和浏览器提示，不在桌面下载引擎修改。 |
| [#1556](https://github.com/GopeedLab/gopeed/issues/1556) | 浏览器 | Firefox 140.16.0 ESR 多次下载均未被接管。 | 合并跟踪 | 与1448同查 Firefox 捕获流程，保留64位长期支持版作为独立对照并补扩展版本。 |
| [#1553](https://github.com/GopeedLab/gopeed/issues/1553) | 跨平台 | 全局用户代理设置已保存，但新建下载仍被观察到使用内置值。 | 已有覆盖 | TestFetcher_UserAgentOnResolveAndResume 以本地 HTTP 验证配置值、任务覆盖及显式清空，首次请求和中断续传均通过；未复现原界面保存问题。 |
| [#1539](https://github.com/GopeedLab/gopeed/issues/1539) | Windows 10 | 2.0版添加磁力任务和删除确认时出现黑框，窗口圆角也不协调。 | 待复现 | 在不同显示缩放和明暗主题下对比两类弹窗的边缘与主窗口圆角。 |
| [#1486](https://github.com/GopeedLab/gopeed/issues/1486) | 移动端 Edge | 手机版2.0与 Edge 扩展联动失效。 | 范围外 | 报告仅涉及移动浏览器扩展调用，未提供桌面 Edge 或共用核心异常。 |
| [#1448](https://github.com/GopeedLab/gopeed/issues/1448) | Arch Linux | Firefox 扩展无法接管下载。 | 待复现 | 在 Arch Linux 对比不同 Firefox 版本和插件启用状态，保留 1556 的 ESR 环境。 |
| [#1446](https://github.com/GopeedLab/gopeed/issues/1446) | Windows | 1.9.3启用系统代理后仍无法下载安装扩展。 | 需补充 | 请区分扩展列表加载、包下载与本地安装哪个阶段失败，并说明新版是否同样受影响。 |
| [#1427](https://github.com/GopeedLab/gopeed/issues/1427) | Windows 10 | Chrome 151 偶发无法调用1.9.3客户端，重启系统后有时恢复。 | 合并跟踪 | 与1373跟踪 Chrome 接管链路，另记录开机后客户端已运行和未运行两种状态的差异。 |
| [#1388](https://github.com/GopeedLab/gopeed/issues/1388) | MagicOS 10 | 1.9.3在荣耀手机上无法申请文件权限，系统设置也没有对应选项。 | 范围外 | 属于手机系统权限声明与授权界面适配，未涉及桌面文件访问。 |
| [#1387](https://github.com/GopeedLab/gopeed/issues/1387) | Windows 10 | Edge 148 能唤起1.9.3客户端，但未显示创建任务窗口。 | 待复现 | 用户报告客户端已被唤起，需核对新建任务窗口的创建与前置状态，不能只检查浏览器接管。 |
| [#1382](https://github.com/GopeedLab/gopeed/issues/1382) | Windows | 用户报告多个检测工具对安装包发出告警。 | 单独评估 | 交维护者按发布安全流程处理，不在本轮判定告警性质。 |
| [#1376](https://github.com/GopeedLab/gopeed/issues/1376) | 跨平台 | 新建下载弹窗有时被其他窗口遮挡，用户希望自动前置或临时置顶。 | 需求候选 | 分别评估唤起时获取焦点与确认前持续置顶，避免后台批量建任务反复打断操作。 |
| [#1373](https://github.com/GopeedLab/gopeed/issues/1373) | 浏览器 | Chrome 148 搭配扩展1.1.4和客户端1.9.3无法拦截下载。 | 待复现 | 用同一小文件比较浏览器扩展是否触发、本地确认窗是否打开，按浏览器版本分组。 |
| [#1370](https://github.com/GopeedLab/gopeed/issues/1370) | Windows 11 | Brave 无法自动接管本地下载，改用远程服务后仍缺少确认弹窗。 | 合并跟踪 | 与1387对照相同客户端和扩展版本，分别核查本地唤起及远程投递是否应显示确认界面。 |
| [#1366](https://github.com/GopeedLab/gopeed/issues/1366) | 浏览器 | Firefox 右键另存图片时不论文件大小均会唤起客户端。 | 范围外 | 涉及浏览器扩展对另存操作和大小阈值的过滤，应由扩展侧对比已知与未知文件大小的行为。 |
| [#1361](https://github.com/GopeedLab/gopeed/issues/1361) | 浏览器 | 在官网下载时单次操作会触发两个下载任务。 | 需补充 | 需确认是客户端内出现两条记录还是浏览器与客户端各下载一次，并补充扩展开关状态。 |
| [#1345](https://github.com/GopeedLab/gopeed/issues/1345) | Ubuntu 25.10 | 托盘菜单点击无响应，同时启动后未自动继续任务。 | 待复现 | 先按桌面环境和托盘支持组件核对菜单回调，启动续传部分并入1342对照。 |
| [#1343](https://github.com/GopeedLab/gopeed/issues/1343) | 未说明 | 旧版删除已完成内容时连续报错，磁盘文件仍保留。 | 待复现 | 用本地已完成任务分别测试可写、被占用及已移走的文件，检查重复提示和任务记录是否一致。 |
| [#1338](https://github.com/GopeedLab/gopeed/issues/1338) | Windows | 安装目录含空格时登录启动项在系统中显示异常。 | 本版修复 | Windows 开机启动项对带空格的程序路径加引号，参数分开；仍识别旧记录。已测中文路径格式，未修改机器真实登录项。 |
| [#1325](https://github.com/GopeedLab/gopeed/issues/1325) | macOS 26.3.1 ARM64 | 运行较久后点击会弹出多个拼写和语言相关窗口。 | 待复现 | 1.9.3 重启后现象消失，需补充具体点击位置并对照多显示器环境下休眠唤醒前后的窗口数量。 |
| [#1287](https://github.com/GopeedLab/gopeed/issues/1287) | 未说明 | 选择下载目录后应用未记住该目录。 | 需补充 | 需说明修改的是默认设置还是单次任务目录，以及新建下一项或重启后何时恢复默认值。 |
| [#1284](https://github.com/GopeedLab/gopeed/issues/1284) | 服务端（Docker） | 通过反向代理进入容器版网页时界面空白。 | 范围外 | 仅报告代理部署入口异常，应由部署侧先比较直连界面与代理入口的静态资源加载情况。 |
| [#1246](https://github.com/GopeedLab/gopeed/issues/1246) | Linux（Flatpak） | 修改默认下载目录后界面立即恢复原目录且没有提示。 | 待复现 | 1.8.3 在 Nobara 43 和 CachyOS 均有报告，需对比沙箱内可写目录与外部目录的选择和保存结果。 |
| [#1179](https://github.com/GopeedLab/gopeed/issues/1179) | 浏览器（Edge） | 接管下载后文件名变为无意义的字母数字组合。 | 待复现 | 以桌面版 1.8.2 和扩展 1.1.1 为对照，比较浏览器建议名、响应文件名及手动新建任务的名称。 |
| [#1177](https://github.com/GopeedLab/gopeed/issues/1177) | 未说明 | 完全退出再启动后下载目录和 HTTP 用户代理设置同时丢失。 | 待复现 | 同时保存非默认目录和测试用用户代理，分别核对关闭设置页、退出进程及重新启动后的值。 |
| [#1163](https://github.com/GopeedLab/gopeed/issues/1163) | Windows 10 | 本地构建在链接阶段失败，包管理器安装后也无法正常使用。 | 单独评估 | 源码构建存在工具链符号冲突，需与发行包启动问题分开，后者尚缺安装版本及图形界面具体表现。 |
| [#1159](https://github.com/GopeedLab/gopeed/issues/1159) | 未说明 | 开始下载时窗口偶尔不自动显示，需要从任务栏手动打开。 | 需补充 | 需确认期望弹出的是创建确认页还是进度窗，并提供触发来源及当时的最小化状态。 |
| [#1145](https://github.com/GopeedLab/gopeed/issues/1145) | Arch Linux | 使用 AUR 包设置下载位置时无法打开目录选择器。 | 使用说明 | 报告显示文件选择组件缺少 Zenity，先核对该发行包是否声明并提供此桌面依赖。 |
| [#1129](https://github.com/GopeedLab/gopeed/issues/1129) | 服务端（Docker） | 网页界面找不到已完成及做种任务，也看不到多文件任务的逐文件进度。 | 单独评估 | 先确认服务端任务状态与网页列表筛选是否一致，再单独评估逐文件进度展示。 |
| [#1080](https://github.com/GopeedLab/gopeed/issues/1080) | Linux（KDE） | Wayland 会话下的客户端标题栏与 KDE 桌面风格不一致。 | 待复现 | 对照 KDE 的 Wayland 和 X11 会话检查标题栏装饰及窗口按钮布局。 |
| [#1065](https://github.com/GopeedLab/gopeed/issues/1065) | Windows 11（Chrome） | 扩展接管下载后直接保存到默认目录，无法再确认路径。 | 待复现 | 以扩展 1.0.3 为基线，对比浏览器接管与手动新建时是否弹出目录选择窗口。 |
| [#1056](https://github.com/GopeedLab/gopeed/issues/1056) | 浏览器 | 启用下载扩展后多个 Chromium 系浏览器的页面兼容性测试结果异常。 | 范围外 | 报告对照指向扩展 1.0.3 的启停差异，应由浏览器扩展项目核查。 |
| [#1041](https://github.com/GopeedLab/gopeed/issues/1041) | 未说明 | 安装扩展时出现错误，无法判断失败环节。 | 需补充 | 需说明是浏览器扩展还是内置扩展，并补充版本、安装来源类型及错误类别。 |
| [#1012](https://github.com/GopeedLab/gopeed/issues/1012) | macOS | 内置更新器未能安装新版本，转而打开发布页。 | 待复现 | 从 1.6.11 升至 1.7.0 时报告更新器资源缺失，需核对旧安装包内资源及回退路径。 |
| [#1004](https://github.com/GopeedLab/gopeed/issues/1004) | 未说明 | 希望任务完成后清除残留的下载速度显示。 | 使用说明 | tasks_controller.dart 仅汇总运行任务的下载速度；完成记录仍保留平均速度，做种上行单独计算。 |
| [#989](https://github.com/GopeedLab/gopeed/issues/989) | HarmonyOS 4.2 | 手机浏览器无法将 Gopeed 选为外部下载应用，也无法唤起客户端。 | 范围外 | 涉及移动浏览器扩展安装及外部应用注册，不属于桌面接管流程。 |
| [#980](https://github.com/GopeedLab/gopeed/issues/980) | 桌面端（系统未说明） | 希望提供下载完成通知、移除无操作图标并了解俄语翻译参与方式。 | 需补充 | ui/flutter/test/app/application/app_notification_controller_test.dart 有通知控制器测试，仍需确认系统及图标位置，俄语翻译可从 ui/flutter/lib/l10n 核对缺项。 |
| [#929](https://github.com/GopeedLab/gopeed/issues/929) | Windows | 系统防护软件对 1.6.9 发布包发出告警。 | 单独评估 | 交维护者按发布安全流程处理，不据此判定是否误报。 |
| [#891](https://github.com/GopeedLab/gopeed/issues/891) | 未说明 | 百度网盘下载时出现中文乱码。 | 需补充 | 请说明乱码位于任务名、落盘文件名还是文件内容，并提供版本和脱敏字符示例。 |
| [#779](https://github.com/GopeedLab/gopeed/issues/779) | Arch Linux、Firefox | 切换界面语言后跳转的扩展商店仍显示中文。 | 待复现 | 在 1.6.0 报告条件下对照应用语言与浏览器语言，区分入口固定语言和商店默认语言。 |
| [#762](https://github.com/GopeedLab/gopeed/issues/762) | 浏览器 | 浏览器启动后的首次下载未被接管。 | 需补充 | 请补浏览器及扩展版本、桌面端是否预先启动，以及第二次下载能否正常接管。 |
| [#572](https://github.com/GopeedLab/gopeed/issues/572) | Fedora 40 Silverblue | 指定隐藏启动后仍会显示主窗口。 | 待复现 | 以 1.5.7 为对照，分别检查首次启动和已有实例时窗口是否显示及托盘是否可用。 |
| [#570](https://github.com/GopeedLab/gopeed/issues/570) | Fedora 40 Silverblue Flatpak | 完成列表的目录按钮需双击且打开的是文件本身。 | 待复现 | 在 1.5.7 Flatpak 场景分别核对单击响应和文件管理器定位行为，并与普通安装包比较。 |
| [#546](https://github.com/GopeedLab/gopeed/issues/546) | Arch Linux、Manjaro | 无法设置下载目录。 | 需补充 | 请注明安装包类型、桌面环境，以及目录选择器无法打开还是选择后未保存。 |
| [#523](https://github.com/GopeedLab/gopeed/issues/523) | macOS 14.4.1 | 代理端口填入1080后再次查看只剩108。 | 待复现 | 按1.5.6的操作分别在输入后立即返回和先移开焦点再返回，比较保存值与回填值。 |
| [#510](https://github.com/GopeedLab/gopeed/issues/510) | Windows 11 | 关闭高级设置中的接口开关并完全退出后，普通启动持续白屏。 | 待复现 | 1.5.6在23H2上报告启动权限影响表现，需用普通权限对照开关前后的配置读取与首屏状态。 |
| [#411](https://github.com/GopeedLab/gopeed/issues/411) | openSUSE Tumbleweed | 启动AppImage后窗口没有显示界面内容。 | 待复现 | 1.5.5报告环境为KDE Plasma 6.0.2与Wayland，需用相同包在不同显示会话下对照首帧渲染。 |
| [#403](https://github.com/GopeedLab/gopeed/issues/403) | CasaOS | 设置外接机械盘作为下载目录后，完成文件未出现在目标位置。 | 范围外 | 属于玩客云部署与外接盘路径映射问题，先核对服务实际可见目录和宿主机挂载位置。 |
| [#400](https://github.com/GopeedLab/gopeed/issues/400) | macOS 13.3.1 | 安装后打开应用界面无响应，重装后仍然如此。 | 待复现 | 针对1.5.5磁盘映像安装场景，需区分无窗口、首屏空白和窗口可见但不响应点击。 |
| [#396](https://github.com/GopeedLab/gopeed/issues/396) | macOS 13.4 | 任务列表未显示正在下载的项目。 | 需补充 | 请确认1.5.5上是否仍有传输速度、当前列表筛选条件以及重新打开窗口后任务是否可见。 |
| [#382](https://github.com/GopeedLab/gopeed/issues/382) | Manjaro Linux 23.1.3 | AppImage内置运行库与系统ICU要求不匹配，导致应用无法启动。 | 待复现 | 1.5.5内置C++运行库支持的符号版本低于系统ICU 74所需版本，需在同类系统核对当前包的依赖兼容性。 |
| [#305](https://github.com/GopeedLab/gopeed/issues/305) | macOS 14.2 | 应用图标异常出现在屏幕左上角系统菜单位置。 | 需补充 | 请说明1.5.4中出现于启动、切换全屏还是恢复窗口时，并补充显示器布局和缩放状态。 |
| [#92](https://github.com/GopeedLab/gopeed/issues/92) | Windows 11 | 非Unicode文件名显示为乱码。 | 待复现 | 1.2.3未说明文件名来源，需用已知编码的本地样本区分响应文件名、种子元数据、界面显示与磁盘实际名称。 |

## P3

| 上游 | 平台 / 范围 | 问题 | 结论 | 复核依据或下一步 |
|---|---|---|---|---|
| [#1864](https://github.com/GopeedLab/gopeed/issues/1864) | 跨平台 | 只在指定时段自动下载，其他时间仍可添加链接。 | 需求候选 | 与 446 的换链需求分开；要区分跨夜时段、手动暂停及重启后的任务状态。 |
| [#1854](https://github.com/GopeedLab/gopeed/issues/1854) | Web | 网页部署希望使用无头 WebView 解析插件。 | 范围外 | 需要独立浏览器运行时及服务端生命周期管理，并非桌面嵌入式 WebView 的简单开关。 |
| [#1853](https://github.com/GopeedLab/gopeed/issues/1853) | 跨平台 | 希望在文件名附近列出多种内容摘要。 | 需求候选 | 任务创建时的校验输入与完成后生成并展示摘要是两件事；后者需评估额外读盘成本。 |
| [#1806](https://github.com/GopeedLab/gopeed/issues/1806) | Linux | 希望 AppImage 内嵌更新元数据并附增量索引。 | 合并跟踪 | 与 1445 共用打包需求；需验证外部管理器的版本发现与双架构命名。 |
| [#1798](https://github.com/GopeedLab/gopeed/issues/1798) | 命令行 | 希望本地客户端能等到任务结束并返回结构化结果。 | 需求候选 | 区分单次任务退出码、批量结果和已有 MCP 调用，避免长期轮询。 |
| [#1797](https://github.com/GopeedLab/gopeed/issues/1797) | HTTP、BT | 希望限制下载及做种上传带宽。 | 需求候选 | 并发任务数不等于速率上限；需分别评估协议限速与全局公平分配，关联 1234。 |
| [#1790](https://github.com/GopeedLab/gopeed/issues/1790) | 桌面端 | 希望扩展可注册侧栏入口和内置页面。 | 需求候选 | 现有解析扩展不负责页面导航；需设计页面生命周期与权限边界。 |
| [#1776](https://github.com/GopeedLab/gopeed/issues/1776) | iOS | 希望内置浏览器直接创建下载。 | 范围外 | 仅涉及 iOS 浏览器与移动端链接交接。 |
| [#1771](https://github.com/GopeedLab/gopeed/issues/1771) | 桌面端 | 希望有直接退出程序的入口。 | 使用说明 | app_platform_controller.dart 已有托盘退出菜单；若指主窗口关闭行为，需明确系统与预期位置。 |
| [#1732](https://github.com/GopeedLab/gopeed/issues/1732) | HTTP | 手动指定字节区间仍下载完整文件。 | 使用说明 | 下载核心自行生成 Range 以分段和续传，单连接不等于区间导出；部分文件另存需独立语义。 |
| [#1719](https://github.com/GopeedLab/gopeed/issues/1719) | MCP | 希望客户端订阅下载完成结果而非持续查询。 | 需求候选 | 与 1798 共用完成语义，需明确断线后补发、取消和多任务订阅。 |
| [#1714](https://github.com/GopeedLab/gopeed/issues/1714) | 桌面端 | 希望 REST 服务随应用一同退出。 | 待复现 | 先区分关闭窗口到托盘与实际退出，记录进程生命周期及服务停止时点。 |
| [#1694](https://github.com/GopeedLab/gopeed/issues/1694) | 桌面端 | 希望完成任务或最小化时释放内存并减少后台活动。 | 需求候选 | 关联 1857，先区分运行时保留内存、活动种子及窗口常驻资源。 |
| [#1678](https://github.com/GopeedLab/gopeed/issues/1678) | 桌面端 | 新建下载后按开关自动弹出独立实时进度窗。 | 已有覆盖 | download_progress_window_controller_test.dart 已区分主窗口和浏览器创建任务；Linux 不自动开窗。 |
| [#1662](https://github.com/GopeedLab/gopeed/issues/1662) | 桌面端 | 希望复制已完成文件的分享或下载地址。 | 需求候选 | 需区分原始来源与本地分享链接，明确临时地址有效期及可见范围。 |
| [#1653](https://github.com/GopeedLab/gopeed/issues/1653) | 桌面端 | 希望选择更新渠道并支持启动时最小化。 | 需求候选 | 关联 1299；隐藏启动已有入口，发行渠道仍须与当前包格式及本仓库更新源匹配。 |
| [#1629](https://github.com/GopeedLab/gopeed/issues/1629) | Windows 便携版 | 希望移动便携目录后仍可相对定位下载位置。 | 需求候选 | 关联 884；配置存储和任务绝对路径迁移需分开，不能无提示重定向已有任务。 |
| [#1623](https://github.com/GopeedLab/gopeed/issues/1623) | 桌面端 | 希望发布下载直接使用原地址而非固定镜像。 | 已有覆盖 | 本仓库 app_update_client.dart 从本仓库的 GitHub Release 查询更新，用户下载任务的镜像配置另计。 |
| [#1613](https://github.com/GopeedLab/gopeed/issues/1613) | BT、服务端 | 希望把种子和磁力任务交给外部下载服务。 | 需求候选 | 与 1537 合并评估路径映射、暂停、删除与进度同步，避免同时由两套引擎写入。 |
| [#1585](https://github.com/GopeedLab/gopeed/issues/1585) | 跨平台 | 希望未完成任务使用独立目录及文件后缀。 | 需求候选 | 与 408、870 一并评估跨卷移动、恢复记录、磁盘不足及完成改名。 |
| [#1577](https://github.com/GopeedLab/gopeed/issues/1577) | 跨平台 | 希望从任务中重命名文件并保持记录关联。 | 需求候选 | 先区分普通文件和多文件种子，再处理同名冲突与进行中任务的状态同步。 |
| [#1567](https://github.com/GopeedLab/gopeed/issues/1567) | HTTP | 希望按实测速度动态增减连接数。 | 需求候选 | 已有接力机制和九场景基准；缺少动态扩缩优于现行方案的对照数据，暂不改变并发策略。 |
| [#1562](https://github.com/GopeedLab/gopeed/issues/1562) | 未说明 | 仅填写下载标题，没有问题描述。 | 需补充 | 请明确目标、操作步骤、预期与实际表现。 |
| [#1558](https://github.com/GopeedLab/gopeed/issues/1558) | 跨平台 | 希望设置页有保存和取消而非立即生效。 | 需求候选 | 需区分即时预览与持久化，明确离页、取消及跨窗口冲突的行为。 |
| [#1557](https://github.com/GopeedLab/gopeed/issues/1557) | Firefox 移动端 | 希望集成移动浏览器接管下载。 | 范围外 | 需要浏览器扩展和移动系统共同支持，不属于三端桌面包。 |
| [#1554](https://github.com/GopeedLab/gopeed/issues/1554) | 跨平台 | 用户询问下载是否先写缓存再完整写盘一次。 | 使用说明 | internal/protocol/http/fetcher.go 中普通分块按偏移写入目标文件，预取部分可能另行复制，不能一概按两倍写入量计算。 |
| [#1552](https://github.com/GopeedLab/gopeed/issues/1552) | 跨平台 | 希望按域名持久保存多组请求头并允许单个任务覆盖。 | 需求候选 | 需明确精确域名、通配子域和任务手填值的匹配顺序及跨域跳转行为。 |
| [#1548](https://github.com/GopeedLab/gopeed/issues/1548) | 跨平台 | 希望批量粘贴磁力链接、拖入多个种子并自行管理订阅源。 | 需求候选 | ui/flutter/lib/l10n/app_zh.arb 已有添加订阅的文案，需另验增删入口并分别评估两种批量导入方式。 |
| [#1540](https://github.com/GopeedLab/gopeed/issues/1540) | HarmonyOS | 用户咨询是否计划开发原生鸿蒙客户端。 | 范围外 | 涉及独立系统适配和发布计划，不属于本轮桌面端或共用核心回归。 |
| [#1537](https://github.com/GopeedLab/gopeed/issues/1537) | 服务端 | 用户分享了在威联通设备上对接外部种子软件的接口改动。 | 范围外 | 属于自改服务端的第三方接口集成，未报告上游桌面或共用下载异常。 |
| [#1513](https://github.com/GopeedLab/gopeed/issues/1513) | 跨平台 | 希望按目标地区自动决定是否使用代理并保留强制全局选项。 | 需求候选 | 需先约定地区判断依据、无法分类时的默认行为和手动覆盖优先级。 |
| [#1501](https://github.com/GopeedLab/gopeed/issues/1501) | 浏览器 | 用户询问如何关闭浏览器中的通知。 | 需补充 | 需先确认通知来自网页、浏览器扩展还是桌面客户端，三者的关闭入口不同。 |
| [#1468](https://github.com/GopeedLab/gopeed/issues/1468) | 跨平台 | 希望多行输入时逐条调用扩展解析普通链接和自定义协议。 | 需求候选 | 用本地示例扩展比较单条与混合多行输入，明确单行解析失败时其余任务是否继续。 |
| [#1447](https://github.com/GopeedLab/gopeed/issues/1447) | Rocky Linux、Fedora | 希望为红帽系发行版提供原生 RPM 安装包。 | 已有覆盖 | v2.0.1 已发布 Linux amd64 和 arm64 的 RPM；本次未在两种发行版实机安装。 |
| [#1445](https://github.com/GopeedLab/gopeed/issues/1445) | Linux | 希望 AppImage 内嵌更新信息并发布增量更新索引。 | 需求候选 | 需评估构建时写入更新元数据及随版本同步发布索引的可行性，兼顾外部更新工具识别。 |
| [#1421](https://github.com/GopeedLab/gopeed/issues/1421) | 移动端 | 希望系统外部下载器列表能让 Firefox 和 Vivaldi 选择 Gopeed。 | 范围外 | 诉求是移动系统的应用意图注册，与桌面浏览器扩展接管属于不同入口。 |
| [#1415](https://github.com/GopeedLab/gopeed/issues/1415) | iOS | 希望退出前台后下载仍能持续至完成。 | 范围外 | 涉及 iOS 后台执行和应用生命周期限制，不属于桌面任务调度。 |
| [#1392](https://github.com/GopeedLab/gopeed/issues/1392) | 跨平台 | 希望浏览器扩展远程控制桌面客户端，并同时保留本地和网页操作。 | 需求候选 | 需明确远程仅投递任务还是也要管理队列，并评估两端任务状态同步方式。 |
| [#1391](https://github.com/GopeedLab/gopeed/issues/1391) | 跨平台 | 用户质疑两个视频扩展的兼容性，并咨询目录安装与网页版安装方式。 | 单独评估 | 站点解析问题交对应扩展维护者，客户端另行梳理本地目录导入与网页端安装入口的差别。 |
| [#1389](https://github.com/GopeedLab/gopeed/issues/1389) | 跨平台 | 报告人请求提供私下提交安全问题的渠道。 | 单独评估 | 交维护者私下处理披露联络，不在公开初审中收集或分析细节。 |
| [#1378](https://github.com/GopeedLab/gopeed/issues/1378) | 跨平台 | 希望增加两代 Gnutella 网络的下载支持。 | 需求候选 | 属于新增协议适配，需分别评估两代网络的节点发现、传输和持续维护成本。 |
| [#1375](https://github.com/GopeedLab/gopeed/issues/1375) | 跨平台 | 希望通过下载限速为其他设备预留带宽。 | 需求候选 | 按多任务共享总速率上限评估，明确带宽单位以及并发任务间的额度分配。 |
| [#1374](https://github.com/GopeedLab/gopeed/issues/1374) | 未说明 | 功能请求未用文字描述预期能力。 | 需补充 | 正文只有外部引用占位，请补充目标平台、使用场景和希望新增的操作。 |
| [#1371](https://github.com/GopeedLab/gopeed/issues/1371) | 跨平台 | 希望在全局直连时从预存代理列表为单个任务选择代理。 | 需求候选 | 需区分继承全局、明确直连与指定代理，并定义暂停恢复后是否沿用任务选择。 |
| [#1368](https://github.com/GopeedLab/gopeed/issues/1368) | Windows ARM64 | 已有 ARM64 安装包但系统包管理器未匹配到对应架构。 | 需求候选 | 请发布维护者核对 winget 清单是否仅列出 x64，并评估同步 ARM64 安装项。 |
| [#1364](https://github.com/GopeedLab/gopeed/issues/1364) | 跨平台 | 用户希望公布签名证书指纹以便核验发布包。 | 单独评估 | 交维护者评估发布核验信息的公开方式和更新安排。 |
| [#1363](https://github.com/GopeedLab/gopeed/issues/1363) | 未说明 | 希望在全部下载完成后自动退出以节省电量。 | 需求候选 | 需定义暂停、失败和仍在做种的任务是否阻止自动退出，并区分退出进程与最小化到托盘。 |
| [#1348](https://github.com/GopeedLab/gopeed/issues/1348) | 浏览器 | 希望在网页视频旁提供资源识别浮窗或右键保存入口。 | 范围外 | 涉及浏览器页面元素识别和扩展界面，非桌面下载核心能力，建议转浏览器扩展规划。 |
| [#1340](https://github.com/GopeedLab/gopeed/issues/1340) | 跨平台 | 希望任务完成时可按设置单独弹窗提醒。 | 需求候选 | ui/flutter/test/features/tasks/application/download_progress_window_controller_test.dart 区分捕获任务与主界面任务，需另评估仅在完成时弹窗的开关。 |
| [#1329](https://github.com/GopeedLab/gopeed/issues/1329) | 浏览器及桌面端 | Chrome 连续发送下载请求时首个确认页可能挡住后续请求。 | 需求候选 | 用三个不同的本地任务依次触发确认，核对确认和取消首项后能否按顺序处理余项。 |
| [#1320](https://github.com/GopeedLab/gopeed/issues/1320) | 跨平台（Android 反馈） | 希望通过统一的站点认证管理缓解订阅和更新时的访问限流。 | 单独评估 | 涉及多个网络模块的认证管理，交维护者独立评估产品范围与安全要求。 |
| [#1313](https://github.com/GopeedLab/gopeed/issues/1313) | 跨平台 | 希望将尚未启动的任务与暂停及下载中的任务分开管理。 | 需补充 | 需确认期望的是创建后等待手动启动，还是并发名额释放后自动开始。 |
| [#1305](https://github.com/GopeedLab/gopeed/issues/1305) | macOS、Linux | 建议通过 Homebrew 分发应用以便安装和升级。 | 合并跟踪 | 与 462、415 统一评估 Homebrew 包维护和版本同步，先区分命令行与图形包。 |
| [#1299](https://github.com/GopeedLab/gopeed/issues/1299) | Windows | 希望启动时隐藏主窗口并驻留托盘。 | 已有覆盖 | ui/flutter/lib/main.dart 处理隐藏启动，ui/flutter/test/core/window/app_window_bootstrap_test.dart 覆盖 Windows 隐藏启动时不恢复最大化窗口。 |
| [#1298](https://github.com/GopeedLab/gopeed/issues/1298) | 跨平台 | 希望提供专门下载 Docker 镜像的插件。 | 范围外 | 请求面向镜像仓库的独立插件，不涉及现有桌面下载流程回归。 |
| [#1282](https://github.com/GopeedLab/gopeed/issues/1282) | 跨平台及移动端 | 希望磁力任务能边下边播，并反映手机更新提示期间切后台后下载重来。 | 单独评估 | 将 BT 顺序取片和播放需求与移动端续传分开，后者需确认任务协议及返回前后已下载字节数。 |
| [#1278](https://github.com/GopeedLab/gopeed/issues/1278) | Android | 希望移动版 Edge 扩展可直接调用 Gopeed 下载。 | 范围外 | 涉及 Android 浏览器扩展与应用间唤起机制，不属于桌面浏览器集成。 |
| [#1266](https://github.com/GopeedLab/gopeed/issues/1266) | 未说明 | 希望无任务一段时间后自动退出并能从常驻通知关闭应用。 | 需求候选 | 需明确通知所属系统，并定义暂停、排队和做种任务是否阻止空闲计时。 |
| [#1264](https://github.com/GopeedLab/gopeed/issues/1264) | Android | 希望安卓端提供自适应和单色应用图标。 | 范围外 | 仅涉及 Android 启动器图标资源，桌面和 Go 核心不受影响。 |
| [#1253](https://github.com/GopeedLab/gopeed/issues/1253) | 未说明 | 脱敏后没有可用于判断问题的标题或正文。 | 需补充 | 请维护者确认分类并补充可公开的平台、版本和现象摘要。 |
| [#1234](https://github.com/GopeedLab/gopeed/issues/1234) | 跨平台 | 希望同时限制上传和下载速度以保留可用带宽。 | 需求候选 | 需分别明确 BT 做种上传和多协议下载的总带宽上限及单位。 |
| [#1207](https://github.com/GopeedLab/gopeed/issues/1207) | Android | 希望提供 Java 或 Kotlin 接入文档以说明主界面回调参数。 | 范围外 | 咨询针对 Android 原生入口回调，应由移动端集成文档说明参数含义。 |
| [#1196](https://github.com/GopeedLab/gopeed/issues/1196) | 跨平台 | 希望同时设置全局下载上限和各任务的速度或优先级。 | 合并跟踪 | 并入 1234 的带宽管理需求，保留单任务配额与多任务优先级分配两个独立验收点。 |
| [#1182](https://github.com/GopeedLab/gopeed/issues/1182) | 跨平台 | 咨询是否支持下载 M3U8 并自动合并为 MP4。 | 单独评估 | internal/protocol/hls/fetcher_test.go 有播放列表和 TS 分片下载用例，不能据此认定已支持自动封装为 MP4。 |
| [#1168](https://github.com/GopeedLab/gopeed/issues/1168) | Windows | 希望打开下载目录时也能使用系统选定的第三方文件管理器。 | 需求候选 | 分别评估打开目录与打开并选中文件两种操作，后者需考虑第三方管理器不支持定位的情形。 |
| [#1151](https://github.com/GopeedLab/gopeed/issues/1151) | macOS | 希望应用图标能适配系统深色外观。 | 需求候选 | 需明确目标系统版本和图标显示位置，分别检查程序坞与应用列表中的外观切换。 |
| [#1148](https://github.com/GopeedLab/gopeed/issues/1148) | 浏览器及桌面端 | 希望关闭接管确认后仍能在独立窗口查看进度并在完成后打开文件或目录。 | 已有覆盖 | ui/flutter/test/features/tasks/application/download_progress_window_controller_test.dart 覆盖捕获任务开窗，同级上层的 presentation/download_progress_window_page_test.dart 覆盖完成操作，Linux 不自动开窗。 |
| [#1131](https://github.com/GopeedLab/gopeed/issues/1131) | 跨平台 | 希望支持生成 BT 第一版、第二版及混合格式的种子文件。 | 需求候选 | 需分别定义三种格式的生成和互操作验收，不能用已有种子解析能力代替制作能力。 |
| [#1118](https://github.com/GopeedLab/gopeed/issues/1118) | 跨平台 | 希望增加多个第三方文件托管服务的下载支持。 | 范围外 | 属于特定服务的解析与适配需求，宜按服务拆分交扩展维护方评估。 |
| [#1114](https://github.com/GopeedLab/gopeed/issues/1114) | 跨平台 | 希望点击主界面菜单图标可在图标模式和完整侧栏之间切换。 | 需求候选 | 需明确窄窗口下的默认状态及收起后各导航图标的文字提示。 |
| [#1112](https://github.com/GopeedLab/gopeed/issues/1112) | iOS | 希望 BT 任务在后台继续运行并在锁屏显示实时进度。 | 范围外 | 涉及 iOS 后台执行和实时活动展示，由移动端结合 1195 评估任务活跃及空闲时的行为。 |
| [#1090](https://github.com/GopeedLab/gopeed/issues/1090) | 跨平台 | 希望链接过期后能换源续传，并以更细单位显示大文件进度。 | 单独评估 | ui/flutter/test/widget_test.dart 覆盖暂停或失败的 HTTP 任务换链入口，仍需验证保留进度并另评估末段字节显示精度。 |
| [#1082](https://github.com/GopeedLab/gopeed/issues/1082) | 未说明 | 希望迁入其他下载器已完成的 BT 文件并继续做种。 | 需求候选 | 需确认能否用原种子匹配现有目录并在完整校验后仅启动做种。 |
| [#1081](https://github.com/GopeedLab/gopeed/issues/1081) | 跨平台 | 希望查看单个 BT 任务的累计上传下载比。 | 已有覆盖 | ui/flutter/lib/features/tasks/presentation/widgets/task_statistics/task_statistics_tab.dart 在统计页以两位小数展示分享率。 |
| [#1076](https://github.com/GopeedLab/gopeed/issues/1076) | Android | 希望无线局域网下自动下载而切入移动网络后自动暂停。 | 范围外 | 涉及安卓网络状态监听及移动流量策略，不属于桌面调度。 |
| [#1071](https://github.com/GopeedLab/gopeed/issues/1071) | Windows 11 | 希望每次新建下载和删除任务时都要求确认。 | 需求候选 | 需区分浏览器接管、手动新建及删除三种入口，明确是否允许覆盖已记住的选择。 |
| [#1070](https://github.com/GopeedLab/gopeed/issues/1070) | Windows 11 | 希望能隐藏托盘图标或在关闭窗口时直接退出。 | 需求候选 | 隐藏托盘与关闭即退出应分别定义，尤其要明确有活动任务时的退出行为。 |
| [#1066](https://github.com/GopeedLab/gopeed/issues/1066) | 未说明 | 希望视频下载过程中可以提前播放。 | 需求候选 | 需明确目标是普通文件还是 BT 视频，并评估播放器拖动时所需的数据读取顺序。 |
| [#1062](https://github.com/GopeedLab/gopeed/issues/1062) | iOS | 咨询如何通过接口向 iOS 客户端发送下载任务。 | 范围外 | 问题仅涉及移动端接收任务的入口及应用运行条件，转 iOS 支持渠道。 |
| [#1055](https://github.com/GopeedLab/gopeed/issues/1055) | 跨平台 | 咨询如何让批量链接逐条经插件解析并保留各自的目录树。 | 使用说明 | 可从 ui/flutter/lib/features/tasks/presentation/pages/create_task_window_page.dart 的非直接下载分支追踪多来源解析及结果展示。 |
| [#1049](https://github.com/GopeedLab/gopeed/issues/1049) | Android TV | 电视移植版下载缓慢，希望增加边下载边播放能力。 | 合并跟踪 | 共用播放需求并入 1066，移植版吞吐问题需另给出设备和协议对照。 |
| [#1043](https://github.com/GopeedLab/gopeed/issues/1043) | 跨平台 | 希望在任务面板中搜索指定任务。 | 已有覆盖 | ui/flutter/test/widget_test.dart 已检查任务搜索框在不同窗口宽度下的显示与布局。 |
| [#1028](https://github.com/GopeedLab/gopeed/issues/1028) | iOS | 报告后台下载依赖定位开启，希望获得定位权限支持。 | 范围外 | 涉及 iOS 定位授权及后台执行规则，需移动端单独判断。 |
| [#1027](https://github.com/GopeedLab/gopeed/issues/1027) | 未说明 | 希望增加 OneDrive 下载解析插件。 | 范围外 | 属于第三方网盘解析适配，未指出共用下载核心异常。 |
| [#1015](https://github.com/GopeedLab/gopeed/issues/1015) | 跨平台 | 希望直接在任务界面查看各任务的上传速度。 | 已有覆盖 | ui/flutter/lib/features/tasks/presentation/widgets/task_card/task_card_parts.dart 已为上传中的任务提供上行速率字段和图标。 |
| [#1005](https://github.com/GopeedLab/gopeed/issues/1005) | 跨平台 | 希望新建任务时记住上次选择的下载路径。 | 已有覆盖 | ui/flutter/lib/features/tasks/presentation/pages/create_task_window_page.dart 已提供记住上次下载目录的复选框。 |
| [#1003](https://github.com/GopeedLab/gopeed/issues/1003) | 跨平台 | 希望按剩余字节和当前速度估算下载剩余时间。 | 已有覆盖 | ui/flutter/lib/features/tasks/domain/task_record.dart 已计算剩余秒数，任务详情由 task_info_summary.dart 展示。 |
| [#994](https://github.com/GopeedLab/gopeed/issues/994) | 跨平台 | 希望按数字范围展开通配符并批量新建下载。 | 需求候选 | 需定义起止值、前导零及展开数量上限，并允许提交前预览生成列表。 |
| [#990](https://github.com/GopeedLab/gopeed/issues/990) | 跨平台 | 不清楚新建任务中的直接下载选项有何作用。 | 使用说明 | ui/flutter/lib/features/tasks/presentation/pages/create_task_window_page.dart 显示勾选后直接提交任务，不勾选则先打开解析结果对话框。 |
| [#974](https://github.com/GopeedLab/gopeed/issues/974) | iOS | 希望应用退至后台后继续下载。 | 范围外 | 需由 iOS 端评估系统允许的后台传输方式，桌面常驻机制不适用。 |
| [#954](https://github.com/GopeedLab/gopeed/issues/954) | iOS | 希望增加锁屏和后台持续下载的选项。 | 合并跟踪 | 并入移动端 974，另保留锁屏后系统挂起这一验收场景。 |
| [#950](https://github.com/GopeedLab/gopeed/issues/950) | 未说明 | 希望为需要认证的站点输入并记住下载凭据。 | 单独评估 | 涉及凭据管理，交维护者单独评估需求范围。 |
| [#947](https://github.com/GopeedLab/gopeed/issues/947) | Android | 希望通过 F-Droid 分发应用。 | 范围外 | 属于安卓软件仓库收录及发布流程，不涉及桌面包和核心下载行为。 |
| [#946](https://github.com/GopeedLab/gopeed/issues/946) | 桌面端（系统未说明） | 希望静默启动后也能隐藏托盘图标。 | 合并跟踪 | 并入 1070 的托盘可见性选项，补充隐藏后如何重新打开主窗口的需求。 |
| [#944](https://github.com/GopeedLab/gopeed/issues/944) | 未说明 | 希望限制下载速度以便为其他应用预留带宽。 | 需求候选 | 需明确是全局带宽上限还是单任务限速，并约定多任务并发时如何分配额度。 |
| [#938](https://github.com/GopeedLab/gopeed/issues/938) | macOS | 建议为桌面应用启用系统应用沙盒。 | 单独评估 | 属于平台安全策略变更，交维护者单独评估。 |
| [#926](https://github.com/GopeedLab/gopeed/issues/926) | 跨平台 | 希望下载前添加文件备注并写入目标目录的描述文件。 | 需求候选 | 需明确 descript.ion 的编码、同名条目更新规则及并发保存时如何保留已有备注。 |
| [#925](https://github.com/GopeedLab/gopeed/issues/925) | 跨平台 | 希望在项目说明中展示设置页截图，方便安装前了解可配置项。 | 需求候选 | 可在桌面设置布局稳定后补充使用默认示例配置的截图，并标注对应版本。 |
| [#897](https://github.com/GopeedLab/gopeed/issues/897) | Windows | 命令行版未采用终端中的代理设置，询问是否有显式代理选项。 | 使用说明 | cmd/gopeed/flags.go 提供上游代理选项，cmd/gopeed/ext_test.go 有显式代理下载测试，环境变量继承需另核实。 |
| [#879](https://github.com/GopeedLab/gopeed/issues/879) | 未说明 | 希望能设置下载速度上限。 | 需求候选 | 需区分全局共享带宽和单任务限速，并明确是否同时约束 HTTP 与 BT。 |
| [#870](https://github.com/GopeedLab/gopeed/issues/870) | Windows | 希望从文件名识别重启后尚未完成的下载。 | 需求候选 | 评估临时后缀在异常退出、恢复下载和完成重命名时的处理方式。 |
| [#864](https://github.com/GopeedLab/gopeed/issues/864) | 移动端 | 希望手机端提供彻底退出入口或返回时确认退出。 | 范围外 | 涉及手机返回键交互及后台任务生命周期，不属于桌面窗口关闭行为。 |
| [#859](https://github.com/GopeedLab/gopeed/issues/859) | 跨平台 | 希望按规则限制只下载不贡献的 BT 节点。 | 需求候选 | 可先明确节点判定依据、规则更新方式及是否由插件承担筛选。 |
| [#830](https://github.com/GopeedLab/gopeed/issues/830) | Armbian 24.8.0 | 希望更改记录文件的存储位置或关闭输出以减少闪存写入。 | 需求候选 | 1.6.3 开发板场景需区分运行记录和任务数据库，避免迁往内存盘时丢失持久状态。 |
| [#811](https://github.com/GopeedLab/gopeed/issues/811) | 浏览器 | 希望自动发现网页媒体并通过鼠标菜单直接发起下载。 | 范围外 | 媒体发现和页面点击接管属于浏览器扩展交互，应由扩展项目评估。 |
| [#810](https://github.com/GopeedLab/gopeed/issues/810) | Linux 服务端 | 希望媒体管理应用能将种子任务直接交给 Gopeed。 | 需求候选 | 报告称 1.6.1 容器内手动下载正常，集成需明确投递、进度查询和完成回报接口。 |
| [#799](https://github.com/GopeedLab/gopeed/issues/799) | Windows 11 24H2 | 希望下载完成时弹窗或发送系统通知。 | 合并跟踪 | 与 571 一并评估，保留 1.6.1 用户可接受原生通知而非独立窗口的偏好。 |
| [#796](https://github.com/GopeedLab/gopeed/issues/796) | 未说明 | 希望从文本文件或按正则表达式批量生成下载任务。 | 需求候选 | 需明确正则用于提取已有文本中的链接还是展开地址模板，并定义重复项处理。 |
| [#794](https://github.com/GopeedLab/gopeed/issues/794) | 浏览器与桌面端 | 浏览器连续投递多个下载时希望在单个列表中勾选任务。 | 需求候选 | 需协调扩展批量投递与桌面确认窗口，明确连续请求合并时限及取消行为。 |
| [#773](https://github.com/GopeedLab/gopeed/issues/773) | 跨平台 | 希望原生解析并合并 M3U8 媒体分片。 | 已有覆盖 | internal/protocol/hls/doc.go 说明支持点播清单解析与 TS 或分片 MP4 合并，不包括直播。 |
| [#763](https://github.com/GopeedLab/gopeed/issues/763) | 网页端 | 希望下载完成后替换本地同名文件。 | 需求候选 | 应明确覆盖需显式选择，并要求下载失败或取消时保留原文件。 |
| [#761](https://github.com/GopeedLab/gopeed/issues/761) | Chrome | 希望修改磁力链接默认唤起的下载器。 | 使用说明 | 需先区分系统协议关联和浏览器记住的外部应用选择，具体设置入口取决于操作系统。 |
| [#749](https://github.com/GopeedLab/gopeed/issues/749) | 桌面端 | 希望托盘图标标明是否有任务正在下载。 | 需求候选 | 可按运行任务数切换角标，并明确全部暂停、仅排队或仅做种时的显示规则。 |
| [#743](https://github.com/GopeedLab/gopeed/issues/743) | GrapheneOS 14 | 希望安卓端内置浏览器并识别页面媒体资源。 | 范围外 | 1.5.9 手机端请求依赖内嵌浏览器，不属于共用下载核心。 |
| [#720](https://github.com/GopeedLab/gopeed/issues/720) | 未说明 | 希望下载流量能够绑定指定网络接口。 | 需求候选 | 需明确是全局网卡选择还是按任务绑定，并定义接口断开后的暂停或切换行为。 |
| [#664](https://github.com/GopeedLab/gopeed/issues/664) | MIPSel | 用户询问小端 MIPS 平台版本。 | 需补充 | 正文缺少文字说明，需补目标系统、处理器规格及所需桌面或无界面版本。 |
| [#658](https://github.com/GopeedLab/gopeed/issues/658) | 跨平台 | 大文件未下完链接即过期，希望换用新链接继续下载。 | 需求候选 | 应先确认新旧资源一致且支持分段读取，再复用已有进度，避免不同内容被拼接。 |
| [#646](https://github.com/GopeedLab/gopeed/issues/646) | macOS 14.6.1 | 希望应用静默启动并常驻菜单栏继续后台下载。 | 需求候选 | 针对 1.5.8 的使用场景，需分别定义隐藏启动、关闭窗口与明确退出时的任务行为。 |
| [#643](https://github.com/GopeedLab/gopeed/issues/643) | 跨平台 | 希望输入预期摘要并在下载完成后自动校验文件。 | 需求候选 | 需明确支持的摘要算法、输入格式和不匹配时如何标记任务并保留文件。 |
| [#618](https://github.com/GopeedLab/gopeed/issues/618) | 跨平台 | 希望合并 M3U8 为 MP4 并在完成后自动上传到外部存储。 | 合并跟踪 | 基础合并并入 773，internal/protocol/hls/doc.go 说明 TS 直接拼接，统一转封装和自动上传需另评估。 |
| [#600](https://github.com/GopeedLab/gopeed/issues/600) | 未说明 | 希望任务完成后显示独立弹窗。 | 合并跟踪 | 与 571 的完成提示需求一致，本条未提出额外操作或平台限制。 |
| [#594](https://github.com/GopeedLab/gopeed/issues/594) | 跨平台 | 希望兼容 Aria2 的远程调用格式以复用网盘插件。 | 需求候选 | 先收集插件依赖的任务添加、状态查询和取消方法，再界定兼容范围。 |
| [#592](https://github.com/GopeedLab/gopeed/issues/592) | 未说明 | 希望导入 DLC 链接容器以批量添加分卷下载。 | 需求候选 | 需明确导入后能否预览分卷列表、选择条目及跳过重复任务。 |
| [#583](https://github.com/GopeedLab/gopeed/issues/583) | Linux | 希望可配置下载前的文件空间预分配方式。 | 需求候选 | 需区分实际预留磁盘空间和仅设置逻辑长度，并约定文件系统不支持时的回退方式。 |
| [#582](https://github.com/GopeedLab/gopeed/issues/582) | 浏览器 | 希望安装后的远程网页应用能从系统分享菜单接收链接。 | 范围外 | 1.5.7 的需求涉及渐进式网页应用分享目标注册，不属于桌面原生客户端或下载核心。 |
| [#578](https://github.com/GopeedLab/gopeed/issues/578) | 跨平台 | 希望通过 RSS 订阅自动创建下载任务。 | 需求候选 | 需补订阅刷新周期、条目过滤及已下载条目去重规则。 |
| [#571](https://github.com/GopeedLab/gopeed/issues/571) | Windows 10 | 希望完成弹窗可直接打开文件、定位目录或选择打开方式。 | 需求候选 | 1.5.7 用户需要可操作提示，需确认系统通知能否承载这些动作以及批量完成时如何聚合。 |
| [#557](https://github.com/GopeedLab/gopeed/issues/557) | Linux 容器、Firefox | 创建多文件种子任务时无法按文件名搜索并挑选文件。 | 需求候选 | 针对 1.5.7 网页端数百文件的场景，评估名称筛选、批量勾选及清除筛选后保留选择。 |
| [#550](https://github.com/GopeedLab/gopeed/issues/550) | Android | 希望其他应用唤起下载时弹窗确认并默认展开单文件。 | 范围外 | 请求针对安卓应用间调用与弹窗布局，不涉及桌面任务创建流程。 |
| [#526](https://github.com/GopeedLab/gopeed/issues/526) | Windows 11 | 希望在任务详情中查看来源、各分块进度和速度趋势。 | 需求候选 | 对照1.5.6提出的三项信息，分别核对当前详情页的来源展示、分块粒度和历史曲线。 |
| [#518](https://github.com/GopeedLab/gopeed/issues/518) | 跨平台 | 希望支持下载M3U8播放列表中的媒体。 | 已有覆盖 | pkg/download/hls_protocol_test.go 包含本地主播放列表及不同码率子列表的下载测试，不代表所有流类型均适用。 |
| [#505](https://github.com/GopeedLab/gopeed/issues/505) | macOS | 希望浏览器扩展能自动启动尚未运行的桌面客户端。 | 需求候选 | 分别评估Chrome和Firefox在客户端冷启动时唤起应用及传递首个任务的可行性。 |
| [#502](https://github.com/GopeedLab/gopeed/issues/502) | 跨平台 | 希望关联及拖入种子文件、打开下载结果并显示任务栏进度。 | 合并跟踪 | 种子拖入可先核对 ui/flutter/lib/features/tasks/presentation/pages/create_task_window_page.dart 的拖放入口，任务栏进度并入416，另核对文件关联及结果页操作。 |
| [#498](https://github.com/GopeedLab/gopeed/issues/498) | Ubuntu 22.04.3 | 企业代理环境下证书信任异常，用户提出调整校验策略。 | 单独评估 | 涉及证书信任与安全策略，交维护者单独评估。 |
| [#497](https://github.com/GopeedLab/gopeed/issues/497) | Windows 10 | 希望从另一屏的浏览器直接拖动链接到窗口创建任务。 | 需求候选 | 需单独验收浏览器拖出的文本和链接对象，不能以支持拖入本地种子文件代替。 |
| [#470](https://github.com/GopeedLab/gopeed/issues/470) | Android 14 | 希望单项完成和全部下载结束时分别通知。 | 范围外 | 1.5.6的诉求针对安卓通知及队列汇总，不属于桌面通知回归。 |
| [#466](https://github.com/GopeedLab/gopeed/issues/466) | Windows 11 | 希望安装包用更直观的处理器架构名称以免选错版本。 | 需求候选 | 可先在下载页为amd64和i386标注常用别名，避免直接改动便携包名称影响更新识别。 |
| [#462](https://github.com/GopeedLab/gopeed/issues/462) | macOS | 希望通过Homebrew安装桌面版。 | 合并跟踪 | 并入415的包管理器发布清单，单列macOS图形应用包的维护与版本同步责任。 |
| [#457](https://github.com/GopeedLab/gopeed/issues/457) | 跨平台 | 希望增加BT任务的下载状态信息。 | 已有覆盖 | ui/flutter/lib/features/tasks/presentation/widgets/task_statistics/task_statistics_tab.dart 已列出活跃及总节点数、分享率和节点表。 |
| [#454](https://github.com/GopeedLab/gopeed/issues/454) | 跨平台 | 希望导入其他下载工具的请求描述并保留文件名和请求选项。 | 已有覆盖 | download_command_test.dart 覆盖单条 curl、aria2c 的 HTTP(S) GET 解析；不执行任意命令，不等于完整 CLI 兼容。 |
| [#446](https://github.com/GopeedLab/gopeed/issues/446) | 跨平台 | 希望支持计划下载并在来源地址失效后替换地址继续未完成任务。 | 需求候选 | 将定时启动与更换来源拆分，后者需以文件一致性和已有进度可保留为验收条件。 |
| [#441](https://github.com/GopeedLab/gopeed/issues/441) | Windows 11 | 希望桌面版直接下载浏览器生成的临时媒体对象。 | 使用说明 | 1.5.6报告中的对象地址只在对应浏览器上下文有效，不能当作独立网络文件地址使用。 |
| [#439](https://github.com/GopeedLab/gopeed/issues/439) | 跨平台 | 希望下载时自动估算剩余时间。 | 已有覆盖 | ui/flutter/lib/features/tasks/presentation/widgets/task_info_summary.dart 已有剩余时间显示分支，等待状态与正常传输状态分开处理。 |
| [#430](https://github.com/GopeedLab/gopeed/issues/430) | 未说明 | 询问能否支持某类链接，但没有可辨认的协议描述。 | 需补充 | 请补充协议名称、资源类型和客户端识别结果，无需提供真实地址或截图。 |
| [#416](https://github.com/GopeedLab/gopeed/issues/416) | Windows | 希望任务栏显示进度，主界面显示剩余时间和百分比，并能点击查看详情。 | 需求候选 | 以439的剩余时间展示为基础，另核对主列表百分比、详情入口及最小化后的任务栏汇总进度。 |
| [#415](https://github.com/GopeedLab/gopeed/issues/415) | Windows 10、macOS、Linux | 希望扩大包管理器发布范围并避免仓库版本落后。 | 需求候选 | 报告时WinGet为1.2.3而上游为1.5.5，需重新盘点各渠道当前版本和发布维护方。 |
| [#413](https://github.com/GopeedLab/gopeed/issues/413) | Windows 11 | 希望单文件磁力任务可选择不创建独立目录，便于连续播放。 | 需求候选 | 区分种子本身只有一个文件和多文件仅勾选一项，并约定同名剧集文件的处理方式。 |
| [#408](https://github.com/GopeedLab/gopeed/issues/408) | 跨平台 | 希望下载时写入本机固态盘，完成后再迁移到网络存储。 | 需求候选 | 需明确跨卷迁移的完成判定，以及目标盘离线或空间不足时如何保留本地文件。 |
| [#406](https://github.com/GopeedLab/gopeed/issues/406) | 未说明 | 希望限制网盘下载速度以免占满带宽。 | 合并跟踪 | 并入331的限速需求，补充单个大文件持续传输时为其他应用预留带宽的场景。 |
| [#399](https://github.com/GopeedLab/gopeed/issues/399) | macOS、浏览器 | 建议调整应用图标、监听剪贴板并改善图片接管、视频清晰度和网盘支持。 | 单独评估 | 桌面侧分开评估图标规范与剪贴板开关，图片接管及站点媒体和网盘能力转相应扩展维护方。 |
| [#397](https://github.com/GopeedLab/gopeed/issues/397) | 未说明 | 咨询是否有面向用户的交流社群。 | 使用说明 | 以项目当前公开的社区说明为准，不将交流渠道咨询列为桌面缺陷。 |
| [#393](https://github.com/GopeedLab/gopeed/issues/393) | Fedora 40 | 希望下载结束时收到系统通知。 | 已有覆盖 | ui/flutter/lib/app/application/app_notification_controller.dart 已处理完成事件和Linux通知，Fedora环境仍需核对桌面通知开关。 |
| [#391](https://github.com/GopeedLab/gopeed/issues/391) | 跨平台 | 希望为普通下载、节点列表订阅、追踪器请求与对等连接分别配置代理。 | 需求候选 | 重点区分订阅列表更新和BT实际通信，明确各模块继承全局配置或单独直连的规则。 |
| [#384](https://github.com/GopeedLab/gopeed/issues/384) | 浏览器 | 希望网页端增加BT管理功能，具体项目仅以截图示意。 | 需补充 | 请列出所需字段、任务操作及与现有统计页的差别，以便判断能否复用桌面组件。 |
| [#383](https://github.com/GopeedLab/gopeed/issues/383) | 跨平台 | 希望应用自行管理Tor进程并支持相关网络的文件下载。 | 单独评估 | 内置独立网络进程涉及额外分发和生命周期管理，需先明确与现有代理功能的边界。 |
| [#376](https://github.com/GopeedLab/gopeed/issues/376) | 未说明 | 认可下载速度但认为可配置项和可查看信息过少。 | 需补充 | 请按重要性列出缺少的具体设置及任务指标，仅凭同类产品名称无法界定验收范围。 |
| [#373](https://github.com/GopeedLab/gopeed/issues/373) | 跨平台 | 询问是否已经支持M3U8下载。 | 合并跟踪 | 并入518，当前已有HLS播放列表测试，如有特定失败场景需区分点播和直播。 |
| [#361](https://github.com/GopeedLab/gopeed/issues/361) | 跨平台 | 希望按RSS订阅自动创建下载任务。 | 需求候选 | 先明确订阅刷新周期、条目筛选条件及重复发布时的去重规则。 |
| [#353](https://github.com/GopeedLab/gopeed/issues/353) | 跨平台 | 希望支持BT做种并按对端客户端类型屏蔽连接。 | 单独评估 | internal/protocol/bt/fetcher.go 已有做种及停止条件，按客户端筛选对端属另一项策略需求。 |
| [#352](https://github.com/GopeedLab/gopeed/issues/352) | 跨平台 | 多层文件树默认展开不便挑选，希望一次折叠全部下级目录。 | 需求候选 | 用多级种子目录验证递归折叠后重新展开的子目录状态，并确保已有勾选不变。 |
| [#349](https://github.com/GopeedLab/gopeed/issues/349) | 跨平台 | 咨询做种停止条件及能否满足私有站点的分享要求。 | 使用说明 | internal/protocol/bt/fetcher.go 按分享率或做种时间阈值判断是否停止，持续做种另有开关，站点认可规则需自行确认。 |
| [#331](https://github.com/GopeedLab/gopeed/issues/331) | 跨平台 | 希望限制下载带宽并一键暂停或恢复全部任务。 | 需求候选 | ui/flutter/lib/app/application/app_platform_controller.dart 已有托盘批量暂停入口，需另核对全部恢复范围和全局限速需求。 |
| [#264](https://github.com/GopeedLab/gopeed/issues/264) | 桌面系统未说明 | 希望主动提示新版本并自动下载安装，减少手动退出和安装步骤。 | 需求候选 | 区分发现更新后的提示、下载和安装交接三个阶段，按安装包类型评估退出与重启体验。 |
| [#226](https://github.com/GopeedLab/gopeed/issues/226) | 未说明 | 希望文件尚未下载完成时即可开始播放。 | 需求候选 | 需先确认面向普通媒体文件还是BT任务，再定义连续可播放区间和拖动播放位置时的行为。 |
| [#218](https://github.com/GopeedLab/gopeed/issues/218) | 跨平台 | 希望BT停速时能查看种子健康度与各文件完成情况。 | 需求候选 | 457中的节点统计不能直接等同于分片可用性，需另核对逐文件完成标记和健康度计算口径。 |
| [#215](https://github.com/GopeedLab/gopeed/issues/215) | Android | 希望支持M3U8并能在下载出错后重试。 | 合并跟踪 | 播放列表能力并入518的共用核心跟踪，安卓端重试入口不纳入本轮桌面验收。 |
| [#186](https://github.com/GopeedLab/gopeed/issues/186) | 服务端、浏览器 | 容器版用户希望自定义界面、按文件类型筛选并查看更多实时任务信息。 | 单独评估 | 网页皮肤属于前端定制，类型筛选可评估与桌面共用文件选择器，实时指标与526对照。 |

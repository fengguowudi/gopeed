# Windows x64：下载分段和批量建任务对照

基线是 Gopeed `6ae19da0ddfdbd9a45362db78bafe19210d0d166`，同一台 Windows x64 机器，Go 1.27.5、Flutter 3.41.6、Dart 3.11.4。没有测试 IDM。下列两项计时的起止点不同，不能把批量创建倍率当成下载倍率。

## HTTP 下载

本地 `httptest` 服务提供相同的 16 MiB 伪随机文件，连接上限固定为 4，每条响应限速 5 MiB/s。降速场景中第二条 Range 请求从 256 KiB 开始降至 1.25 MiB/s；短时降速只持续 1 MiB。每个场景各跑 5 次，计时覆盖解析、启动、传输、写入至 `Wait()` 返回，之后逐字节对比文件并检查进度。表中为耗时与服务端发送字节数中位数，请求数包括解析请求。

| 场景 | 原版 → 本版（秒） | 相对吞吐 | 请求数 | 服务端写出的响应体（字节） |
| --- | ---: | ---: | ---: | ---: |
| 均速 | 0.8224 → 0.8227 | 1.00× | 5 → 5 | 16,840,806 → 16,840,806 |
| 持续降速 | 3.0701 → 1.2701 | 2.42× | 5 → 6–7 | 16,840,806 → 16,847,441 |
| 短时降速 | 1.4191 → 1.1259 | 1.26× | 5 → 7 | 16,840,806 → 16,887,289 |

空闲连接优先接手预计最晚完成的分段，根据双方速率与请求延迟分配尾段，跳过收益太小的接力。收益来自减少等待，代价是额外 Range 请求和少量重复传输。服务端写出的响应体包括已缓冲但客户端未必消费的数据，不含协议开销。此测试不模拟公网带宽共享、服务端总限速或磁盘饱和。

复跑：从本分支复制 `internal/protocol/http/fetcher_balance_bench_test.go` 到干净基线的同一位置，不复制实现及单元测试。两个工作目录分别执行：

```sh
go test -tags nosqlite ./internal/protocol/http -run '^$' -bench '^BenchmarkRangeBalance$' -benchtime=1x -count=5
```

## 5,000 条链接直接建任务

Flutter widget 测试从点击确认计时到批量 API 的测试替身收到请求，不含粘贴、网络传输或后端创建。逐条检查 URL 数量和顺序。改动将整批链接解析和请求头整理移出逐条循环。

| 版本 | 四轮耗时（微秒） | 中位数 |
| --- | --- | ---: |
| 原版 | 1,935,330 / 1,919,393 / 1,848,967 / 1,919,495 | 1,919.44 ms |
| 本版 | 19,374 / 15,842 / 7,621 / 6,911 | 11.73 ms |

此环节约 **164×**。复跑时将本分支 `create_task_retry_test.dart` 中从 `const count = int.fromEnvironment('BATCH_SIZE'` 开始的批量测试循环单独加入原版同名文件的 `main()`。在两个 `ui/flutter` 目录各自安装锁定依赖后执行：

```sh
flutter test --no-pub -r expanded --dart-define=BATCH_SIZE=5000 test/features/tasks/presentation/create_task_retry_test.dart --plain-name 'direct batch preserves'
```

# openhrv · Polar H10 网页版 HRV 记录仪

浏览器直连 Polar H10 的工业记录仪风格心率 / RR / HRV 采集工具。无需安装 APK、无需账号、不上传云端；同时支持 H10 机内离线录制与带时间戳的 CSV 导出。

> 本仓库仅包含**网页版**。Android Kotlin 工程与宣传素材不包含在此仓库中。

## 功能特性

- **Web Bluetooth 实时采集**：读取 `heart_rate_measurement`（HR 与 RR 间期）、电池电量；带 CCCD 显式订阅、通知看门狗、断线自动重连与 `signal_gap` 时间轴空档标记。
- **四通道真实数据工业记录仪**：CH01 心率 HR、CH02 RR/NN 间期、CH03 滑动 RMSSD（N=30 NN）、CH04 滑动 SDNN（N=60 NN，ddof=1）；无合成 PLETH 波形、无辉光效果，支持 30s / 60s / 2min 时间窗与自适应量程。
- **pyhrv 0.5.0 对齐的 HRV 引擎**：21 项共有指标与 pyhrv 0.5.0 的最大绝对误差 `6.03e-12`；not-a-knot 三次样条 4 Hz 重采样、periodic Hamming、Welch PSD（`nfft=4096`）、三角指数 `binsize=7.8125 ms`、Poincaré `ddof=0`。
- **H10 机内离线录制**：浏览器直接实现 Polar PSFTP / RFC60 / RFC76 协议，可写入设备时间、启动/停止录制、查询状态、列出与下载 `/<exerciseId>/SAMPLES.BPB`、删除释放单槽位；支持 RR 间期与 HR 1s / 5s，最长约 +30 小时，无需官方 Polar BLE SDK。
- **时间戳还原与本地落盘**：`SAMPLES.BPB` 不含逐样本绝对时间，导出时按 SESSION ID 中的 UTC 开始时间（如 `openhrv_20270101064213`）与 RR 累计间期还原本地时区时间轴；CSV 与原始 BPB 自动保存到本地 `downloads` 文件夹。
- **演示模式**：无硬件也可体验全部功能；访问 `index.html?demo=1` 可自动进入演示模式并开始记录。

## 快速开始

1. 双击 `START-WEB.bat`（Windows）。脚本会启动本地服务 `http://127.0.0.1:8765/` 并自动打开 Chrome / Edge。
2. 点击「连接设备」选择 Polar H10；没有胸带可点「演示模式」体验。
3. 点击「开始记录」，实时查看四通道趋势与 HRV 指标；结束后在「导出」页下载 CSV。

### 手动启动（非 Windows 或想用 Python）

```bash
python -m http.server 8765 --bind 127.0.0.1
```

然后访问 `http://127.0.0.1:8765/index.html`。

> Web Bluetooth 要求 Chromium 内核浏览器（Chrome / Edge）且处于安全上下文（`http://127.0.0.1` 或 HTTPS）。直接以 `file://` 打开 HTML 时蓝牙与本地文件保存可能受限。

## 离线录制流程

1. 打开 `http://127.0.0.1:8765/offline.html`（或从主页点「离线录制」）。
2. 扫描连接 H10，选择 `RR 间期（推荐）` 或 HR 采样，设置 SESSION ID（默认 `openhrv_<UTC时间戳>`），点「开始机内录制」。
3. 录制开始后即可关闭页面或远离手机，H10 独立采集（只有 **1 个存储槽位**，仅支持 HR / RR）。
4. 回连后点「下载并解析」或「下载原始 BPB」；下载期间请保持胸带佩戴（摘下约 45 秒后 BLE 会断开）。
5. 可「导出 CSV（带时间戳）」、「导入实时监测」做 HRV 分析，或「删除 H10 文件」释放槽位。

下载与导出的文件由本地服务自动写入**仓库上一级目录的 `downloads` 文件夹**，同时触发浏览器下载副本；页面右上「打开下载文件夹」可直接打开该目录。

## CSV 格式

与实时监测页一致的长表格式（UTF-8 BOM，Excel 可直接打开）：

```csv
type,timestamp_ms,iso_time,hr_bpm,rr_ms,contact,note
RR,1798785733916,2027-01-01 14:42:13.916+08:00,66,916.000,,time_origin=session_id_utc;session=openhrv_20270101064213
```

自定义 SESSION ID（不含 14 位 UTC 时间）时按下载时刻向前回推估算，并在首行 `note` 标记 `time_origin=estimated_from_download`。

## 文件说明

| 文件 | 作用 |
|---|---|
| `index.html` | 主实时监测页：四通道趋势、HRV 指标与图表、演示模式、CSV 导出、离线导入 |
| `offline.html` | 独立离线录制面板：PSFTP 协议栈、录制控制、BPB 下载/解析/删除 |
| `server.ps1` | 本地 PowerShell HttpListener 服务：静态文件 + `/api/save`、`/api/downloads`、`/api/open-downloads` |
| `START-WEB.bat` | Windows 一键启动脚本，自动创建 `downloads` 目录并打开浏览器 |

## 许可协议

本项目采用 **[CC BY-NC-SA 4.0（署名-非商业性使用-相同方式共享 4.0 国际）](LICENSE)** 授权：

- 允许：学习、研究、个人与非商业使用、修改与再分发（须署名、相同方式共享）
- 禁止：商业用途或商业获利（如需商用请联系作者另行授权）
- 说明：该协议为公开源码的非商业版权许可，非 OSI 认证的软件开源许可证，且不含专利授权；完整条款见 [LICENSE](LICENSE)。

## 免责声明

本工具用于运动训练与 HRV 数据分析，**非医疗器械，不用于临床诊断或治疗**。演示模式数据为模拟生成，真实记录需连接 Polar H10。

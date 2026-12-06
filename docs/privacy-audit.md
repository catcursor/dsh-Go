# DSH Go 局域网版隐私审计

审计日期为 2026-12-05。基线是 [`ccch1mneyyy/dsh-Go` 的 `ed2e78c`](https://github.com/ccch1mneyyy/dsh-Go/commit/ed2e78cf5e851468fd8d1cd14216c47e5dd66f66)。修复位于 [`catcursor/dsh-Go`](https://github.com/catcursor/dsh-Go) 的 `local-privacy` 分支。

## 审计范围

从 Android 启动、录音和语音识别、模型及工具请求、设备信息、诊断、分享、网页预览、远程连接以及本地存储追踪数据去向。检查了 Flutter 主应用、Android 原生入口、所打包 DSH 引擎的启动配置与相关 npm 源码，以及托管分享的客户端。依赖检查覆盖 Dart 和 npm 锁中的 870 个去重版本，以及 14 个直接 Maven 依赖或打包的 JS 版本。对版本树做了常见凭据格式扫描，人工核对了应用、工具脚本和测试文件中的候选项。匹配包括界面占位符与测试输入。

## 已处理的外发路径

| 优先级 | 上游行为 | 局域网版处理 |
| --- | --- | --- |
| 高 | 随包的 `session-log-deepseek` 默认启用，可以在官方 DeepSeek 模型请求里附加 `dsh_session_log`，传入普通消息以外的会话事件。 | 本地引擎启动配置关闭该插件，应用移除对应上传设置入口。正常模型请求仍可发往配置的局域网服务。见 [`rtbuild.py`](../runtime/lib/rtbuild.py)。 |
| 高 | 「自动」识别在有官方账号或凭据时可选择 DeepSeek 云识别，语音通话也存在官方识别回退。 | 自动优先使用已配置的局域网 ASR，其次使用设备识别。通话仅在配置的 ASR 和引擎识别之间选择。录音转写拒绝公网端点和重定向，Android 系统识别要求 API 31 以上的离线识别服务。见 [`voice_cloud.dart`](../app/lib/speech/voice_cloud.dart)。 |
| 高 | Mermaid 预览会把会话中的图表源码放入 WebView，并加载公共 CDN 脚本。酒馆网页默认允许外部资源。 | 移除 Mermaid CDN 预览的入口，保留源码和复制。酒馆网页强制离线，工作区网页预览使用 CSP 将资源和表单限制在本地预览来源，并拦截外部导航。见 [`code_block.dart`](../app/lib/ui/chat/render/code_block.dart)、[`tavern_settings.dart`](../app/lib/tavern/tavern_settings.dart) 和 [`page_server.dart`](../app/lib/ui/chat/preview/page_server.dart)。 |
| 中 | Android 发布版上报活动与用量。关掉旧版统计开关后，仍可能上报日活。启动时还会自动检查更新，生成可被引擎读取的诊断快照。 | 用量统计及原生设备统计入口关闭，旧版选项无法重启它。移除自动检查更新、启动诊断快照及自动分析，保留手动导出。见 [`usage_stats.dart`](../app/lib/usage/usage_stats.dart) 和 [`root_gate.dart`](../app/lib/ui/shell/root_gate.dart)。 |
| 中 | 托管分享会上传加密会话容器。Android Google ML Kit 的 OCR 和扫码入口可能触发该 SDK 的独立统计。旧版朗读可以用官方 DeepSeek 或内置公网音色服务。 | 移除创建和管理公网分享的入口，保留本地导出。关闭 ML Kit 初始化与 OCR 控制入口，配对可手动填写。旧版公网音色迁回系统离线语音，保留自定义内网 TTS，Android 系统朗读只选离线发音人。 |

Flutter 的标准 HTTP 与 WebSocket、Dart SSH 和随包 Node 引擎的 TCP 请求只连接回环地址、RFC 1918 私有 IPv4、`100.64.0.0/10` 和 IPv6 ULA。应用要求直接写 IP 或 `localhost`，不用 DNS、HTTP 代理或 WebRTC 打洞。PRoot 的 DNS 配置也移除了公网回退，只允许设备连接提供的私有 DNS 或回环地址。在 Flutter 与 Node 的本地 HTTP 测试中验证了跨到公网地址的跳转会失败。Flutter 对局域网模型、引擎和转写保留正常的数据通路。

本机存储方面，Android 上游已禁用系统应用备份，凭据走平台安全存储，一般配置导出会过滤凭据。对话、录音和诊断的本地文件依赖设备及宿主文件权限。主动导出会将内容交给用户选择的目的地。应用端裁剪不影响旧版本已完成的上传。

## 依赖处置

| 组件 | 原版本 → 局域网版 | 相关通告 |
| --- | --- | --- |
| MCP 客户端和对应核心包 | `2.2.0` → `2.3.0` | 跨来源跳转重复发送请求数据。[GHSA-6prh-2h8m-c8cw](https://github.com/advisories/GHSA-6prh-2h8m-c8cw) |
| Undici | `8.11.2` → `8.12.2` | 证书验证绕过与跨用户缓存问题。[GHSA-2m5v-pch6-74hx](https://github.com/advisories/GHSA-2m5v-pch6-74hx) · [GHSA-4w7w-5xrc-9h26](https://github.com/advisories/GHSA-4w7w-5xrc-9h26) |
| 酒馆内置 Lodash | `4.17.21` → `4.18.1` | 模板注入与原型污染。npm 发布包和落盘脚本均核验了哈希。[GHSA-r5fr-rjxr-66jc](https://github.com/advisories/GHSA-r5fr-rjxr-66jc) · [GHSA-f23m-r3pf-42rh](https://github.com/advisories/GHSA-f23m-r3pf-42rh) |
| Bouncy Castle PKIX | `1.81` → `1.84` | 涉及密码算法处理的安全缺陷。[GHSA-wg6q-6289-32hp](https://github.com/advisories/GHSA-wg6q-6289-32hp) |

OSV 基线结果还包含 `fflate`、`ws`、`zod` 的资源消耗问题，以及 `cross-spawn` 的 Windows 命令处理问题。它们保留原版本。随包引擎面向 Android Linux。OSV 对新版本的查询用于核对已知通告，范围没有延伸到 Android 设备厂商组件、完整 Maven 间接依赖和二进制反编译。

## 接入本地 LiteLLM

- 聊天模型在「模型 → 自定义」添加 OpenAI 兼容渠道。API Base 填局域网 LiteLLM 的地址，再选实际暴露的聊天模型。
- 录音转写在语音设置里填写内网服务的 API Base 和服务暴露的转写模型。客户端向 Base 拼接 `POST /audio/transcriptions`，所以 Base 到 `/v1` 为止。录音转写携带 API Key 且服务位于另一台内网机器时，应用沿用原来的 HTTPS 要求，证书需能验证该地址。
- 装包时需要把本分支的运行时和 APK 一起从源码构建。仓库的 `README.md` 记录 Linux x86_64 下的 arm64 构建入口。已有官方安装包的签名可能与自行构建的 APK 不同。

## 验证边界

Flutter 的 107 项回归测试通过，覆盖本地 HTTP、跨公网重定向拦截、ASR 上传、语音设置迁移、用量关闭、网页预览及依赖资产校验。Node 的两项网络测试和四种运行时构建配置的产物检查通过。在 Windows 上另跑了上游已有的启动缓存套件。14 项中 7 项依赖 Linux 路径规则而失败，其源码与测试均沿用上游。

网络限制覆盖应用的标准 Dart 请求、SSH 及打包 Node 引擎的 TCP。第三方原生代码、外部浏览器、引擎启动的 shell 或自定义工具，以及远程主机和 LiteLLM 服务端自身的出站连接属于单独的信任边界。手机厂商的离线语音实现及 Android WebView 行为仍需真机抓包确认。当前工作区没有 Android 构建工具链或连接的 Android 测试设备，因此未生成 APK、未在真机验证，也未向实际 GPU 模型发送请求。

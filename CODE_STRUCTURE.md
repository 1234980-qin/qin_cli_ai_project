# CLIProxyAPI 代码层级结构

> 一个为 CLI 模型提供 OpenAI / Gemini / Claude / Codex / Grok 兼容 API 接口的代理服务器。
> 支持多账户轮询负载均衡、OAuth 登录、WebSocket、流式响应、函数调用和多模态输入。

---

## 项目总览

```
CLIProxyAPI-main/
├── cmd/                        # 可执行程序入口
├── internal/                   # 核心业务逻辑（不对外暴露）
├── sdk/                        # 可嵌入的 SDK（供第三方集成）
├── test/                       # 跨模块集成测试
├── examples/                   # 使用示例
├── docs/                       # SDK 文档
├── auths/                      # 认证材料存储目录
├── config.example.yaml         # 配置模板
├── Dockerfile                  # Docker 构建文件
├── docker-compose.yml          # Docker Compose 编排
└── go.mod / go.sum             # Go 模块依赖
```

---

## 1. `cmd/` — 可执行入口

| 目录 | 用途 |
|------|------|
| `cmd/server/main.go` | **主服务入口**。解析命令行参数、加载配置、初始化日志/认证/注册表/插件/TUI，启动 HTTP 代理服务器 |
| `cmd/fetch_antigravity_models/main.go` | 工具程序：从 Antigravity 拉取模型列表 |
| `cmd/fetch_codex_models/main.go` | 工具程序：从 Codex 拉取模型列表 |

### 启动流程

```
main.go → 加载 .env → 解析 config.yaml → 初始化日志
        → 初始化认证管理器 → 加载 OAuth 凭证
        → 注册模型列表 → 启动插件系统
        → 启动 HTTP 服务器 (Gin) → 监听 :8317
```

---

## 2. `internal/` — 核心业务逻辑

### 2.1 `internal/api/` — HTTP API 层

基于 **Gin** 框架构建的 HTTP 服务。

| 文件/目录 | 用途 |
|-----------|------|
| `server.go` | **核心服务器**：路由注册、CORS、API Key 认证中间件、热重载支持 |
| `buffered_conn.go` | 连接缓冲，支持协议探测 |
| `protocol_multiplexer.go` | 协议多路复用器（HTTP/WebSocket/Redis RESP） |
| `mux_listener.go` | 自定义监听器，配合协议多路复用 |
| `redis_queue_protocol.go` | Redis RESP 协议支持（用量队列） |
| `handlers/management/` | **管理 API 处理器**（认证管理、配置管理、日志查看、OAuth 回调、插件管理、用量统计等） |
| `middleware/` | 请求日志中间件、响应写入器 |
| `modules/` | 可插拔模块系统 |
| `modules/amp/` | **Amp 集成模块**：Amp CLI/IDE 的反向代理、路由、模型映射、Gemini 桥接 |

### 2.2 `internal/auth/` — 认证提供者

每个子目录实现一个 AI 服务的 OAuth/API Key 认证流程。

| 子目录 | 用途 |
|--------|------|
| `claude/` | Claude (Anthropic) OAuth 认证：PKCE 流程、令牌管理、uTLS 传输层 |
| `codex/` | OpenAI Codex OAuth 认证：设备码流程、JWT 解析 |
| `gemini/` | Google Gemini 认证：API Key 与 OAuth |
| `antigravity/` | Antigravity (Claude 的另一认证通道) |
| `vertex/` | Google Vertex AI 凭证管理 |
| `kimi/` | Kimi (月之暗面) 认证 |
| `xai/` | xAI (Grok) OAuth 认证 |
| `empty/` | 空认证（用于无需认证的场景） |
| `models.go` | 认证数据模型定义 |

### 2.3 `internal/thinking/` — 思维链（Thinking）管道

将不同来源的 "思维" 配置归一化为统一的 `ThinkingConfig`，再按目标提供者输出。

| 文件 | 用途 |
|------|------|
| `apply.go` | **核心入口** `ApplyThinking()`：解析后缀、归一化配置、调用 Provider 适配器 |
| `types.go` | 统一的 `ThinkingConfig` 类型定义 |
| `suffix.go` | 解析模型名后缀（如 `-thinking`）覆盖请求体设置 |
| `validate.go` | 校验和规范化思维配置 |
| `convert.go` | 配置转换逻辑 |
| `strip.go` | 从请求中移除思维相关参数 |
| `text.go` | 思维文本处理 |
| `errors.go` | 错误定义 |
| `provider/` | **按提供者的适配器**（每个子目录一个 `apply.go`） |

Provider 适配器（`provider/` 子目录）：

| 子目录 | 用途 |
|--------|------|
| `antigravity/` | Antigravity 思维配置应用 |
| `claude/` | Claude 思维配置应用 |
| `codex/` | Codex 思维配置应用 |
| `gemini/` | Gemini 思维配置应用 |
| `geminicli/` | Gemini CLI 思维配置应用 |
| `kimi/` | Kimi 思维配置应用 |
| `openai/` | OpenAI 思维配置应用 |
| `xai/` | xAI 思维配置应用 |

### 2.4 `internal/runtime/executor/` — 运行时执行器

每个执行器负责将代理请求转发到对应的上游 AI 服务。

| 文件 | 用途 |
|------|------|
| `claude_executor.go` | Claude (Anthropic) API 请求执行 |
| `claude_signing.go` | Claude 请求签名（cch 算法） |
| `codex_executor.go` | OpenAI Codex HTTP 请求执行 |
| `codex_websockets_executor.go` | OpenAI Codex WebSocket 连接执行 |
| `codex_openai_images.go` | Codex 图像生成处理 |
| `gemini_executor.go` | Gemini API 请求执行 |
| `gemini_cli_executor.go` | Gemini CLI 请求执行 |
| `gemini_vertex_executor.go` | Vertex AI 请求执行 |
| `antigravity_executor.go` | Antigravity 请求执行 |
| `aistudio_executor.go` | AI Studio 请求执行 |
| `kimi_executor.go` | Kimi 请求执行 |
| `xai_executor.go` | xAI (Grok) 请求执行 |
| `openai_compat_executor.go` | 通用 OpenAI 兼容提供者执行（如 OpenRouter） |
| `openai_responses_signature.go` | OpenAI Responses API 签名处理 |
| `helps/` | **辅助函数**（见下表） |

`helps/` 辅助文件：

| 文件 | 用途 |
|------|------|
| `cache_helpers.go` | 签名缓存辅助 |
| `claude_builtin_tools.go` | Claude 内置工具注入 |
| `claude_device_profile.go` | Claude 设备指纹管理 |
| `claude_system_prompt.go` | Claude 系统提示词（Cloak 模式） |
| `cloak_obfuscate.go` | 请求伪装：混淆敏感词 |
| `cloak_utils.go` | 伪装工具函数 |
| `home_refresh.go` | Home 服务刷新 |
| `logging_helpers.go` | 日志辅助 |
| `payload_helpers.go` | 请求体处理辅助 |
| `proxy_helpers.go` | 代理连接辅助 |
| `session_id_cache.go` | 会话 ID 缓存 |
| `thinking_providers.go` | 思维提供者辅助 |
| `token_helpers.go` | Token 处理辅助 |
| `usage_helpers.go` | 用量统计辅助 |
| `user_id_cache.go` | 用户 ID 缓存 |
| `utls_client.go` | uTLS 客户端（TLS 指纹伪装） |
| `vertex_payload_helpers.go` | Vertex 请求体辅助 |

### 2.5 `internal/translator/` — 协议翻译器

在不同 AI API 协议之间互相翻译请求和响应。采用 `{源协议}/{目标协议}/` 的目录组织方式。

```
translator/
├── init.go                     # 注册所有翻译器
├── common/bytes.go             # 共享字节处理
├── translator/translator.go    # 翻译器基础设施
├── antigravity/                # 从 Antigravity 协议翻译到...
│   ├── claude/                 #   → Claude 协议
│   ├── gemini/                 #   → Gemini 协议
│   └── openai/                 #   → OpenAI 协议（chat-completions / responses）
├── claude/                     # 从 Claude 协议翻译到...
│   ├── gemini/                 #   → Gemini 协议
│   ├── gemini-cli/             #   → Gemini CLI 协议
│   └── openai/                 #   → OpenAI 协议
├── codex/                      # 从 Codex 协议翻译到...
│   ├── claude/                 #   → Claude 协议
│   ├── gemini/                 #   → Gemini 协议
│   ├── gemini-cli/             #   → Gemini CLI 协议
│   └── openai/                 #   → OpenAI 协议
├── gemini/                     # 从 Gemini 协议翻译到...
│   ├── claude/                 #   → Claude 协议
│   ├── common/safety.go        #   安全设置处理
│   ├── gemini/                 #   → Gemini 协议（同协议归一化）
│   ├── gemini-cli/             #   → Gemini CLI 协议
│   └── openai/                 #   → OpenAI 协议
├── gemini-cli/                 # 从 Gemini CLI 协议翻译到...
│   ├── claude/                 #   → Claude 协议
│   ├── gemini/                 #   → Gemini 协议
│   └── openai/                 #   → OpenAI 协议
└── openai/                     # 从 OpenAI 协议翻译到...
    ├── claude/                 #   → Claude 协议
    ├── gemini/                 #   → Gemini 协议
    ├── gemini-cli/             #   → Gemini CLI 协议
    └── openai/                 #   → OpenAI 协议（chat-completions ↔ responses）
```

每个翻译目录包含：
- `init.go` — 注册翻译器到全局注册表
- `*_request.go` — 请求翻译（客户端 → 上游）
- `*_response.go` — 响应翻译（上游 → 客户端）

### 2.6 `internal/registry/` — 模型注册表

| 文件 | 用途 |
|------|------|
| `model_registry.go` | 模型注册表：管理可用模型列表，支持动态更新 |
| `model_updater.go` | `StartModelsUpdater()`：定期从远端拉取最新模型列表（`--local-model` 可禁用） |
| `model_definitions.go` | 内置模型定义 |
| `codex_client_models.go` | Codex 客户端模型处理 |
| `models/` | 模型数据文件 |

### 2.7 `internal/store/` — 存储后端

| 文件 | 用途 |
|------|------|
| `postgresstore.go` | PostgreSQL 存储（`PGSTORE_*` 环境变量配置） |
| `gitstore.go` | Git 仓库存储（`GITSTORE_*`） |
| `objectstore.go` | 对象存储（MinIO/S3，`OBJECTSTORE_*`） |

### 2.8 `internal/cache/` — 缓存

| 文件 | 用途 |
|------|------|
| `signature_cache.go` | 请求签名缓存（用于 Antigravity/Claude 思维块验证） |
| `codex_reasoning_replay_cache.go` | Codex 推理回放缓存 |

### 2.9 `internal/watcher/` — 配置热重载

| 文件/目录 | 用途 |
|-----------|------|
| `watcher.go` | 文件系统监控（fsnotify），监听配置和认证文件变更 |
| `config_reload.go` | 配置文件热重载逻辑 |
| `dispatcher.go` | 变更事件分发器 |
| `events.go` | 事件类型定义 |
| `clients.go` | 客户端变更通知 |
| `diff/` | **差异计算**：检测配置/认证/模型的增删改 |
| `synthesizer/` | **变更合成器**：将文件事件合成为有意义的配置变更 |

### 2.10 `internal/wsrelay/` — WebSocket 中继

| 文件 | 用途 |
|------|------|
| `manager.go` | WebSocket 会话管理器 |
| `session.go` | WebSocket 会话：双向消息转发 |
| `message.go` | WebSocket 消息类型 |
| `http.go` | WebSocket HTTP 升级处理 |

### 2.11 `internal/tui/` — 终端 UI

基于 **Bubbletea** 的终端用户界面（`--tui` 或 `--standalone` 启用）。

| 文件 | 用途 |
|------|------|
| `app.go` | TUI 应用主入口 |
| `dashboard.go` | 仪表盘视图 |
| `auth_tab.go` | 认证管理标签页 |
| `config_tab.go` | 配置查看标签页 |
| `keys_tab.go` | API Key 管理标签页 |
| `logs_tab.go` | 日志查看标签页 |
| `oauth_tab.go` | OAuth 管理标签页 |
| `styles.go` | UI 样式 |
| `i18n.go` | 国际化 |
| `browser.go` | 浏览器打开辅助 |
| `client.go` | TUI 内部 API 客户端 |
| `loghook.go` | 日志钩子（将日志输出到 TUI） |

### 2.12 其他 `internal/` 包

| 包 | 用途 |
|----|------|
| `internal/cmd/` | CLI 命令实现（OAuth 登录流程：Anthropic/OpenAI/Gemini/Kimi/xAI/Vertex） |
| `internal/config/` | 配置解析与管理（YAML → 结构体、SDK 配置桥接） |
| `internal/constant/` | 全局常量 |
| `internal/interfaces/` | 跨包共享接口定义（API Handler、错误消息、类型） |
| `internal/logging/` | 日志系统（Gin 日志、请求日志、日志轮转清理） |
| `internal/managementasset/` | 管理面板资源下载与更新 |
| `internal/misc/` | 杂项工具（凭证处理、MIME 类型、OAuth 辅助、配置复制） |
| `internal/home/` | Home 服务客户端（与 router-for.me 后端通信） |
| `internal/browser/` | 浏览器启动辅助 |
| `internal/buildinfo/` | 构建信息（版本号、Commit） |
| `internal/pluginhost/` | **插件宿主系统**：加载动态库插件、RPC 通信、ABI/API 定义、管理接口 |
| `internal/redisqueue/` | Redis RESP 协议用量队列 |
| `internal/safemode/` | 安全模式（检测示例 API Key） |
| `internal/signature/` | 请求签名验证（Claude/Gemini/GPT） |
| `internal/access/` | 配置访问控制 |
| `internal/util/` | 通用工具函数（Provider 识别、图像处理、代理、SSH 等） |
| `internal/runtime/geminicli/` | Gemini CLI 运行时状态管理 |

---

## 3. `sdk/` — 可嵌入 SDK

供第三方项目嵌入 CLIProxyAPI 功能使用。

### 3.1 `sdk/cliproxy/` — SDK 核心

| 文件/目录 | 用途 |
|-----------|------|
| `service.go` | **SDK 服务主体**：组装所有组件 |
| `builder.go` | 构建器模式创建服务实例 |
| `types.go` | SDK 类型定义 |
| `providers.go` | Provider 注册 |
| `rtprovider.go` | 运行时 Provider 管理 |
| `model_registry.go` | 模型注册表适配 |
| `watcher.go` | 配置监控适配 |
| `pprof_server.go` | 性能分析服务器 |
| `auth/` | **认证编排**：Conductor（认证指挥）、Selector（认证选择）、Scheduler（冷却调度）、会话缓存等 |
| `executor/` | 执行器上下文与类型 |
| `pipeline/` | 请求处理管道上下文 |
| `usage/` | 用量管理器 |

### 3.2 `sdk/auth/` — 认证抽象

| 文件 | 用途 |
|------|------|
| `interfaces.go` | 认证接口定义 |
| `manager.go` | 认证管理器 |
| `filestore.go` | 文件存储后端 |
| `store_registry.go` | 存储后端注册表 |
| `refresh_registry.go` | Token 刷新注册表 |
| `claude.go / codex.go / gemini.go / ...` | 各提供者的认证实现 |

### 3.3 `sdk/translator/` — 翻译器框架

| 文件 | 用途 |
|------|------|
| `registry.go` | 翻译器注册表 |
| `pipeline.go` | 翻译管道 |
| `types.go` | 类型定义 |
| `format.go / formats.go` | 协议格式定义 |
| `helpers.go` | 辅助函数 |
| `plugin_hooks.go` | 插件钩子 |
| `builtin/builtin.go` | 内置翻译器注册 |

### 3.4 `sdk/api/` — API 处理器

| 目录 | 用途 |
|------|------|
| `handlers/handlers.go` | 通用请求处理器 |
| `handlers/claude/` | Claude Code 专用处理器 |
| `handlers/gemini/` | Gemini / Gemini CLI 处理器 |
| `handlers/openai/` | OpenAI Chat/Responses/Images/Videos/WebSocket 处理器 |
| `management.go` | 管理 API 接口 |
| `options.go` | API 配置选项 |

### 3.5 其他 SDK 包

| 包 | 用途 |
|----|------|
| `sdk/access/` | 访问控制：Provider 注册、权限管理 |
| `sdk/config/` | SDK 配置结构 |
| `sdk/logging/` | 请求日志接口 |
| `sdk/pluginabi/` | 插件 ABI 类型定义（C ABI 兼容） |
| `sdk/pluginapi/` | 插件 API 类型定义 |
| `sdk/proxyutil/` | 代理连接工具 |

---

## 4. `test/` — 集成测试

| 文件 | 用途 |
|------|------|
| `thinking_conversion_test.go` | 思维配置转换测试 |
| `builtin_tools_translation_test.go` | 内置工具翻译测试 |
| `claude_code_compatibility_sentinel_test.go` | Claude Code 兼容性标记测试 |
| `usage_logging_test.go` | 用量日志测试 |
| `amp_management_test.go` | Amp 管理 API 测试 |
| `testdata/` | 测试数据文件 |

---

## 5. `examples/` — 使用示例

| 目录 | 用途 |
|------|------|
| `custom-provider/` | 自定义 Provider 示例 |
| `translator/` | 自定义翻译器示例 |
| `http-request/` | HTTP 请求示例 |
| `plugin/` | **插件开发示例**（Go/C/Rust 多语言），涵盖各种插件能力 |

插件示例涵盖：
- `simple/` — 最小插件
- `auth/` — 认证插件
- `executor/` — 执行器插件
- `model/` — 模型插件
- `cli/` — 命令行插件
- `management-api/` — 管理 API 插件
- `thinking/` — 思维插件
- `usage/` — 用量插件
- `protocol-format/` — 协议格式插件
- `request-translator/` / `response-translator/` — 翻译器插件
- `request-normalizer/` / `response-normalizer/` — 归一化插件
- `host-callback/` — 宿主回调插件
- `frontend-auth/` — 前端认证插件
- `codex-service-tier/` — Codex 服务层级插件

---

## 6. 配置与部署文件

| 文件 | 用途 |
|------|------|
| `config.example.yaml` | 配置模板（详细注释，包含所有可用选项） |
| `Dockerfile` | Docker 镜像构建 |
| `docker-compose.yml` | 单机 Docker Compose 编排 |
| `docker-compose.cluster.yml` | 集群部署编排 |
| `docker-build.sh` / `docker-build.ps1` | Docker 构建脚本（Linux/Windows） |

---

## 7. 请求处理流程

```
客户端请求 (OpenAI/Claude/Gemini 格式)
    │
    ▼
┌─────────────────────────────────────┐
│  Gin HTTP Server (internal/api/)    │
│  ├── API Key 认证中间件             │
│  ├── 请求日志中间件                 │
│  └── 路由分发                       │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  API Handlers (sdk/api/handlers/)   │
│  ├── OpenAI Handler                 │
│  ├── Claude Handler                 │
│  ├── Gemini Handler                 │
│  └── 解析请求体、识别模型           │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  Auth Conductor (sdk/cliproxy/auth/)│
│  ├── 凭证选择 (round-robin/fill)   │
│  ├── 会话亲和性                     │
│  └── 冷却调度                       │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  Thinking Pipeline (internal/       │
│  thinking/)                         │
│  ├── 解析后缀 (-thinking)           │
│  ├── 归一化 ThinkingConfig          │
│  └── 应用到目标提供者               │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  Translator (internal/translator/)  │
│  ├── 请求翻译 (客户端→上游协议)     │
│  └── 响应翻译 (上游协议→客户端)     │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  Executor (internal/runtime/        │
│  executor/)                         │
│  ├── 构造上游请求 (Header/Auth)     │
│  ├── 发送到 AI 提供者               │
│  └── 流式/非流式响应处理            │
└──────────────┬──────────────────────┘
               │
               ▼
         上游 AI 服务
    (Claude/OpenAI/Gemini/...)
```

---

## 8. 关键设计模式

### 8.1 协议翻译矩阵

项目实现了一个 N×N 的协议翻译矩阵，支持任意客户端协议到任意上游协议的转换：

| 客户端 ↓ \ 上游 → | Claude | Gemini | Gemini CLI | OpenAI (Chat) | OpenAI (Responses) |
|-------------------|--------|--------|------------|---------------|-------------------|
| **Antigravity** | ✅ | ✅ | - | ✅ | ✅ |
| **Claude** | - | ✅ | ✅ | ✅ | ✅ |
| **Codex** | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Gemini** | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Gemini CLI** | ✅ | ✅ | - | ✅ | ✅ |
| **OpenAI** | ✅ | ✅ | ✅ | ✅ | ✅ |

### 8.2 插件系统

通过动态库（`.so`/`.dylib`/`.dll`）加载插件，支持 Go/C/Rust 开发。插件可扩展：
- 认证提供者
- 执行器
- 模型列表
- 翻译器
- 管理 API 路由
- 命令行参数

### 8.3 热重载

通过 `fsnotify` 监控配置文件和认证文件变更，自动重载，无需重启服务。

### 8.4 多账户负载均衡

支持 Round-Robin 和 Fill-First 两种路由策略，可选会话亲和性绑定。每个账户独立冷却调度，超限自动切换。

# CLIProxyAPI 启动指南

---

## 环境要求

| 依赖 | 最低版本 | 安装方式 |
|------|---------|---------|
| Go | 1.26+ | `brew install go` (macOS) / [官网下载](https://go.dev/dl/) |
| Git | 2.x | 系统自带或 `brew install git` |

可选：
- **Docker** — 容器化部署时需要
- **PostgreSQL** — 使用 Postgres 存储后端时需要

---

## 快速启动

### 1. 克隆项目

```bash
git clone https://github.com/router-for-me/CLIProxyAPI.git
cd CLIProxyAPI
```

### 2. 创建配置文件

```bash
cp config.example.yaml config.yaml
```

### 3. 编辑配置

编辑 `config.yaml`，至少配置以下内容：

```yaml
# 服务端口（默认 8317）
port: 8317

# API 密钥（客户端访问代理时使用）
api-keys:
  - "your-api-key-here"
```

### 4. 启动服务

```bash
# 开发模式直接运行
go run ./cmd/server

# 或先编译再运行
go build -o cli-proxy-api ./cmd/server
./cli-proxy-api
```

服务启动后监听 `http://localhost:8317`。

---

## 启动参数

| 参数 | 说明 |
|------|------|
| `--config <path>` | 指定配置文件路径（默认 `config.yaml`） |
| `--tui` | 启动终端管理界面（附带在服务旁） |
| `--standalone` | 以独立 TUI 模式启动 |
| `--local-model` | 禁用远程模型列表更新 |
| `--no-browser` | 禁止自动打开浏览器 |
| `--oauth-callback-port <port>` | 指定 OAuth 回调端口 |

示例：

```bash
# 带 TUI 管理界面启动
go run ./cmd/server --tui

# 指定配置文件
go run ./cmd/server --config /path/to/config.yaml

# 本地模型模式 + 不打开浏览器
go run ./cmd/server --local-model --no-browser
```

---

## 添加 AI 账号

### 方式一：OAuth 登录（推荐）

启动服务后，通过 CLI 交互登录：

```bash
# Claude 账号登录
go run ./cmd/server  # 启动后按提示操作

# 或使用 TUI 界面管理
go run ./cmd/server --tui
```

支持的 OAuth 登录：
- **Claude Code** — Anthropic OAuth
- **OpenAI Codex** — OpenAI OAuth（含设备码流程）
- **Gemini CLI** — Google OAuth
- **Grok Build** — xAI OAuth
- **Kimi** — 月之暗面 OAuth

登录后的凭证默认存储在 `~/.cli-proxy-api/` 目录。

### 方式二：API Key 直连

在 `config.yaml` 中直接配置 API Key：

```yaml
# Gemini API Key
gemini-api-key:
  - api-key: "AIzaSy..."

# Claude API Key
claude-api-key:
  - api-key: "sk-ant-..."

# Codex API Key
codex-api-key:
  - api-key: "sk-..."

# OpenAI 兼容提供者（如 OpenRouter）
openai-compatibility:
  - name: "openrouter"
    base-url: "https://openrouter.ai/api/v1"
    api-key-entries:
      - api-key: "sk-or-..."
    models:
      - name: "anthropic/claude-3.5-sonnet"
        alias: "claude-sonnet"
```

---

## 客户端连接

服务启动后，将客户端的 API Base URL 指向代理：

### Claude Code

```bash
export ANTHROPIC_BASE_URL=http://localhost:8317
export ANTHROPIC_API_KEY=your-api-key-here
claude
```

### OpenAI / Codex CLI

```bash
export OPENAI_BASE_URL=http://localhost:8317/v1
export OPENAI_API_KEY=your-api-key-here
```

### Cursor / 其他 IDE

在设置中将 API Base URL 改为 `http://localhost:8317/v1`，填入配置的 API Key。

---

## Docker 部署

### 使用 Docker Compose

```bash
# 构建并启动
docker-compose up -d

# 查看日志
docker-compose logs -f
```

### 手动 Docker 构建

```bash
# 构建镜像
docker build -t cli-proxy-api .

# 运行容器
docker run -d \
  -p 8317:8317 \
  -v ./config.yaml:/app/config.yaml \
  -v ./auths:/app/auths \
  cli-proxy-api
```

---

## 管理面板

配置管理密钥后可使用 Web 管理面板：

```yaml
remote-management:
  allow-remote: false        # 是否允许远程访问
  secret-key: "your-secret"  # 管理密钥（首次启动后会自动哈希）
```

访问 `http://localhost:8317` 打开管理面板。

---

## 环境变量

支持通过 `.env` 文件或环境变量配置：

| 变量 | 说明 |
|------|------|
| `PGSTORE_*` | PostgreSQL 存储配置 |
| `GITSTORE_*` | Git 存储配置 |
| `OBJECTSTORE_*` | 对象存储（S3/MinIO）配置 |

在项目根目录创建 `.env` 文件即可自动加载。

---

## 常用运维命令

```bash
# 格式化代码
gofmt -w .

# 运行全部测试
go test ./...

# 运行单个测试
go test -v -run TestName ./path/to/pkg

# 编译验证（不运行）
go build -o test-output ./cmd/server && rm test-output

# 查看版本信息
./cli-proxy-api --version
```

---

## 配置热重载

服务运行期间修改 `config.yaml` 或认证文件，**无需重启**即可生效。系统会自动检测文件变更并重新加载。

---

## 故障排查

| 问题 | 解决方案 |
|------|---------|
| 端口被占用 | 修改 `config.yaml` 中的 `port` |
| OAuth 登录失败 | 检查网络代理设置（`proxy-url`），确保能访问 AI 服务 |
| 模型列表为空 | 确认已添加至少一个账号或 API Key |
| 请求超时 | 检查 `proxy-url` 配置，或设置 `nonstream-keepalive-interval` |
| 启用调试日志 | 在配置中设置 `debug: true` |

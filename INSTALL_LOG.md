# CLIProxyAPI 安装配置记录

> 记录于 2026-06-07，macOS (Apple Silicon)

---

## 一、安装 Go 环境

```bash
# 通过 Homebrew 安装 Go
brew install go

# 验证安装
go version
# 输出: go version go1.26.2 darwin/arm64
```

## 二、配置 Go 国内代理

由于默认的 `proxy.golang.org` 在国内无法访问，需设置国内镜像：

```bash
go env -w GOPROXY=https://goproxy.cn,direct
go env -w "GONOSUMDB=*"
```

## 三、创建配置文件

```bash
cd /Users/mac/CLIProxyAPI-main

# 从模板创建配置
cp config.example.yaml config.yaml
```

## 四、编辑配置文件

修改 `config.yaml` 中的以下关键项：

### 4.1 API Key（客户端访问代理用的密钥）

```yaml
api-keys:
  - "sk-cliproxy-default-key-2026"
```

> 将默认的 `your-api-key-1/2/3` 改为自定义值，否则服务会进入安全警告模式无法正常使用。

### 4.2 管理面板密钥

```yaml
remote-management:
  secret-key: "admin123"
```

> 填入后首次启动会自动哈希加密。访问管理面板时需要输入这个密钥。

### 4.3 网络代理（如需翻墙访问 AI 服务）

```yaml
proxy-url: "http://127.0.0.1:7892"
```

> 改为你本地代理工具的实际地址和端口。常见端口：
> - 青云梯: `7892`
> - Clash: `7890`
> - V2Ray: `1080`（socks5 协议用 `socks5://127.0.0.1:1080`）

查看本机代理端口的命令：
```bash
networksetup -getwebproxy Wi-Fi
```

## 五、首次启动（编译 + 下载依赖）

```bash
cd /Users/mac/CLIProxyAPI-main

# 启动服务（首次会自动下载依赖并编译，需要几分钟）
go run ./cmd/server --no-browser
```

启动成功后会看到：
```
API server started successfully on: :8317
```

### 常用启动参数

| 参数 | 说明 |
|------|------|
| `--no-browser` | 不自动打开浏览器 |
| `--tui` | 启动终端管理界面 |
| `--config <路径>` | 指定配置文件 |
| `--local-model` | 禁用远程模型列表更新 |

### 后台运行

```bash
nohup go run ./cmd/server --no-browser > /tmp/cliproxy.log 2>&1 &
```

### 停止服务

```bash
kill $(lsof -ti:8317)
```

## 六、添加 AI 账号（OAuth 登录）

```bash
# 启动 TUI 管理界面
cd /Users/mac/CLIProxyAPI-main
go run ./cmd/server --tui
```

在 TUI 中：
1. 按 `Tab` 切换到 **OAuth** 标签页
2. 选择要登录的服务（Gemini / Claude / Codex / xAI 等）
3. 按 `Enter`，浏览器会自动打开登录页面
4. 在浏览器中完成登录授权
5. 返回 TUI 看到 "Authentication successful!" 即成功

> 登录凭证自动保存在 `~/.cli-proxy-api/` 目录下。

## 七、配置 Claude Code 使用代理

### 临时生效（当前终端）

```bash
export ANTHROPIC_BASE_URL=http://localhost:8317
export ANTHROPIC_API_KEY=sk-cliproxy-default-key-2026
claude
```

### 永久生效

```bash
echo '' >> ~/.zshrc
echo '# CLIProxyAPI' >> ~/.zshrc
echo 'export ANTHROPIC_BASE_URL=http://localhost:8317' >> ~/.zshrc
echo 'export ANTHROPIC_API_KEY=sk-cliproxy-default-key-2026' >> ~/.zshrc
```

写入后**打开新终端窗口**，直接运行 `claude` 即可。

### 其他客户端（OpenAI / Codex）

```bash
export OPENAI_BASE_URL=http://localhost:8317/v1
export OPENAI_API_KEY=sk-cliproxy-default-key-2026
```

## 八、管理面板

浏览器访问 `http://127.0.0.1:8317`，输入管理密钥 `admin123` 登录。

可查看/管理：
- 认证账号状态
- API Key 管理
- 配置修改
- 请求日志

## 九、验证服务状态

```bash
# 检查服务是否运行
curl http://127.0.0.1:8317/

# 查看可用模型列表
curl -H "Authorization: Bearer sk-cliproxy-default-key-2026" http://127.0.0.1:8317/v1/models

# 检查端口占用
lsof -i :8317
```

## 十、常见问题

| 问题 | 解决方案 |
|------|---------|
| `go run` 下载依赖超时 | 设置 `go env -w GOPROXY=https://goproxy.cn,direct` |
| 启动报 example API key | 修改 `config.yaml` 中的 `api-keys` 为自定义值 |
| OAuth 登录报 unsupported_country | 配置 `proxy-url` 为本地代理地址 |
| 端口 8317 被占用 | `kill $(lsof -ti:8317)` 后重新启动 |
| 管理面板 404 | 重启服务让它重新下载管理面板资源 |
| 配置修改后不生效 | 支持热重载，但部分配置（如端口）需要重启 |

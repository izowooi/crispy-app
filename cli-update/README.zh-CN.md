# ai-cli-update

[한국어](README.md) | [English](README.en.md) | **简体中文**

每天自动将 Claude Code、Codex 和 Antigravity（agy）更新到最新版本，同时兼顾 Claude 和 ChatGPT（Codex）桌面应用。安装一次，之后无需再管。

支持 macOS 12.3 及以上版本，无需安装其他依赖。

## 安装

将以下命令粘贴到终端，不需要 `sudo`。

```bash
curl -fsSL https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/install.sh | bash
```

安装后会立即开始第一次更新，此后每天 09:30 运行。如需其他时间：

```bash
curl -fsSL https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/install.sh | bash -s -- --at 08:00
```

要升级 ai-cli-update 本身，重新运行第一条命令即可，已设定的时间和选项会保留。

## 使用

| 命令 | 作用 |
|---|---|
| `ai-cli-update` | 立即全部更新 |
| `ai-cli-update status` | 查看定时、上次成功时间和已安装版本 |
| `ai-cli-update enable --at 08:00` | 修改时间 |
| `ai-cli-update enable --no-apps` | 不更新桌面应用（恢复：`--apps`） |
| `ai-cli-update log` | 查看最近日志 |
| `ai-cli-update uninstall` | 卸载 |

如果提示 `command not found`，请使用 `~/.local/bin/ai-cli-update` 运行。

## 更新内容与方式

| 对象 | 方式 |
|---|---|
| `claude`、`codex`、`agy` | 各工具官方的 `update` 命令；通过 Homebrew 安装的则使用 `brew upgrade` |
| Claude 应用、ChatGPT（Codex）应用 | 在应用关闭时，从官方服务器下载并替换 |

- 只更新已安装的工具，不会安装新的工具。
- 多个工具同时更新，其中一个失败不影响其他工具。
- 仅在版本变化或更新失败时发送通知。
- 如果到点时 Mac 处于睡眠状态，会在唤醒后运行；如果已关机，会在下次登录时运行。
- 提示信息跟随 macOS 语言，支持中文、英文和韩文。

### 桌面应用

- **不会关闭正在运行的应用。** 两款应用都有自带的更新程序，运行期间由其自行更新。
- 下载的应用只有在开发者签名、版本和 Apple 公证全部验证通过后才会替换。替换失败时会恢复原来的应用。
- Codex 桌面应用已于 2026 年并入 ChatGPT 应用。如果只有旧的 `Codex.app`，会保留文件名并替换为新应用。
- 不处理 ChatGPT Classic 和 Gemini 应用。

## 常见问题

**会中断正在使用的 CLI 吗？**
使用官方安装方式时不会。已打开的会话会继续使用当前版本，重新打开后即为新版本。通过 npm 或 Homebrew 安装时，正在使用的文件可能被替换，请选择不工作的时间。

**看不到通知。**
请在 系统设置 > 通知 中允许“脚本编辑器”。

**提示在 App 管理中允许 bash。**
请在 系统设置 > 隐私与安全性 > App 管理 中打开 `bash`。如果不希望这样做，可用 `ai-cli-update enable --no-apps` 排除桌面应用。

**用 fnm、volta 或 mise 切换了 Node 版本。**
请重新运行 `ai-cli-update enable`。nvm 会自动跟随。

**删除某个 CLI 后收到失败通知。**
重新运行 `ai-cli-update enable`，之后只会检查当前已安装的工具。

**我在使用代理。**
请在已设置 `HTTPS_PROXY` 等环境变量的终端中安装，定时运行时也会使用这些设置。

## 开发

```bash
./install.sh      # 从本地源码安装
./tests/run.sh    # 使用模拟的 CLI 和应用测试，不涉及真实工具和网络
```

许可证：[MIT](../LICENSE)。本项目为非官方工具，与上述工具的开发商无关。

# ai-cli-update

[한국어](README.md) | **English** | [简体中文](README.zh-CN.md)

Keeps Claude Code, Codex and Antigravity (agy) on their latest versions, every day, automatically. It looks after the Claude and ChatGPT (Codex) desktop apps too. Install it once and forget about it.

Works on macOS 12.3 or later. There is nothing else to install.

## Install

Paste this into Terminal. No `sudo` needed.

```bash
curl -fsSL https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/install.sh | bash
```

The first update starts right away, then it runs every day at 09:30. To pick another time:

```bash
curl -fsSL https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/install.sh | bash -s -- --at 08:00
```

To upgrade ai-cli-update itself, run the first command again. Your time and settings are kept.

## Use

| Command | What it does |
|---|---|
| `ai-cli-update` | Update everything now |
| `ai-cli-update status` | Show the schedule, last success and installed versions |
| `ai-cli-update enable --at 08:00` | Change the time |
| `ai-cli-update enable --no-apps` | Leave desktop apps alone (undo with `--apps`) |
| `ai-cli-update log` | Show recent log entries |
| `ai-cli-update uninstall` | Remove it |

If you see `command not found`, run it as `~/.local/bin/ai-cli-update`.

## What gets updated, and how

| Target | Method |
|---|---|
| `claude`, `codex`, `agy` | Each tool's official `update` command, or `brew upgrade` if it came from Homebrew |
| Claude app, ChatGPT (Codex) app | Downloaded from the vendor's server and replaced while the app is closed |

- Only what you already have is updated. Nothing new is installed.
- Tools update in parallel, and one failure does not stop the others.
- You are notified only when a version changes or something fails.
- If the Mac was asleep at the scheduled time, it runs on wake. If it was off, it runs at your next login.
- Messages follow your macOS language: English, Korean or Chinese.

### Desktop apps

- **Open apps are never closed.** Both apps have a built-in updater, which handles updates while they are open.
- A downloaded app is installed only after its developer signature, version and Apple notarization check out. If the swap fails, the original app is put back.
- The Codex desktop app was merged into the ChatGPT app in 2026. If you only have the old `Codex.app`, it is replaced with the new app under the same file name.
- ChatGPT Classic and the Gemini app are not covered.

## FAQ

**Will it interrupt a CLI I am using?**
Not with the official installers. Open sessions keep running on their current version, and you get the new one the next time you start the CLI. npm and Homebrew installs may replace files in use, so pick a time when you are not working.

**I don't see notifications.**
Allow "Script Editor" in System Settings > Notifications.

**It told me to allow bash in App Management.**
Turn on `bash` in System Settings > Privacy & Security > App Management. If you would rather not, exclude desktop apps with `ai-cli-update enable --no-apps`.

**I switched Node versions with fnm, volta or mise.**
Run `ai-cli-update enable` again. nvm is followed automatically.

**I removed a CLI and now get failure notifications.**
Run `ai-cli-update enable` again so it checks only what is installed now.

**I am behind a proxy.**
Install from a terminal where variables such as `HTTPS_PROXY` are set, and scheduled runs will use them too.

## Development

```bash
./install.sh      # install from this checkout
./tests/run.sh    # test with fake CLIs and apps; no real tools, no network
```

License: [MIT](../LICENSE). Unofficial; not affiliated with the vendors of these tools.

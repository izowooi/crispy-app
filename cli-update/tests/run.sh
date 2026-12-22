#!/bin/bash
# Runs the updater against fake CLIs, apps, feeds and launchd. Touches no real tool and no network.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$ROOT/bin/ai-cli-update"
T=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$T"' EXIT
bad=0

exe() { mkdir -p "$(dirname "$1")"; cat >"$1"; chmod +x "$1"; }
stub() { # scenario path version action
  local f="$T/$1/$2"
  mkdir -p "$(dirname "$f")"; echo "$3" >"$f.v"
  exe "$f" <<E
#!/bin/bash
[ "\$1" = --version ] && { echo "x \$(cat '$f.v')"; exit; }
[ "\$1" = update ] || exit 9
case "$4" in fail) exit 3;; noop) ;; slow) sleep 3;; hang) sleep 7.31 & wait;; *) echo "$4" > '$f.v';; esac
E
}
npm_codex() { # scenario version action
  stub "$1" node_modules/codex/codex.js "$2" "$3"
  ln -s "$T/$1/node_modules/codex/codex.js" "$T/$1/.local/bin/codex"
}
app() { # path bundle-id version
  mkdir -p "$1/Contents"
  plutil -create xml1 "$1/Contents/Info.plist"
  plutil -insert CFBundleIdentifier -string "$2" "$1/Contents/Info.plist"
  plutil -insert CFBundleShortVersionString -string "$3" "$1/Contents/Info.plist"
  plutil -insert LSMinimumSystemVersion -string "${4:-12.0}" "$1/Contents/Info.plist"
}
app_version() { plutil -extract CFBundleShortVersionString raw -o - "$1/Contents/Info.plist"; }

scenario() {
  local b="$T/$1/.local/bin"
  mkdir -p "$T/$1/apps"
  # curl serves files from feeds/ by the last part of the URL.
  exe "$b/curl" <<E
#!/bin/bash
[ -e '$T/$1/offline' ] && exit 6
while [ \$# -gt 0 ]; do case "\$1" in -o) out=\$2; shift;; https:*) url=\$1;; esac; shift; done
[ "\$out" = /dev/null ] && exit 0
echo "\$url" >> '$T/$1/downloads'
cp "$T/feeds/\${url##*/}" "\$out"
E
  printf '#!/bin/bash\necho 0.179.0\n' | exe "$b/npm"
  printf '#!/bin/bash\n[ ! -e "%s" ]\n' "$T/$1/badsign" | exe "$b/codesign"
  printf '#!/bin/bash\n[ -e "%s" ]\n' "$T/$1/running" | exe "$b/pgrep"
  printf '#!/bin/bash\necho "$@" >> "%s"\n' "$T/$1/launchctl.log" | exe "$b/launchctl"
  printf '#!/bin/bash\n' | exe "$b/spctl"
}
cli() { # scenario [VAR=value...] -- args...
  local n=$1 v=()
  shift
  while [ "$1" != -- ]; do v+=("$1"); shift; done
  shift
  env -i HOME="$T/$n" PATH="$T/$n/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin" AI_CLI_LANG=en AI_CLI_NOTIFY=0 \
    AI_CLI_LABEL=local.ai-cli-update.test AI_CLI_NET_TRIES=1 AI_CLI_APP_DIRS="$T/$n/apps" \
    AI_CLI_BASE_PATH=/usr/bin:/bin:/usr/sbin:/sbin "${v[@]}" /bin/bash "$S" "$@"
}
run() { # scenario suffix [VAR=value...]
  local o="$T/$1.out$2" n=$1
  shift 2
  cli "$n" "$@" -- >"$o" 2>&1
  echo "exit=$?" >>"$o"
}
pass() { echo "ok    $1"; }
fail() { echo "FAIL  $1"; bad=1; }
check() { # file description expected...
  local o="$T/$1" d=$2 w ok=1
  shift 2
  for w in "$@"; do grep -qF -- "$w" "$o" || { ok=0; echo "  missing: $w"; }; done
  if [ $ok = 1 ]; then pass "$d"; else fail "$d"; sed 's/^/    /' "$o"; fi
}
expect() { # description actual wanted
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1: got '$2', wanted '$3'"; fi
}

# ------------------------------------------------------------ CLI updates
C=.local/bin/claude A=.local/bin/agy
for s in ok same fail stale missing onlycodex none lock brew brewagy hang offline; do scenario $s; done
stub ok $C 1.0.0 1.0.1; npm_codex ok 0.174.0 0.179.0; stub ok $A 1.5.31 1.6.2
stub same $C 1.0.1 noop; npm_codex same 0.179.0 noop
stub fail $C 1.0.0 fail; npm_codex fail 0.174.0 0.179.0
npm_codex stale 0.174.0 noop
npm_codex onlycodex 0.179.0 noop
stub lock $C 1.0.1 slow
stub hang $C 1.0.1 hang; stub hang $A 1.5.31 1.6.2
stub offline $C 1.0.0 1.0.1; touch "$T/offline/offline"
# The native claude is gone: an old one elsewhere must not be picked up instead.
mkdir -p "$T/missing/.local/share/claude/versions"; stub missing old/claude 0.9.0 noop
brew_stub() { # scenario wanted-arguments version-file version
  exe "$T/$1/.local/bin/brew" <<E
#!/bin/bash
[ "\$*" = "$2" ] && echo $4 > "$3"
E
}
stub brew Caskroom/claude-code/1/claude 1.0.0 fail
ln -s "$T/brew/Caskroom/claude-code/1/claude" "$T/brew/$C"
brew_stub brew "upgrade --cask claude-code" "$T/brew/Caskroom/claude-code/1/claude.v" 1.0.1
stub brewagy Caskroom/antigravity-cli/1.5,2/antigravity 1.5.0 fail
exe "$T/brewagy/$A" <<E
#!/bin/bash
AGY_CLI_DISABLE_AUTO_UPDATE="true" exec "$T/brewagy/Caskroom/antigravity-cli/1.5,2/antigravity" "\$@"
E
brew_stub brewagy "upgrade --cask antigravity-cli" "$T/brewagy/Caskroom/antigravity-cli/1.5,2/antigravity.v" 1.6.0

for s in ok same fail stale onlycodex none brew brewagy offline; do run $s "" & done
run missing "" AI_CLI_TOOLS="claude codex" AI_CLI_PATH="$T/missing/old" &
run hang "" AI_CLI_TIMEOUT=2 &
run lock "" & sleep 1; run lock 2
wait

check ok.out "all three CLIs updated" "Claude Code 1.0.0 → 1.0.1" "Codex CLI 0.174.0 → 0.179.0" "Antigravity CLI 1.5.31 → 1.6.2" exit=0
check same.out "already up to date" "Claude Code 1.0.1 (up to date)" "Codex CLI 0.179.0 (up to date)" exit=0
check fail.out "one failure does not stop the others" "Claude Code: failed (exit 3" "Codex CLI 0.174.0 → 0.179.0" exit=1
check stale.out "update claims success but changed nothing" "latest 0.179.0 was not applied" exit=1
check missing.out "a CLI in use disappeared" "Claude Code: command not found" exit=1
check onlycodex.out "only one CLI installed" "Claude Code: not installed" exit=0
check none.out "nothing installed" "nothing to update" exit=1
check brew.out "Homebrew install" "Claude Code 1.0.0 → 1.0.1" exit=0
check brewagy.out "Homebrew agy (wrapper script)" "Antigravity CLI 1.5.0 → 1.6.0" exit=0
check hang.out "hanging update is stopped, others finish" "Claude Code: timed out" "Antigravity CLI 1.5.31 → 1.6.2" exit=1
expect "no process left behind after a timeout" "$(/usr/bin/pgrep -f 'sleep 7.31')" ""
check offline.out "no network" "no network connection" exit=1
check lock.out2 "second run is refused" "already running" exit=75

# ------------------------------------------------------------ desktop apps
CL=com.anthropic.claudefordesktop OA=com.openai.codex
mkdir -p "$T/feeds" "$T/zip"
app "$T/zip/Claude.app" $CL 2.10.0; ditto -ck --keepParent "$T/zip/Claude.app" "$T/feeds/Claude-abc.zip"
app "$T/zip/ChatGPT.app" $OA 26.12.1; ditto -ck --keepParent "$T/zip/ChatGPT.app" "$T/feeds/ChatGPT.zip"
echo '{"currentRelease":"2.10.0","releases":[{"version":"2.9.0","updateTo":{"url":"https://downloads.claude.ai/x/old.zip"}},{"version":"2.10.0","updateTo":{"url":"https://downloads.claude.ai/x/Claude-abc.zip"}}]}' >"$T/feeds/RELEASES.json"
cat >"$T/feeds/appcast.xml" <<'E'
<?xml version='1.0'?><rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle"><channel>
<item><sparkle:shortVersionString>26.12.1</sparkle:shortVersionString><enclosure url="https://persistent.oaistatic.com/a/ChatGPT.zip"/><sparkle:deltas><enclosure url="https://persistent.oaistatic.com/a/x.delta"/></sparkle:deltas></item>
<item><sparkle:shortVersionString>26.1.1</sparkle:shortVersionString><enclosure url="https://persistent.oaistatic.com/a/old.zip"/></item></channel></rss>
E
cp "$T/feeds/appcast.xml" "$T/feeds/appcast-x64.xml"

for s in apps apprun appsign appnew appoff appmv apprestore; do
  scenario $s; stub $s $C 1.0.1 noop
  app "$T/$s/apps/Claude.app" $CL 2.9.0
done
app "$T/apps/apps/ChatGPT.app" com.openai.chat 1.0         # ChatGPT Classic under the same name
app "$T/apps/apps/Codex.app" $OA 26.6.1
touch "$T/apprun/running" "$T/appsign/badsign"
app "$T/appnew/apps/Claude.app" $CL 2.10.0
# shellcheck disable=SC2016
printf '#!/bin/bash\n[[ "$2" = */apps/Claude.app && "$1" = */new/* ]] && exit 1\nexec /bin/mv "$@"\n' | exe "$T/appmv/.local/bin/mv"
mkdir -p "$T/apprestore/apps/.ai-cli-update.dead/old"
mv "$T/apprestore/apps/Claude.app" "$T/apprestore/apps/.ai-cli-update.dead/old/"
for s in apps apprun appsign appnew appmv apprestore; do run $s "" & done
run appoff "" AI_CLI_APPS=0 &
wait
v() { app_version "$T/$1/apps/${2:-Claude}.app"; }

check apps.out "closed desktop apps updated" "Claude app 2.9.0 → 2.10.0" "ChatGPT (Codex) app 26.6.1 → 26.12.1" exit=0
expect "new Claude app in place" "$(v apps)" 2.10.0
expect "ChatGPT Classic is not touched" "$(v apps ChatGPT)" 1.0
check apprun.out "open app is left alone" "app is open" exit=0
expect "open app keeps its version" "$(v apprun)" 2.9.0
check appsign.out "bad signature is rejected" "signature check failed" exit=1
expect "rejected app is not installed" "$(v appsign)" 2.9.0
check appnew.out "current app is not downloaded" "Claude app 2.10.0 (up to date)" exit=0
expect "no download when current" "$(grep -c zip "$T/appnew/downloads")" 0
expect "--no-apps skips apps" "$(grep -c app "$T/appoff.out")" 0
check appmv.out "failed swap is reported" "App Management" exit=1
expect "failed swap is rolled back" "$(v appmv)" 2.9.0
expect "app lost in a killed swap is restored and updated" "$(v apprestore)" 2.10.0
expect "no staging folders left" "$(find "$T"/*/apps -maxdepth 1 -name '.ai-cli-update.*')" ""

# ------------------------------------------------------------ schedule
scenario sched; stub sched $C 1.0.0 1.0.1; stub sched $A 1.5.31 noop
P="$T/sched/Library/LaunchAgents/local.ai-cli-update.test.plist"
key() { plutil -extract "$1" raw -o - "$P"; }
for t in 9:30 24:00 ""; do cli sched -- enable --at "$t" >/dev/null 2>&1; expect "time '$t' refused" $? 2; done
cli sched HTTPS_PROXY=http://proxy:1 -- enable >"$T/sched.out" 2>&1; echo "exit=$?" >>"$T/sched.out"
check sched.out "enabled at the default time" "every day at 09:30" "claude agy" exit=0
expect "proxy is kept for launchd" "$(key EnvironmentVariables.HTTPS_PROXY)" http://proxy:1
expect "plist is private" "$(stat -f %Lp "$P")" 600
plutil -lint -s "$P" && pass "plist is valid" || fail "plist is valid"
cli sched -- enable --at 08:05 --no-apps >/dev/null
expect "time changed" "$(key StartCalendarInterval.Hour):$(key StartCalendarInterval.Minute)" 8:5
cli sched -- enable >/dev/null
expect "re-enabling keeps time and options" "$(key StartCalendarInterval.Hour):$(key StartCalendarInterval.Minute) $(key EnvironmentVariables.AI_CLI_APPS)" "8:5 0"

cli sched -- update --scheduled >"$T/s1"
expect "missed day is caught up" "$(grep -c '1.0.0 → 1.0.1' "$T/s1")" 1
cli sched -- update --scheduled >"$T/s2"
expect "already done today: nothing runs" "$(wc -c <"$T/s2" | tr -d ' ')" 0
echo $(($(date +%s) - 90000)) >"$T/sched/.local/state/ai-cli-update/last-success"
cli sched -- update --scheduled >"$T/s3"
expect "a day later it runs again" "$(grep -c 'Claude Code' "$T/s3")" 1
cli sched -- status >"$T/s4"; check s4 "status" "daily at 08:05" "1.0.1" "1.5.31"
cp "$S" "$T/sched/.local/bin/ai-cli-update"
cli sched -- uninstall >/dev/null
expect "uninstall removes everything but the log" \
  "$(ls "$P" "$T/sched/.local/bin/ai-cli-update" "$T/sched/.local/state/ai-cli-update" 2>/dev/null)$(ls "$T/sched/Library/Logs")" ai-cli-update.log

for l in ko-KR:사용법 zh-Hans-CN:用法 en-US:Usage fr-FR:Usage; do
  expect "language ${l%%:*}" "$(cli sched AI_CLI_LANG="${l%%:*}" -- help | grep -cF "${l#*:}")" 1
done

[ $bad = 0 ] && echo "all passed"
exit $bad

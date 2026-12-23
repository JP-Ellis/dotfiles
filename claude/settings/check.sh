#!/usr/bin/env bash
# Render both Claude settings overlays with dotter and check the result.
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/.dotter" "$tmp/claude"
cp -R "$repo/claude/settings" "$tmp/claude/settings"

cat >"$tmp/.dotter/global.toml" <<EOF
[check.files]
"claude/settings/work.json" = { target = "$tmp/work.json", type = "template" }
"claude/settings/personal.json" = { target = "$tmp/personal.json", type = "template" }
EOF

render() {
  printf 'packages = ["check"]\n[variables]\nhugvik-port-work = "%s"\nhugvik-port-personal = "%s"\n' \
    "$1" "$2" >"$tmp/.dotter/local.toml"
  (cd "$tmp" && dotter deploy -q)
}

expect() {
  local name="$1" filter="$2"
  jq -e "$filter" "$tmp/$name.json" >/dev/null || {
    echo "check: $name.json fails: $filter" >&2
    exit 1
  }
}

canonical() {
  diff <(jq . "$tmp/$1.json") "$tmp/$1.json" || {
    echo "check: $1.json differs from its jq formatting" >&2
    exit 1
  }
}

render 7881 7882
for name in work personal; do
  canonical "$name"
  expect "$name" '.attribution.commit == "Assisted-by: Claude Code:{{claude:model}}"'
  expect "$name" '.model == "opus"'
  expect "$name" '.enabledPlugins | .["datadog@claude-plugins-official"] == false
    and .["slack@claude-plugins-official"] == false'
  expect "$name" '.hooks.PreToolUse[0].hooks[0].command == "rtk hook claude"'
done
expect work '[.. | .url? // empty] | unique == ["http://127.0.0.1:7881/hook"]'
expect personal '[.. | .url? // empty] | unique == ["http://127.0.0.1:7882/hook"]'
expect work '.enabledPlugins | has("grafana-airbud@synced")'
expect personal '.enabledPlugins | has("grafana-airbud@synced") | not'
expect work 'has("claudeMdExcludes")'
for name in work personal; do
  expect "$name" '.modelSettings | with_entries(select(.key | startswith("claude-")))
    | length > 0 and all(.[]; .autoCompactWindow == "auto")'
done
expect personal 'has("claudeMdExcludes") | not'

render "" ""
for name in work personal; do
  canonical "$name"
  expect "$name" '[.. | strings | select(test("127.0.0.1"))] == []'
done

echo "check: ok"

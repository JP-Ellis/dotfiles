#!/usr/bin/env bash
set -euo pipefail

# MARK: Submodule-backed skill assets
# Dotter recurses into directory entries, so a submodule mapped in global.toml
# would have its .git internals symlinked file by file. Link the directory here
# instead, and make sure the submodule is checked out first.

repo_root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"

link_dir() {
  local rel="$1" dest="$2"
  local src="$repo_root/$rel"

  if [ -L "$dest" ]; then
    [ "$(readlink "$dest")" = "$src" ] && return 0
    rm "$dest"
  elif [ -e "$dest" ]; then
    echo "post_deploy: $dest exists and is not a symlink; leaving it alone" >&2
    return 0
  fi

  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
}

link_submodule_dir() {
  local rel="$1" dest="$2"

  if [ ! -e "$repo_root/$rel/index.rst" ]; then
    git -C "$repo_root" submodule update --init -- "$rel" ||
      {
        echo "post_deploy: could not init submodule $rel" >&2
        return 0
      }
  fi

  link_dir "$rel" "$dest"
}

link_submodule_dir \
  "claude/skills/diataxis/diataxis-documentation-framework" \
  "$HOME/.claude/skills/diataxis/diataxis-documentation-framework"

# The `claude-personal` package deploys the rest of this skill.
if [ -d "$HOME/.claude-personal/skills/diataxis" ]; then
  link_submodule_dir \
    "claude/skills/diataxis/diataxis-documentation-framework" \
    "$HOME/.claude-personal/skills/diataxis/diataxis-documentation-framework"
fi

# MARK: Neovim configuration
# Neovim writes lazy-lock.json and lazyvim.json into its own config directory, and
# new plugin files accumulate there. Dotter's per-file recursion would leave those
# writes outside the repository, so link the directory whole.

link_dir "nvim" "$HOME/.config/nvim"

# MARK: GnuPG home permissions
# Dotter creates the directory with the default umask, and gpg warns about any
# homedir that other users can read.

[ -d "$HOME/.local/share/gnupg" ] && chmod 700 "$HOME/.local/share/gnupg"

# MARK: macOS environment LaunchAgent
# Re-bootstraps the agent that publishes environment.d to launchd, so a changed
# .conf reaches newly launched apps without a logout. me.jpellis.gnupghome set
# GNUPGHOME alone before this agent covered all of environment.d; booting it
# out clears it from sessions that loaded it before its plist was removed.

bootstrap_environment() {
  local plist domain
  plist="$HOME/Library/LaunchAgents/me.jpellis.environment.plist"
  domain="gui/$(id -u)"

  [ "$(uname -s)" = "Darwin" ] || return 0
  launchctl bootout "$domain/me.jpellis.gnupghome" 2>/dev/null || true

  if [ ! -f "$plist" ]; then
    echo "post_deploy: $plist not deployed; skipping LaunchAgent bootstrap" >&2
    return 0
  fi

  launchctl bootout "$domain/me.jpellis.environment" 2>/dev/null || true
  launchctl bootstrap "$domain" "$plist"
}

bootstrap_environment

# MARK: macOS gpg-agent LaunchAgent
# Registers the LaunchAgent deployed by the `gpg` package, and retires Apple's
# ssh-agent job. The latter matters because it declares its socket with
# SecureSocketWithKey, so launchd stamps SSH_AUTH_SOCK across the whole login
# session and races whatever gpg-agent publishes. Keychain-backed ssh keys go
# away with it; gpg-agent holds the keys here instead.
#
# Only `disable` is used: SIP forbids booting out a system LaunchAgent, so the
# already-running instance survives until the next login. That is harmless —
# the LaunchAgent's own `launchctl setenv` takes precedence in the meantime.

bootstrap_gpg_agent() {
  local plist domain
  plist="$HOME/Library/LaunchAgents/me.jpellis.gpg-agent.plist"
  domain="gui/$(id -u)"

  [ "$(uname -s)" = "Darwin" ] || return 0
  if [ ! -f "$plist" ]; then
    echo "post_deploy: $plist not deployed; skipping LaunchAgent bootstrap" >&2
    return 0
  fi

  launchctl disable "$domain/com.openssh.ssh-agent" 2>/dev/null || true

  # Re-bootstrap so an edited plist takes effect without a logout.
  launchctl bootout "$domain/me.jpellis.gpg-agent" 2>/dev/null || true
  launchctl bootstrap "$domain" "$plist"
}

bootstrap_gpg_agent

# MARK: macOS rustic launcher
# Builds the app the rustic LaunchAgents start, then reloads the agents so an
# edited plist takes effect without a logout. The ad-hoc signature ties macOS
# privacy grants to this exact build, so the app is rebuilt only when its
# sources change; each rebuild prompts for them again.

build_rustic_launcher() {
  local src app domain job plist
  src="$repo_root/rustic/launcher"
  app="$HOME/Applications/RusticScheduled.app"
  domain="gui/$(id -u)"

  [ "$(uname -s)" = "Darwin" ] || return 0
  [ -f "$HOME/Library/LaunchAgents/me.jpellis.rustic-backup.plist" ] || return 0

  if ! command -v rustc >/dev/null 2>&1; then
    echo "post_deploy: rustc not found; skipping $app" >&2
    return 0
  fi

  if ! cmp -s "$src/main.rs" "$app/Contents/Resources/main.rs" ||
    ! cmp -s "$src/Info.plist" "$app/Contents/Info.plist"; then
    rm -rf "$app"
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    cp "$src/Info.plist" "$app/Contents/Info.plist"
    cp "$src/main.rs" "$app/Contents/Resources/main.rs"
    rustc --edition 2024 -C opt-level=2 -o "$app/Contents/MacOS/rustic-scheduled" "$src/main.rs"
    codesign --force --sign - "$app"
    echo "post_deploy: rebuilt $app; approve its privacy prompts on the next run" >&2
  fi

  for job in backup check prune; do
    plist="$HOME/Library/LaunchAgents/me.jpellis.rustic-$job.plist"
    # bootout kills a running job, and a prune cut off mid-repack damages the
    # repository, so a running job keeps its old plist until the next deploy.
    if launchctl print "$domain/me.jpellis.rustic-$job" 2>/dev/null | grep -q 'state = running'; then
      echo "post_deploy: me.jpellis.rustic-$job is running; not reloading it" >&2
      continue
    fi
    launchctl bootout "$domain/me.jpellis.rustic-$job" 2>/dev/null || true
    launchctl bootstrap "$domain" "$plist"
  done
}

build_rustic_launcher

# MARK: macOS yabai and skhd services
# `--start-service` writes each tool's LaunchAgent and bootstraps it; neither
# needs sudo. Both need Accessibility access, which macOS grants only through
# System Settings, so a first start prints where to grant it. skhd reloads
# skhdrc on change; yabai reads yabairc only at start.
#
# sudo applies only to yabai's scripting addition, which also requires SIP to
# be partially disabled. This config runs without it, so the `sticky` and
# `pip` toggles in skhdrc are inert.

start_wm_service() {
  local name="$1" label="$2" domain
  domain="gui/$(id -u)"

  [ "$(uname -s)" = "Darwin" ] || return 0
  [ -e "$HOME/.config/$name/${name}rc" ] || return 0

  if ! command -v "$name" >/dev/null 2>&1; then
    echo "post_deploy: $name not found; skipping its service" >&2
    return 0
  fi

  launchctl print "$domain/$label" >/dev/null 2>&1 && return 0

  "$name" --start-service
  echo "post_deploy: started $name; grant it Accessibility in System Settings → Privacy & Security, then run \`$name --restart-service\`" >&2
}

start_wm_service yabai com.asmvik.yabai
start_wm_service skhd com.koekeishiya.skhd

# MARK: Claude settings drift
# Dotter skips a settings file the app has rewritten. Its cache holds the last
# render, so this diff shows only the app's changes.

report_claude_drift() {
  local name="$1" live="$2"
  local cache="$repo_root/.dotter/cache/claude/settings/$name.json"

  [ -f "$cache" ] && [ -f "$live" ] || return 0
  cmp -s "$cache" "$live" && return 0

  {
    echo "post_deploy: $live has app changes; copy them into claude/settings/$name.json or shared/"
    diff -u "$cache" "$live" || true
  } >&2
}

report_claude_drift work "$HOME/.claude/settings.json"

if [ -d "$HOME/.claude-personal" ]; then
  report_claude_drift personal "$HOME/.claude-personal/settings.json"
else
  report_claude_drift personal "$HOME/.claude/settings.json"
fi

# shellcheck shell=zsh

## ls substitution
if _has eza; then
  alias ls='eza --group-directories-first --git --binary'
  alias li='ls --git-ignore'
  alias l='ls --oneline --all'
  alias ll='ls --long --header'
  alias lr='ll --tree'
  alias la='ll --all'
  alias lx='ll --sort=extension'
  alias lb='ll --sort=size'
  alias lc='ll --sort=created --time=created'
  alias lm='ll --sort=modified --time=modified'
  alias lt='lm'
  alias sl=ls
else
  alias ls='ls --group-directories-first --color=auto'
  alias l='ls -1 --almost-all'
  alias ll='ls -l --human-readable'
  alias lr='ll --recursive'
  alias la='ll --almost-all'
  alias lx='ll --sort=extension'
  alias lb='ll --sort=size'
  alias lc='ll --sort=time --time=created'
  alias lm='ll --sort=time --time=modified'
  alias lt='lm'
  alias sl=ls
fi

## find substitution
if _has bfs; then
  alias find=bfs
fi

## Claude Code — the dotter `claude-personal` package creates ~/.claude-personal
## on machines where the default ~/.claude belongs to a work account.
if [[ -d "${HOME}/.claude-personal" ]]; then
  alias pclaude='CLAUDE_CONFIG_DIR="${HOME}/.claude-personal" claude'
fi

## Docker/Podman — interactive shells only (not in profile)
if _has podman && ! _has docker; then
  alias docker=podman
fi
if _has podman-compose && ! _has docker-compose; then
  alias docker-compose=podman-compose
fi

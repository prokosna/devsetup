# devsetup

Setup scripts, dotfiles and coding-agent config for my Ubuntu 24.04 desktop.

## Usage

```sh
./install.sh base desktop zsh dev docker system agents   # any subset, in order
./configure.sh                                           # link dotfiles and agent config (-n: dry run)
```

| Profile | Installs |
|---|---|
| `base` | Headless CLI and build essentials |
| `desktop` | GUI-only packages (vim-gtk3, fcitx5-mozc) |
| `zsh` | zsh, oh-my-zsh and plugins |
| `dev` | uv, pnpm + Node.js LTS, Rust |
| `docker` | Docker Engine |
| `system` | System inspection and network tools |
| `agents` | Claude Code, Paseo |

`configure.sh` symlinks these into `$HOME` and moves anything it replaces to `~/.local/state/devsetup/backups/`:

| Repo | Target |
|---|---|
| `dotfiles/zsh/zshrc` | `~/.zshrc` |
| `dotfiles/git/ignore` | `~/.config/git/ignore` |
| `agents/AGENTS.md` | `~/.config/agents/AGENTS.md`, `~/.gemini/AGENTS.md` |
| `agents/claude/CLAUDE.md` | `~/.claude/CLAUDE.md` (imports `AGENTS.md`) |
| `agents/skills/*` | `~/.claude/skills/*` |

It also copies `dotfiles/shell/env.example` to `~/.config/shell/env` if missing, loads that file from `~/.bashrc`, and merges `agents/claude/settings.base.json` into `~/.claude/settings.json`.

## Host-local files

Keep these out of the repo:

- `~/.config/shell/env`: PATH and environment shared by bash and zsh
- `~/.zshrc.local`: zsh-only host-specific lines
- `~/.claude/settings.json`: permissions and other settings that Claude Code writes itself

Third-party skills: see [agents/third-party-skills.md](agents/third-party-skills.md).

# AGENTS.md — awesome-term Development Guide

## Project Overview

**awesome-term** is an automated terminal environment setup toolkit for Ubuntu 24.04/Zsh, delivering a one-command installation that configures modern CLI tools, fonts, shell themes, and terminal multiplexing.

**Core value**: Transforms legacy commands (`ls`, `cat`, `grep`, `cd`) into modern, faster alternatives with syntax highlighting, icons, and intelligent behavior.

### Key Components
| Component | Purpose | Key Script |
|-----------|---------|-----------|
| CLI tools | lsd, bat, fd, ripgrep, zoxide, fzf, delta | `install_tools.sh` |
| Terminal | Alacritty GPU-accelerated terminal | `config_alacritty.sh` |
| Font | JetBrainsMono Nerd Font for icons | `install_tools.sh` |
| Shell theme | Starship prompt engine | `install_tools.sh` |
| Multiplexer | Zellij (tmux alternative) | `install_tools.sh` |
| Shell config | Bash/Zsh initialization hooks | `install.sh` + shell integration |

---

## Architecture & Script Design

### Design Patterns

1. **Idempotent**: Scripts can be run multiple times safely. Already-installed tools are skipped or checked for updates.
2. **Modular**: Each component can be installed/configured independently.
3. **Mode-driven**: `install.sh` supports three modes:
   - **Interactive** (`-i`): User selects components via menu
   - **Auto** (`--all`): Install everything
   - **Term-only** (`--term alacritty`): Configure terminal only

4. **Shell-agnostic options**: Scripts detect target shell via `--shell bash|zsh` and apply configs to the right dotfiles.

### Script Hierarchy
```
install.sh (entry point, mode dispatcher)
├── install_tools.sh (installs via apt, cargo, etc.)
├── config_alacritty.sh (terminal config generation)
└── uninstall.sh (cleanup)

Shell config integration:
└── ~/.config/{bash,zsh}/extras (sourced by .bashrc/.zshrc)
```

---

## Development Setup & Workflow

### Quick Start for Contributors

```bash
# Run unit tests (no sudo, no side effects, 41 cases)
bash tests/test_install.sh

# Run scripts in dry-run / preview mode (check logic without installing)
bash -x shell/install.sh -i

# Test specific component
bash -x shell/install_tools.sh 2>&1 | head -50

# Validate script syntax
bash -n shell/install.sh
bash -n shell/install_tools.sh
bash -n shell/config_alacritty.sh

# Test idempotency (run twice, should skip on second)
./shell/install.sh --all
./shell/install.sh --all
```

### Key Directories & Files

| Path | Purpose |
|------|---------|
| `shell/install.sh` | Main entry, argument parsing, mode dispatch |
| `shell/install_tools.sh` | Tool installation (apt, cargo, wget downloads) |
| `shell/config_alacritty.sh` | Terminal config generation + Zellij setup |
| `shell/uninstall.sh` | Cleanup and package removal |
| `README.md` | User-facing documentation (869 lines) |
| `.gitignore` | Excludes `.claude/` directory |

### Important Conventions

1. **Error handling**: All scripts use `set -euo pipefail` to fail fast and explicitly.
2. **Variables**: Uppercase for internal state (e.g., `SCRIPT_DIR`, `SHELL_TYPE`), lowercase for functions.
3. **Output**: Structured via clear section headers with visual separators:
   ```bash
   # ════════════════════════════════════════════
   #  Section Name
   # ════════════════════════════════════════════
   ```
4. **Language**: Chinese comments and user-facing text (project is targeted at Chinese users).
5. **Functions**: Modular, single-purpose functions; avoid nested complexity.
6. **Documentation**: Heavy use of inline comments; see README.md for all config details.

---

## Common Tasks & Testing

### Testing Installation
```bash
# Test interactive mode (won't install without confirmation)
bash -x shell/install.sh -i

# Simulate full install on a test system
docker run -it ubuntu:24.04 bash -c "
  apt update && apt install -y git sudo
  git clone <repo> && cd awesome-term
  ./shell/install.sh --all
"

# Verify tools are accessible
which lsd && lsd --version
which bat && batcat --version
which fd && fdfind --version
which rg && rg --version
which z && zoxide --version
```

### Adding a New Tool
1. Add installation logic to `install_tools.sh` (detection + apt/cargo install)
2. Add alias/config to appropriate shell integration in `config_alacritty.sh` or new extras file
3. Document in README.md under "日常命令速查" and usage examples
4. Test idempotency (run twice, should skip on second run)

### Modifying Shell Config
1. Shell extras are sourced from `~/.config/{bash,zsh}/extras`
2. Changes should be idempotent (check `if` conditions before adding)
3. Remember to handle **both Bash and Zsh** (use `--shell` parameter in testing)

---

## Key Design Decisions & Gotchas

### Why .local/bin and .config/?
- **`.local/bin`**: User-installed binaries (no `sudo` needed, persists across package manager updates)
- **`.config/`**: Follows XDG Base Directory spec (tooling expects this location)

### Font Installation Workaround
- Alacritty requires exact font name matching; script validates via `fc-list` post-install
- Font failures are non-fatal (Alacritty silently falls back to system default)

### Zellij + Alacritty Interaction
- Zellij runs as Alacritty's shell: `[terminal.shell] program = "zellij"`
- This means `Ctrl+Shift+Z` shortcuts sometimes conflict; documented in README.md § 2.10

### fzf Version Dependency
- Auto-completion requires fzf ≥ 0.48.0; script checks and falls back gracefully
- Homebrew may install different version than apt; script handles both

### Shell Detection
- Script infers shell from `$SHELL` env var or `--shell` parameter
- If user hasn't run `chsh`, `.bashrc`/`.zshrc` may not execute on login; documented in § 3.2

---

## Testing Checklist

When adding features or fixing bugs:

- [ ] Script passes `bash -n` (syntax check)
- [ ] Runs without errors on fresh Ubuntu 24.04 VM
- [ ] Idempotent: running twice doesn't break or duplicate configs
- [ ] Both `bash` and `zsh` modes tested (use `--shell zsh`)
- [ ] Uninstall script removes exactly what was added
- [ ] README.md updated if UI/behavior changes
- [ ] Existing tool aliases still work as documented
- [ ] Handles missing dependencies gracefully (e.g., no Homebrew)

---

## References & External Docs

- **Alacritty**: https://alacritty.org/config-alacritty.html
- **Starship**: https://starship.rs/config/
- **Zellij**: https://zellij.dev/documentation/
- **fzf**: https://github.com/junegunn/fzf#usage
- **ripgrep**: https://github.com/BurntSushi/ripgrep/blob/master/GUIDE.md
- **zoxide**: https://github.com/ajeetdsouza/zoxide#readme
- **XDG Base Directory**: https://specifications.freedesktop.org/basedir-spec/basedir-spec-latest.html

---

## Tips for AI Agents

1. **When adding tools**: Check if it's available via `apt`, `cargo`, or direct download; handle version checks.
2. **When modifying configs**: Remember `~/.bashrc` and `~/.zshrc` differ slightly; test both.
3. **Shell functions vs. aliases**: zoxide uses dynamic functions (`eval "$(zoxide init bash)"`), not simple aliases. Preserve this pattern.
4. **Documentation debt**: README.md is the source of truth for user-facing behavior. Update it first, then code.
5. **Error messages**: Use clear, actionable Chinese error text (e.g., "检查 Alacritty 配置..." not cryptic codes).

#!/bin/bash
set -euo pipefail

trap 'echo "❌ 错误发生在第 $LINENO 行: $BASH_COMMAND"; exit 1' ERR

echo "╔══════════════════════════════════════════════╗"
echo "║    🚀  Alacritty 终端环境一键配置脚本        ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

echo "将安装如下工具，并进行相关配置："

cat << 'EOF'
📦  lsd        ls 增强版，彩色 + 图标
📄  bat        cat 增强版，语法高亮 + 行号
🔍  fd         find 增强版，更快更智能
🔎  ripgrep    grep 增强版，极速代码搜索
🧭  zoxide     cd 增强版，智能目录跳转
📊  delta      git diff 高亮，侧边对比 + 行号
🚀  zellij     终端多窗口管理（tmux 替代）
🎨  starship   极简 prompt 主题
✨  fzf        通用模糊搜索神器
🔤  JetBrainsMono Nerd Font  编程字体，图标支持
📦  unzip       解压工具，用于安装字体

EOF

read -rp "是否继续安装？[Y/n] " confirm
confirm="${confirm:-Y}"
case "$confirm" in
    [Yy]*|"") ;;
    *) echo ""
       echo "❌ 已取消"
       exit 0 ;;
esac

echo ""

# ════════════════════════════════════════════
#  变量定义
# ════════════════════════════════════════════
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
ALACRITTY_CONFIG="$XDG_CONFIG_HOME/alacritty/alacritty.toml"
STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship.toml"
BASH_EXTRAS="$XDG_CONFIG_HOME/bash/extras"
USER_BIN="$HOME/.local/bin"

mkdir -p "$USER_BIN" "$XDG_CONFIG_HOME/alacritty" "$XDG_CONFIG_HOME/bash"

# ════════════════════════════════════════════
#  1. 安装系统依赖
# ════════════════════════════════════════════
echo "─── [1/10] 📦 安装系统依赖 ───"
sudo apt update && sudo apt install -y lsd bat fd-find ripgrep zoxide git-delta unzip

# ════════════════════════════════════════════
#  2. 安装 fzf
# ════════════════════════════════════════════
echo "─── [2/10] 🔍 安装 fzf ───"

if command -v brew &> /dev/null; then
    if ! brew list fzf &> /dev/null; then
        echo "  ⤵ 通过 Homebrew 安装..."
        brew install fzf
    else
        echo "  ✓ 已通过 Homebrew 安装"
    fi
else
    if ! command -v fzf &> /dev/null; then
        echo "  ⤵ 通过 apt 安装..."
        sudo apt install -y fzf
    else
        echo "  ✓ 已通过 apt 安装"
    fi
fi

# ════════════════════════════════════════════
#  3. 安装 Zellij
# ════════════════════════════════════════════
echo "─── [3/10] 🪟 安装 Zellij ───"

get_zellij_version() {
    local version
    version=$("$1" --version 2>/dev/null | awk '{print $2}')
    if [[ "$version" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "$version"
    elif [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "v$version"
    else
        echo ""
    fi
}

# 检测系统架构
ARCH=$(uname -m)
case "$ARCH" in
    x86_64)  ZELLIJ_ARCH="x86_64-unknown-linux-musl" ;;
    aarch64) ZELLIJ_ARCH="aarch64-unknown-linux-musl" ;;
    *)
        echo "  ⚠ 不支持的架构: $ARCH，尝试使用 x86_64"
        ZELLIJ_ARCH="x86_64-unknown-linux-musl"
        ;;
esac

# 获取远程最新版本号
ZELLIJ_REMOTE_VERSION=$(curl -s --fail https://api.github.com/repos/zellij-org/zellij/releases/latest | grep -oE '"tag_name": *"[^"]*"' | cut -d'"' -f4 || true)
if [ -z "$ZELLIJ_REMOTE_VERSION" ]; then
    echo "  ⚠ 无法获取最新版本，使用 v0.44.3"
    ZELLIJ_REMOTE_VERSION="v0.44.3"
fi

if [ -f "$USER_BIN/zellij" ]; then
    ZELLIJ_LOCAL_VERSION=$(get_zellij_version "$USER_BIN/zellij")
    if [ -z "$ZELLIJ_LOCAL_VERSION" ]; then
        echo "  ⚠ 无法解析本地版本，跳过更新"
    elif [ "$ZELLIJ_REMOTE_VERSION" != "$ZELLIJ_LOCAL_VERSION" ]; then
        echo "  ⤵ 更新: $ZELLIJ_LOCAL_VERSION → $ZELLIJ_REMOTE_VERSION"
        wget -qO- "https://github.com/zellij-org/zellij/releases/download/${ZELLIJ_REMOTE_VERSION}/zellij-${ZELLIJ_ARCH}.tar.gz" | tar -xzv -C "$USER_BIN/"
        chmod +x "$USER_BIN/zellij"
    else
        echo "  ✓ 已是最新版本 ($ZELLIJ_LOCAL_VERSION)"
    fi
else
    echo "  ⤵ 下载最新版本..."
    wget -qO- "https://github.com/zellij-org/zellij/releases/download/${ZELLIJ_REMOTE_VERSION}/zellij-${ZELLIJ_ARCH}.tar.gz" | tar -xzv -C "$USER_BIN/"
    chmod +x "$USER_BIN/zellij"
fi

ZELLIJ_PATH="$USER_BIN/zellij"

# ════════════════════════════════════════════
#  4. 安装 Starship
# ════════════════════════════════════════════
echo "─── [4/10] 🚀 安装 Starship ───"

if [ -f "$USER_BIN/starship" ]; then
    STARSHIP_LOCAL_VERSION=$("$USER_BIN/starship" --version 2>/dev/null | head -n1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' || echo "")
    if [ -z "$STARSHIP_LOCAL_VERSION" ]; then
        echo "  ⚠ 无法解析本地版本，跳过更新"
    else
        STARSHIP_REMOTE_VERSION=$(curl -s --fail https://api.github.com/repos/starship/starship/releases/latest | grep -oE '"tag_name": *"[^"]*"' | cut -d'"' -f4 | sed 's/^v//' || true)
        if [ -z "$STARSHIP_REMOTE_VERSION" ]; then
            echo "  ⚠ 无法获取远程版本，跳过更新"
        elif [ "$STARSHIP_REMOTE_VERSION" != "$STARSHIP_LOCAL_VERSION" ]; then
            echo "  ⤵ 更新: $STARSHIP_LOCAL_VERSION → $STARSHIP_REMOTE_VERSION"
            curl -sS https://starship.rs/install.sh | sh -s -- --yes --bin-dir "$USER_BIN"
        else
            echo "  ✓ 已是最新版本 ($STARSHIP_LOCAL_VERSION)"
        fi
    fi
else
    echo "  ⤵ 下载最新版本..."
    curl -sS https://starship.rs/install.sh | sh -s -- --yes --bin-dir "$USER_BIN"
fi

# ════════════════════════════════════════════
#  5. 安装 Nerd Font
# ════════════════════════════════════════════
echo "─── [5/10] 🔤 安装 JetBrainsMono Nerd Font ───"
if fc-list | grep -i "JetBrainsMono" > /dev/null; then
    echo "  ✓ 字体已存在"
else
    echo "  ⤵ 下载并安装..."
    FONT_DIR="$HOME/.local/share/fonts/JetBrainsMono"
    mkdir -p "$FONT_DIR"
    # 获取 Nerd Fonts 最新版本号
    NERD_FONT_VERSION=$(curl -s --fail https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest | grep -oE '"tag_name": *"[^"]*"' | cut -d'"' -f4 || true)
    if [ -z "$NERD_FONT_VERSION" ]; then
        echo "  ⚠ 无法获取最新版本，使用 v3.4.0"
        NERD_FONT_VERSION="v3.4.0"
    fi
    wget -q "https://github.com/ryanoasis/nerd-fonts/releases/download/${NERD_FONT_VERSION}/JetBrainsMono.zip" -O /tmp/JetBrainsMono.zip
    unzip -q /tmp/JetBrainsMono.zip -d "$FONT_DIR"
    fc-cache -f
    rm /tmp/JetBrainsMono.zip
    echo "  ✓ 安装完成"
    # 校验字体族名是否正确注册
    if ! fc-list | grep -i "JetBrainsMono Nerd Font Mono" > /dev/null; then
        echo "  ⚠ 字体 JetBrainsMono Nerd Font Mono 未在 fontconfig 中注册"
        echo "      Alacritty 可能无法使用该字体，请检查安装路径"
    fi
fi

# ════════════════════════════════════════════
#  6. 配置 Alacritty
# ════════════════════════════════════════════
echo "─── [6/10] ⚙️  生成 Alacritty 配置 ───"
cat > "$ALACRITTY_CONFIG" << TOMLEOF
[general]
live_config_reload = true

[env]
TERM = "xterm-256color"

[window]
padding = { x = 18, y = 18 }
opacity = 0.92
decorations = "none"
dynamic_title = true
startup_mode = "Maximized"

[font]
size = 18.0
[font.normal]
family = "JetBrainsMono Nerd Font Mono"
style = "Regular"
[font.bold]
family = "JetBrainsMono Nerd Font Mono"
style = "Bold"

[colors.primary]
background = "0x1e1e2e"
foreground = "0xcdd6f4"

[selection]
save_to_clipboard = true      # 选中即自动复制到剪贴板
copy_clipboard = "system"      # 复制目标：system（系统剪贴板）/ primary（X11 主选择缓冲区）

[mouse]
bindings = [
  { mouse = "WheelUp",   mods = "Shift", action = "IncreaseFontSize" },
  { mouse = "WheelDown", mods = "Shift", action = "DecreaseFontSize" },
  { mouse = "Right",     mods = "Shift", action = "Paste" }
]

[keyboard]
bindings = [
  { key = "Key0", mods = "Control", action = "ResetFontSize" },
  { key = "C",    mods = "Control|Shift", action = "Copy" },
  { key = "V",    mods = "Control|Shift", action = "Paste" }
]

[scrolling]
history = 100000
multiplier = 3

[terminal.shell]
program = "bash"
args = ["-c", "$ZELLIJ_PATH"]
TOMLEOF

echo "  ✓ 配置已写入 $ALACRITTY_CONFIG"

# ════════════════════════════════════════════
#  7. 配置 Starship 主题
# ════════════════════════════════════════════
echo "─── [7/10] 🎨 配置 Starship 主题 ───"
if starship preset catppuccin-powerline -o "$STARSHIP_CONFIG" 2>/dev/null; then
    # 启用 line_break（preset 默认为 disabled = true，改为 false 开启换行）
    sed -i '/^\[line_break\]/,/^\[/{s/disabled = true/disabled = false/}' "$STARSHIP_CONFIG"
    echo "  ✓ 主题已应用 (catppuccin-powerline)"
else
    echo "  ⚠ 预设应用失败，使用默认配置"
fi

# ════════════════════════════════════════════
#  8. 配置 Bash
# ════════════════════════════════════════════
echo "─── [8/10] 🐚 配置 Bash ───"

# 备份原始 .bashrc
BASHRC_BACKUP="$HOME/.bashrc.install-bak.$(date +%Y%m%d%H%M%S)"
cp "$HOME/.bashrc" "$BASHRC_BACKUP"
echo "  ✓ 已备份 .bashrc → $BASHRC_BACKUP"

# 移除旧配置（eval 行 + 旧版 source 扩展文件）
grep -v -E 'eval "\$\((starship init bash|starship completions bash|fzf --bash|zoxide init bash|zellij setup --generate-completion bash)\)"|source.*bash/extras"' "$HOME/.bashrc" > "$HOME/.bashrc.tmp" 2>/dev/null || true
mv "$HOME/.bashrc.tmp" "$HOME/.bashrc"

# 写入 Starship 初始化
echo 'eval "$(starship init bash)"' >> "$HOME/.bashrc"
echo 'eval "$(starship completions bash)"' >> "$HOME/.bashrc"

# 写入 fzf 初始化（需检查版本）
FZF_MIN_VERSION="0.48.0"
FZF_VERSION=$(fzf --version 2>/dev/null | awk '{print $1}')
if [ -n "$FZF_VERSION" ] && printf '%s\n' "$FZF_MIN_VERSION" "$FZF_VERSION" | sort -V -C &> /dev/null; then
    echo 'eval "$(fzf --bash)"' >> "$HOME/.bashrc"
else
    echo "  ⚠ fzf ($FZF_VERSION) 低于 $FZF_MIN_VERSION，跳过 --bash 配置"
fi

# zoxide 智能跳转初始化
echo 'eval "$(zoxide init bash)"' >> "$HOME/.bashrc"

# zellij 命令自动补全
echo 'eval "$(zellij setup --generate-completion bash)"' >> "$HOME/.bashrc"

# 引入独立扩展配置文件
echo "source \"$BASH_EXTRAS\"" >> "$HOME/.bashrc"

# ════════════════════════════════════════════
#  9. 生成 Bash 扩展配置
# ════════════════════════════════════════════
echo "─── [9/10] 🔗 生成 Bash 扩展配置 → $BASH_EXTRAS ───"
cat > "$BASH_EXTRAS" << 'EOF'
# ── PATH ──
export PATH="$HOME/.local/bin:$PATH"

# ── ls 增强 (lsd) ──
alias ls='lsd'
alias l='lsd -l'
alias la='lsd -a'
alias ll='lsd -l'
alias lt='lsd --tree'

# ── cat 增强 (bat) ──
alias cat='batcat'
alias bat='batcat'

# ── find 增强 (fd) ──
alias fd='fdfind'

# ── fzf 增强配置 ──
export FZF_DEFAULT_COMMAND='fd --type f'
EOF

# ════════════════════════════════════════════
#  10. 配置 Git delta
# ════════════════════════════════════════════
echo "─── [10/10] 📊 配置 Git diff 高亮 (delta) ───"
git config --global core.pager "delta"
git config --global interactive.diffFilter "delta --color-only"
git config --global delta.navigate true
git config --global merge.conflictStyle zdiff3
git config --global delta.side-by-side true
git config --global delta.line-numbers true
git config --global delta.syntax-theme "Visual Studio Dark+"
git config --global alias.df 'diff'
echo "  ✓ Git 全局配置已更新"

echo ""
echo "============================================="
echo "✅ 所有配置已完成！"
echo "请执行: source ~/.bashrc 刷新当前终端"
echo "已备份原 .bashrc 至: $BASHRC_BACKUP"
echo "============================================="

#!/bin/bash
set -euo pipefail

trap 'echo "❌ 错误发生在第 $LINENO 行: $BASH_COMMAND"; exit 1' ERR

# ──────────────────────────────────────────────────────────────
#  install_tools.sh - 工具安装脚本
#  用法: install_tools.sh <tool_id> [<tool_id> ...]
#  可选 tool_id: lsd bat fd rg zoxide delta fzf zellij starship font unzip
#  无参数时不做任何操作
# ──────────────────────────────────────────────────────────────

# ════════════════════════════════════════════
#  接收参数
# ════════════════════════════════════════════
SELECTED=("$@")

# 工具展示名（用于显示）
declare -A TOOL_NAMES=(
    [lsd]="lsd (ls 增强)"
    [bat]="bat (cat 增强)"
    [fd]="fd (find 增强)"
    [rg]="ripgrep (grep 增强)"
    [zoxide]="zoxide (cd 增强)"
    [delta]="delta (git diff 高亮)"
    [fzf]="fzf (模糊搜索)"
    [zellij]="zellij (终端多窗口管理)"
    [starship]="starship (prompt 主题)"
    [font]="JetBrainsMono Nerd Font (编程字体)"
    [unzip]="unzip (解压工具)"
)

is_selected() {
    local needle="$1"
    local t
    for t in "${SELECTED[@]}"; do
        [ "$t" = "$needle" ] && return 0
    done
    return 1
}

# --yes / -y 跳过安装前确认（供 install.sh --all 等自动化场景使用）
AUTO_YES=false
SKIP_APT_UPDATE=false
NEW_SELECTED=()
for arg in "$@"; do
    case "$arg" in
        -y|--yes) AUTO_YES=true ;;
        --no-update) SKIP_APT_UPDATE=true ;;
        *) NEW_SELECTED+=("$arg") ;;
    esac
done
SELECTED=("${NEW_SELECTED[@]+"${NEW_SELECTED[@]}"}")

if [ "${#SELECTED[@]}" -eq 0 ]; then
    echo "ℹ️  未指定任何工具，install_tools.sh 不做任何操作"
    echo "   用法: install_tools.sh [--yes] [--no-update] <tool_id> [<tool_id> ...]"
    echo "   可选 ID: lsd bat fd rg zoxide delta fzf zellij starship font unzip"
    exit 0
fi

echo "╔══════════════════════════════════════════════╗"
echo "║    🔧  终端工具安装脚本                      ║"
echo "╚══════════════════════════════════════════════╝"
echo ""
echo "将安装以下工具："
for t in "${SELECTED[@]}"; do
    printf "  • %s\n" "${TOOL_NAMES[$t]:-$t}"
done
echo ""

if [ "$AUTO_YES" = false ]; then
    read -rp "是否继续安装？[Y/n] " confirm
    confirm="${confirm:-Y}"
    case "$confirm" in
        [Yy]*|"") ;;
        *) echo "❌ 已取消"; exit 0 ;;
    esac
fi
echo ""

# ════════════════════════════════════════════
#  变量定义
# ════════════════════════════════════════════
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
USER_BIN="$HOME/.local/bin"
mkdir -p "$USER_BIN" "$XDG_CONFIG_HOME/alacritty" "$XDG_CONFIG_HOME/bash" "$XDG_CONFIG_HOME/zsh"

# 跟踪进度
STEP=0

# 计算总步数：每个 apt 包算 1 步 + 单独安装的 5 个工具 + delta git 配置
TOTAL_STEPS=0
APT_COUNT=0
is_selected lsd      && APT_COUNT=$((APT_COUNT+1))
is_selected bat      && APT_COUNT=$((APT_COUNT+1))
is_selected fd       && APT_COUNT=$((APT_COUNT+1))
is_selected rg       && APT_COUNT=$((APT_COUNT+1))
is_selected zoxide   && APT_COUNT=$((APT_COUNT+1))
is_selected delta    && APT_COUNT=$((APT_COUNT+1))
is_selected unzip    && APT_COUNT=$((APT_COUNT+1))
[ "$APT_COUNT" -gt 0 ] && TOTAL_STEPS=$((TOTAL_STEPS+1))

is_selected fzf      && TOTAL_STEPS=$((TOTAL_STEPS+1))
is_selected zellij   && TOTAL_STEPS=$((TOTAL_STEPS+1))
is_selected starship && TOTAL_STEPS=$((TOTAL_STEPS+1))
is_selected font     && TOTAL_STEPS=$((TOTAL_STEPS+1))
is_selected delta    && TOTAL_STEPS=$((TOTAL_STEPS+1))  # git 配置
[ "$TOTAL_STEPS" -eq 0 ] && TOTAL_STEPS=1

next_step() {
    STEP=$((STEP + 1))
    local base="${TOOLS_STEP_BASE:-0}"
    local total="${TOOLS_STEP_TOTAL:-$TOTAL_STEPS}"
    echo "─── [$((base + STEP))/$total] $1 ───"
}

# ════════════════════════════════════════════
#  1. apt 安装基础工具（批量）
# ════════════════════════════════════════════
APT_TOOLS=()
is_selected lsd    && APT_TOOLS+=(lsd)
is_selected bat    && APT_TOOLS+=(bat)
is_selected fd     && APT_TOOLS+=(fd-find)
is_selected rg     && APT_TOOLS+=(ripgrep)
is_selected zoxide && APT_TOOLS+=(zoxide)
is_selected delta  && APT_TOOLS+=(git-delta)
is_selected unzip  && APT_TOOLS+=(unzip)

if [ "${#APT_TOOLS[@]}" -gt 0 ]; then
    next_step "📦  apt 安装系统包: ${APT_TOOLS[*]}"
    if [ "$SKIP_APT_UPDATE" = true ]; then
        sudo apt install -y "${APT_TOOLS[@]}"
    else
        sudo apt update && sudo apt install -y "${APT_TOOLS[@]}"
    fi
fi

# ════════════════════════════════════════════
#  2. fzf
# ════════════════════════════════════════════
if is_selected fzf; then
    next_step "🔍  安装 fzf"
    if command -v brew >/dev/null 2>&1; then
        if ! brew list fzf >/dev/null 2>&1; then
            echo "  ⤵ 通过 Homebrew 安装..."
            brew install fzf
        else
            echo "  ✓ 已通过 Homebrew 安装"
        fi
    else
        if ! command -v fzf >/dev/null 2>&1; then
            echo "  ⤵ 通过 apt 安装..."
            sudo apt install -y fzf
        else
            echo "  ✓ 已通过 apt 安装"
        fi
    fi
fi

# ════════════════════════════════════════════
#  3. Zellij
# ════════════════════════════════════════════
if is_selected zellij; then
    next_step "🚀  安装 Zellij"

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

    ARCH=$(uname -m)
    case "$ARCH" in
        x86_64)  ZELLIJ_ARCH="x86_64-unknown-linux-musl" ;;
        aarch64) ZELLIJ_ARCH="aarch64-unknown-linux-musl" ;;
        *)
            echo "  ⚠ 不支持的架构: $ARCH，尝试使用 x86_64"
            ZELLIJ_ARCH="x86_64-unknown-linux-musl"
            ;;
    esac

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
fi

# ════════════════════════════════════════════
#  4. Starship
# ════════════════════════════════════════════
if is_selected starship; then
    next_step "🎨  安装 Starship"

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
fi

# ════════════════════════════════════════════
#  5. JetBrainsMono Nerd Font
# ════════════════════════════════════════════
if is_selected font; then
    next_step "🔤  安装 JetBrainsMono Nerd Font"
    if fc-list | grep -i "JetBrainsMono" >/dev/null 2>&1; then
        echo "  ✓ 字体已存在"
    else
        echo "  ⤵ 下载并安装..."
        FONT_DIR="$HOME/.local/share/fonts/JetBrainsMono"
        mkdir -p "$FONT_DIR"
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
        if ! fc-list | grep -i "JetBrainsMono Nerd Font Mono" >/dev/null 2>&1; then
            echo "  ⚠ 字体 JetBrainsMono Nerd Font Mono 未在 fontconfig 中注册"
            echo "      Alacritty 可能无法使用该字体，请检查安装路径"
        fi
    fi
fi

# ════════════════════════════════════════════
#  6. Git delta 配置
# ════════════════════════════════════════════
if is_selected delta; then
    next_step "📊  配置 Git diff 高亮 (delta)"
    git config --global core.pager "delta"
    git config --global interactive.diffFilter "delta --color-only"
    git config --global delta.navigate true
    git config --global merge.conflictStyle zdiff3
    git config --global delta.side-by-side true
    git config --global delta.line-numbers true
    git config --global delta.syntax-theme "Visual Studio Dark+"
    git config --global alias.df 'diff'
    echo "  ✓ Git 全局配置已更新"
fi

echo ""
echo "============================================="
echo "✅ 工具安装已完成！"
echo "============================================="

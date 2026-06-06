#!/bin/bash
set -euo pipefail

trap 'echo "❌ 错误发生在第 $LINENO 行: $BASH_COMMAND"; exit 1' ERR

# ──────────────────────────────────────────────────────────────
#  uninstall.sh - 卸载脚本
#  使用 marked block 方式清理 ~/.bashrc / ~/.zshrc，更可靠
# ──────────────────────────────────────────────────────────────

# 与 install.sh 中的标记块保持一致
BLOCK_BEGIN="# >>> awesome-term initialize >>>"
BLOCK_END="# <<< awesome-term initialize <<<"

# 移除文件中的 marked block（如果存在）
remove_marked_block() {
    local file="$1" begin="$2" end="$3"
    [ -f "$file" ] || return 0
    local tmp="${file}.tmp.$$"
    awk -v begin="$begin" -v end="$end" '
        function is_marker(line, m) { return index(line, m) == 1 && length(line) == length(m) }
        BEGIN { in_block = 0 }
        {
            if (in_block) {
                if (is_marker($0, end)) in_block = 0
                next
            }
            if (is_marker($0, begin)) { in_block = 1; next }
            print
        }
    ' "$file" > "$tmp" && mv "$tmp" "$file"
}

echo "╔══════════════════════════════════════════════╗"
echo "║    🧹  Alacritty 终端环境一键卸载脚本        ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

echo "将执行以下清理操作："
cat << 'EOF'
🧹  移除 ~/.bashrc 和 ~/.zshrc 中的标记块
🧹  删除 Alacritty 配置
🧹  删除 Starship 配置及二进制
🧹  删除 Zellij 二进制
🧹  删除 Bash/Zsh 扩展配置
🧹  回退 Git 全局配置
🧹  可选：卸载系统包 / 删除字体
EOF
echo ""

read -rp "是否继续卸载？[y/N] " confirm
confirm="${confirm:-N}"
case "$confirm" in
    [Yy]*|"") ;;
    *) echo ""; echo "❌ 已取消"; exit 0 ;;
esac

echo ""

# ── 变量定义 ──
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
ALACRITTY_CONFIG="$XDG_CONFIG_HOME/alacritty/alacritty.toml"
STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship.toml"
BASH_EXTRAS="$XDG_CONFIG_HOME/bash/extras"
ZSH_EXTRAS="$XDG_CONFIG_HOME/zsh/extras"
USER_BIN="$HOME/.local/bin"
FONT_DIR="$HOME/.local/share/fonts/JetBrainsMono"

# ════════════════════════════════════════════
#  1. 回退 Git 全局配置
# ════════════════════════════════════════════
echo "─── [1/9] 📊 回退 Git 全局配置 ───"
git config --global --unset core.pager 2>/dev/null && echo "  ✓ 已移除 core.pager" || echo "  - 无 core.pager"
git config --global --unset interactive.diffFilter 2>/dev/null && echo "  ✓ 已移除 interactive.diffFilter" || echo "  - 无 interactive.diffFilter"
git config --global --unset delta.navigate 2>/dev/null && echo "  ✓ 已移除 delta.navigate" || echo "  - 无 delta.navigate"
git config --global --unset merge.conflictStyle 2>/dev/null && echo "  ✓ 已移除 merge.conflictStyle" || echo "  - 无 merge.conflictStyle"
git config --global --unset delta.side-by-side 2>/dev/null && echo "  ✓ 已移除 delta.side-by-side" || echo "  - 无 delta.side-by-side"
git config --global --unset delta.line-numbers 2>/dev/null && echo "  ✓ 已移除 delta.line-numbers" || echo "  - 无 delta.line-numbers"
git config --global --unset delta.syntax-theme 2>/dev/null && echo "  ✓ 已移除 delta.syntax-theme" || echo "  - 无 delta.syntax-theme"
git config --global --unset alias.df 2>/dev/null && echo "  ✓ 已移除 alias.df" || echo "  - 无 alias.df"

# ════════════════════════════════════════════
#  2. 清理 .bashrc 配置（marked block）
# ════════════════════════════════════════════
echo "─── [2/9] 🐚 清理 ~/.bashrc ───"
BASHRC_BACKUP="$HOME/.bashrc.uninstall-bak.$(date +%Y%m%d%H%M%S)"
if [ -f "$HOME/.bashrc" ]; then
    cp "$HOME/.bashrc" "$BASHRC_BACKUP"
    echo "  ✓ 已备份 → $BASHRC_BACKUP"
    remove_marked_block "$HOME/.bashrc" "$BLOCK_BEGIN" "$BLOCK_END"
    echo "  ✓ 已移除 awesome-term 标记块"
else
    echo "  - ~/.bashrc 不存在，跳过"
fi

# ════════════════════════════════════════════
#  3. 清理 .zshrc 配置（marked block）
# ════════════════════════════════════════════
echo "─── [3/9] 🐚 清理 ~/.zshrc ───"
ZSHRC_BACKUP="$HOME/.zshrc.uninstall-bak.$(date +%Y%m%d%H%M%S)"
if [ -f "$HOME/.zshrc" ]; then
    cp "$HOME/.zshrc" "$ZSHRC_BACKUP"
    echo "  ✓ 已备份 → $ZSHRC_BACKUP"
    remove_marked_block "$HOME/.zshrc" "$BLOCK_BEGIN" "$BLOCK_END"
    echo "  ✓ 已移除 awesome-term 标记块"
else
    echo "  - ~/.zshrc 不存在，跳过"
fi

# ════════════════════════════════════════════
#  4. 删除 Bash/Zsh 扩展配置
# ════════════════════════════════════════════
echo "─── [4/9] 🔗 删除扩展配置 ───"
for f in "$BASH_EXTRAS" "$ZSH_EXTRAS"; do
    if [ -f "$f" ]; then
        rm "$f"
        echo "  ✓ 已删除 $f"
    else
        echo "  - $f 不存在，跳过"
    fi
done

# ════════════════════════════════════════════
#  5. 删除 Alacritty 配置
# ════════════════════════════════════════════
echo "─── [5/9] ⚙️  删除 Alacritty 配置 ───"
if [ -f "$ALACRITTY_CONFIG" ]; then
    rm "$ALACRITTY_CONFIG"
    echo "  ✓ 已删除 $ALACRITTY_CONFIG"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  6. 删除 Starship 配置
# ════════════════════════════════════════════
echo "─── [6/9] 🎨 删除 Starship 配置 ───"
if [ -f "$STARSHIP_CONFIG" ]; then
    rm "$STARSHIP_CONFIG"
    echo "  ✓ 已删除 $STARSHIP_CONFIG"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  7. 删除 Starship 二进制
# ════════════════════════════════════════════
echo "─── [7/9] 🚀 删除 Starship 二进制 ───"
if [ -f "$USER_BIN/starship" ]; then
    rm "$USER_BIN/starship"
    echo "  ✓ 已删除 $USER_BIN/starship"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  8. 删除 Zellij 二进制
# ════════════════════════════════════════════
echo "─── [8/9] 🪟 删除 Zellij 二进制 ───"
if [ -f "$USER_BIN/zellij" ]; then
    rm "$USER_BIN/zellij"
    echo "  ✓ 已删除 $USER_BIN/zellij"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  9. 可选：卸载系统包 / 删除字体
# ════════════════════════════════════════════
echo "─── [9/9] 🧹 卸载系统包 / 字体（可选） ───"
echo ""
echo "以下工具由 apt 安装，可能也被其他程序依赖："
echo "  lsd  bat  fd-find  ripgrep  zoxide  git-delta  fzf  unzip"
echo ""
read -rp "是否卸载上述 apt 包？[y/N] " remove_pkgs
if [[ "${remove_pkgs:-N}" =~ ^[Yy]$ ]]; then
    sudo apt remove -y lsd bat fd-find ripgrep zoxide git-delta fzf unzip 2>/dev/null || true
    sudo apt autoremove -y 2>/dev/null || true
    echo "  ✓ 已卸载指定包"
else
    echo "  - 跳过卸载系统包"
fi
echo ""
echo "脚本安装的 JetBrainsMono Nerd Font 位于:"
echo "  $FONT_DIR"
read -rp "是否删除字体文件？[y/N] " remove_font
if [[ "${remove_font:-N}" =~ ^[Yy]$ ]]; then
    if [ -d "$FONT_DIR" ]; then
        rm -rf "$FONT_DIR"
        fc-cache -f 2>/dev/null || true
        echo "  ✓ 已删除字体并刷新缓存"
    else
        echo "  - 字体目录不存在，跳过"
    fi
else
    echo "  - 跳过删除字体"
fi

echo ""
echo "============================================="
echo "✅ 卸载操作已完成！"
echo "请执行: source ~/.bashrc 刷新当前终端"
echo "============================================="

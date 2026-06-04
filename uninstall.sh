#!/bin/bash
set -euo pipefail

trap 'echo "❌ 错误发生在第 $LINENO 行: $BASH_COMMAND"; exit 1' ERR

echo "╔══════════════════════════════════════════════╗"
echo "║    🧹  Alacritty 终端环境一键卸载脚本        ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

echo "将执行以下清理操作："
cat << 'EOF'
🧹  删除 Alacritty 配置
🧹  删除 Starship 配置及二进制
🧹  删除 Zellij 二进制
🧹  清理 .bashrc 注入项
🧹  删除 Bash 扩展配置及别名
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
USER_BIN="$HOME/.local/bin"
FONT_DIR="$HOME/.local/share/fonts/JetBrainsMono"

# ════════════════════════════════════════════
#  1. 回退 Git 全局配置
# ════════════════════════════════════════════
echo "─── [1/8] 📊 回退 Git 全局配置 ───"
git config --global --unset core.pager 2>/dev/null && echo "  ✓ 已移除 core.pager" || echo "  - 无 core.pager"
git config --global --unset interactive.diffFilter 2>/dev/null && echo "  ✓ 已移除 interactive.diffFilter" || echo "  - 无 interactive.diffFilter"
git config --global --unset delta.navigate 2>/dev/null && echo "  ✓ 已移除 delta.navigate" || echo "  - 无 delta.navigate"
git config --global --unset merge.conflictStyle 2>/dev/null && echo "  ✓ 已移除 merge.conflictStyle" || echo "  - 无 merge.conflictStyle"
git config --global --unset delta.side-by-side 2>/dev/null && echo "  ✓ 已移除 delta.side-by-side" || echo "  - 无 delta.side-by-side"
git config --global --unset delta.line-numbers 2>/dev/null && echo "  ✓ 已移除 delta.line-numbers" || echo "  - 无 delta.line-numbers"
git config --global --unset delta.syntax-theme 2>/dev/null && echo "  ✓ 已移除 delta.syntax-theme" || echo "  - 无 delta.syntax-theme"
git config --global --unset alias.df 2>/dev/null && echo "  ✓ 已移除 alias.df" || echo "  - 无 alias.df"

# ════════════════════════════════════════════
#  2. 清理 .bashrc 配置
# ════════════════════════════════════════════
echo "─── [2/8] 🐚 清理 .bashrc ───"
BASHRC_BACKUP="$HOME/.bashrc.uninstall-bak.$(date +%Y%m%d%H%M%S)"
cp "$HOME/.bashrc" "$BASHRC_BACKUP"
echo "  ✓ 已备份 .bashrc → $BASHRC_BACKUP"

# 移除脚本写入的所有 eval 行和 source 行
grep -v -E 'eval "\$\((starship init bash|starship completions bash|fzf --bash|zoxide init bash|zellij setup --generate-completion bash)\)"|source.*bash/extras"' "$HOME/.bashrc" > "$HOME/.bashrc.tmp" 2>/dev/null || true
mv "$HOME/.bashrc.tmp" "$HOME/.bashrc"
echo "  ✓ 已移除脚本注入的 .bashrc 配置项"

# ════════════════════════════════════════════
#  3. 删除 Bash 扩展配置
# ════════════════════════════════════════════
echo "─── [3/8] 🔗 删除 Bash 扩展配置 ───"
if [ -f "$BASH_EXTRAS" ]; then
    rm "$BASH_EXTRAS"
    echo "  ✓ 已删除 $BASH_EXTRAS"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  4. 删除 Alacritty 配置
# ════════════════════════════════════════════
echo "─── [4/8] ⚙️  删除 Alacritty 配置 ───"
if [ -f "$ALACRITTY_CONFIG" ]; then
    rm "$ALACRITTY_CONFIG"
    echo "  ✓ 已删除 $ALACRITTY_CONFIG"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  5. 删除 Starship 配置
# ════════════════════════════════════════════
echo "─── [5/8] 🎨 删除 Starship 配置 ───"
if [ -f "$STARSHIP_CONFIG" ]; then
    rm "$STARSHIP_CONFIG"
    echo "  ✓ 已删除 $STARSHIP_CONFIG"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  6. 删除 Starship 二进制
# ════════════════════════════════════════════
echo "─── [6/8] 🚀 删除 Starship 二进制 ───"
if [ -f "$USER_BIN/starship" ]; then
    rm "$USER_BIN/starship"
    echo "  ✓ 已删除 $USER_BIN/starship"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  7. 删除 Zellij 二进制
# ════════════════════════════════════════════
echo "─── [7/8] 🪟 删除 Zellij 二进制 ───"
if [ -f "$USER_BIN/zellij" ]; then
    rm "$USER_BIN/zellij"
    echo "  ✓ 已删除 $USER_BIN/zellij"
else
    echo "  - 文件不存在，跳过"
fi

# ════════════════════════════════════════════
#  8. 可选：卸载系统包
# ════════════════════════════════════════════
echo "─── [8/9] 📦 卸载系统包（可选） ───"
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

# ════════════════════════════════════════════
#  9. 可选：删除 Nerd Font
# ════════════════════════════════════════════
echo "─── [9/9] 🔤 删除 Nerd Font（可选） ───"
echo ""
echo "脚本安装了 JetBrainsMono Nerd Font 到:"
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
echo "已备份原 .bashrc 至: $BASHRC_BACKUP"
echo "============================================="

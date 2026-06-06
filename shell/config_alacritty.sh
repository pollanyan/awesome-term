#!/bin/bash
set -euo pipefail

trap 'echo "❌ 错误发生在第 $LINENO 行: $BASH_COMMAND"; exit 1' ERR

# ──────────────────────────────────────────────────────────────
#  config_alacritty.sh - Alacritty 终端配置脚本
#  用法: config_alacritty.sh [font] [zellij]
#  - 不带参数：按"完美配置"写入（默认使用 JetBrainsMono + zellij）
#  - 传 font：使用 JetBrainsMono Nerd Font Mono
#  - 传 zellij：把 zellij 作为启动 shell
#  - 不传某项：使用系统默认值（避免引入未安装的依赖）
# ──────────────────────────────────────────────────────────────

USE_FONT=false
USE_ZELLIJ=false
for arg in "$@"; do
    case "$arg" in
        font)   USE_FONT=true ;;
        zellij) USE_ZELLIJ=true ;;
    esac
done

echo "╔══════════════════════════════════════════════╗"
echo "║       🎨  Alacritty 配置脚本                ║"
echo "╚══════════════════════════════════════════════╝"
echo ""
echo "配置选项："
$USE_FONT   && echo "  ✓ 使用 JetBrainsMono Nerd Font" || echo "  - 使用系统默认字体"
$USE_ZELLIJ && echo "  ✓ 启动 shell 设为 zellij"       || echo "  - 启动 shell 设为 bash"
echo ""

# ════════════════════════════════════════════
#  变量定义
# ════════════════════════════════════════════
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
ALACRITTY_CONFIG="$XDG_CONFIG_HOME/alacritty/alacritty.toml"
ZELLIJ_PATH="${ZELLIJ_PATH:-$HOME/.local/bin/zellij}"

# 字体：选中 font 才写 JetBrainsMono，否则交给 Alacritty 自行 fallback
if $USE_FONT; then
    FONT_FAMILY='JetBrainsMono Nerd Font Mono'
else
    FONT_FAMILY='monospace'
fi

# 启动 shell：选中 zellij 才挂到 zellij
if $USE_ZELLIJ && [ -x "$ZELLIJ_PATH" ]; then
    SHELL_PROGRAM="$ZELLIJ_PATH"
    SHELL_ARGS_LINE='args = ["-c", "'"$ZELLIJ_PATH"'"]'
else
    SHELL_PROGRAM='bash'
    SHELL_ARGS_LINE=""
fi

# ════════════════════════════════════════════
#  生成 Alacritty 配置
# ════════════════════════════════════════════
echo "⚙️  生成 Alacritty 配置..."

mkdir -p "$XDG_CONFIG_HOME/alacritty"

# 使用 awk 精确控制输出，避免 heredoc 内出现不想要的空行
awk -v font_family="$FONT_FAMILY" \
    -v shell_program="$SHELL_PROGRAM" \
    -v shell_args_line="$SHELL_ARGS_LINE" '
BEGIN {
    print "[general]"
    print "live_config_reload = true"
    print ""
    print "[env]"
    print "TERM = \"xterm-256color\""
    print ""
    print "[window]"
    print "padding = { x = 18, y = 18 }"
    print "opacity = 0.92"
    print "decorations = \"none\""
    print "dynamic_title = true"
    print "startup_mode = \"Maximized\""
    print ""
    print "[font]"
    print "size = 18.0"
    print "[font.normal]"
    print "family = \"" font_family "\""
    print "style = \"Regular\""
    print "[font.bold]"
    print "family = \"" font_family "\""
    print "style = \"Bold\""
    print ""
    print "[colors.primary]"
    print "background = \"0x1e1e2e\""
    print "foreground = \"0xcdd6f4\""
    print ""
    print "[selection]"
    print "save_to_clipboard = true      # 选中即自动复制到剪贴板"
    print "copy_clipboard = \"system\"      # 复制目标：system / primary"
    print ""
    print "[mouse]"
    print "bindings = ["
    print "  { mouse = \"WheelUp\",   mods = \"Shift\", action = \"IncreaseFontSize\" },"
    print "  { mouse = \"WheelDown\", mods = \"Shift\", action = \"DecreaseFontSize\" },"
    print "  { mouse = \"Right\",     mods = \"Shift\", action = \"Paste\" }"
    print "]"
    print ""
    print "[keyboard]"
    print "bindings = ["
    print "  { key = \"Key0\", mods = \"Control\", action = \"ResetFontSize\" },"
    print "  { key = \"C\",    mods = \"Control|Shift\", action = \"Copy\" },"
    print "  { key = \"V\",    mods = \"Control|Shift\", action = \"Paste\" }"
    print "]"
    print ""
    print "[scrolling]"
    print "history = 100000"
    print "multiplier = 3"
    print ""
    print "[terminal.shell]"
    print "program = \"" shell_program "\""
    if (shell_args_line != "") print shell_args_line
}
' > "$ALACRITTY_CONFIG"

echo "✓ 配置已写入 $ALACRITTY_CONFIG"
echo ""
echo "============================================="
echo "✅ Alacritty 配置已完成！"
echo "============================================="

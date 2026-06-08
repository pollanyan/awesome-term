#!/bin/bash
set -euo pipefail

# ──────────────────────────────────────────────────────────────
#  install.sh - 终端环境配置入口脚本
#  支持交互式多选、全自动安装、单独配置
#  Shell 配置使用 marked block 注入（幂等，不污染已有内容）
# ──────────────────────────────────────────────────────────────

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 标记块：脚本在 ~/.bashrc / ~/.zshrc 中插入的所有内容都包在此区间内
BLOCK_BEGIN="# >>> awesome-term initialize >>>"
BLOCK_END="# <<< awesome-term initialize <<<"
BLOCK_HINT="# !! 此区间由 awesome-term 自动管理，请勿手动编辑 !!"

# ════════════════════════════════════════════
#  显示帮助信息
# ════════════════════════════════════════════
show_help() {
    cat << EOF
用法: $0 [选项]

选项:
    --interactive, -i        交互式模式：多选要安装/配置的组件（默认）
    --all, -a                全自动模式：安装并配置所有组件
    --term alacritty         只配置 Alacritty 终端
    --no-term                跳过 Alacritty 配置
    --no-update              跳过 apt update（加速测试/重跑）
    --simple-menu            强制使用简单菜单（无视 fzf 可用性）
    --shell <bash|zsh>       指定目标 Shell（默认: bash）
    -h, --help               显示此帮助信息

示例:
    $0                          交互式配置
    $0 -i --shell zsh           用 zsh 交互式配置
    $0 --all                    全自动安装所有组件
    $0 --all --no-term          安装所有组件但不配置终端
    $0 --term alacritty         只配置 Alacritty
    $0 --term alacritty --shell zsh  为 zsh 配置 Alacritty

说明:
    • 使用 install_tools.sh 进行工具安装
    • Shell 配置（~/.bashrc / ~/.zshrc）以 marked block 形式注入，重复运行幂等
    • 使用 --no-term 可跳过终端配置
EOF
}

# ════════════════════════════════════════════
#  工具 / 组件定义
#  格式: id|图标|名称|描述
#  id 即 install_tools.sh 接收的安装项，也是 configure_shell / config_alacritty 的开关
# ════════════════════════════════════════════
ALL_ITEMS=(
    "term|＞|Alacritty Config|GPU 加速终端"
    "font|🔤|JetBrainsMono Nerd Font|编程字体，图标支持"
    "lsd|📦|lsd|ls 增强版，彩色 + 图标"
    "bat|📄|bat|cat 增强版，语法高亮 + 行号"
    "fd|🔍|fd|find 增强版，更快更智能"
    "rg|🔎|ripgrep|grep 增强版，极速代码搜索"
    "zoxide|🧭|zoxide|cd 增强版，智能目录跳转"
    "delta|📊|delta|git diff 高亮，侧边对比 + 行号"
    "fzf|✨|fzf|通用模糊搜索神器"
    "zellij|🚀|zellij|终端多窗口管理（tmux 替代）"
    "starship|🎨|starship|极简 prompt 主题"
    "unzip|📦|unzip|解压工具，用于安装字体"
    "shell|🐚|Shell Config|初始化 hooks + 扩展别名"
)

# ════════════════════════════════════════════
#  通用工具函数
# ════════════════════════════════════════════
# 工具 ID 是否在选中列表中
is_selected() {
    local needle="$1"; shift
    local item
    for item in "$@"; do
        [ "$item" = "$needle" ] && return 0
    done
    return 1
}

# 查找 id 对应的 icon / name / desc
find_item() {
    local needle="$1"; shift
    local entry icon name desc
    for entry in "$@"; do
        IFS='|' read -r _ icon name desc <<< "$entry"
        if [ "$needle" = "$(echo "$entry" | cut -d'|' -f1)" ]; then
            echo "$icon|$name|$desc"
            return 0
        fi
    done
    return 1
}

# 移除文件中的 marked block（如果存在）
# 用法: remove_marked_block <file> <begin_marker> <end_marker>
remove_marked_block() {
    local file="$1" begin="$2" end="$3"
    [ -f "$file" ] || return 0

    # 使用 awk 删除 begin..end（包含两端）
    # 若 begin/end 包含正则元字符，用 index() 替代正则匹配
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
    END { if (in_block) exit 0 }
    ' "$file" > "$tmp" && mv "$tmp" "$file"
}

# 备份配置文件
backup_file() {
    local file="$1"
    [ -f "$file" ] || { touch "$file"; return 0; }
    local backup
    backup="${file}.install-bak.$(date +%Y%m%d%H%M%S)"
    cp "$file" "$backup"
    echo "  ✓ 已备份 → $backup"
}

# ════════════════════════════════════════════
#  交互式多选菜单
#  返回：用户选中的 id 列表（每行一个，写到 stdout）
# ════════════════════════════════════════════
interactive_menu() {
    local SHELL_TYPE="${1:-bash}"
    local result_fd="${2:-1}"

    echo "╔══════════════════════════════════════════════╗" >&2
    echo "║       🎨  终端环境配置 - 交互模式            ║" >&2
    echo "╚══════════════════════════════════════════════╝" >&2
    echo "" >&2
    echo "目标 Shell: $SHELL_TYPE" >&2
    echo "" >&2

    if [ "${FORCE_SIMPLE_MENU:-false}" = "true" ]; then
        echo "💡 菜单模式: 简单菜单（--simple-menu 已启用）" >&2
        _menu_simple "$result_fd"
    elif [ -t 0 ] && [ -t 1 ] && command -v fzf >/dev/null 2>&1; then
        _menu_fzf "$result_fd"
    else
        local reason=""
        [ -t 0 ] || reason+="stdin 非 TTY; "
        [ -t 1 ] || reason+="stdout 非 TTY; "
        command -v fzf >/dev/null 2>&1 || reason+="fzf 不在 PATH; "
        echo "💡 菜单模式: 简单菜单（原因: ${reason:-未知}）" >&2
        _menu_simple "$result_fd"
    fi
}

# ── 简单多选菜单（不依赖 fzf）──
_menu_simple() {
    local result_fd="${1:-1}"
    local -a selected
    local i
    for i in "${!ALL_ITEMS[@]}"; do selected[i]=1; done  # 默认全选

    while true; do
        clear_screen
        echo "请选择要安装/配置的工具（默认全选）：" >&2
        echo "" >&2
        echo "操作说明：" >&2
        echo "  • 输入编号（空格分隔）切换对应项的勾选状态  例: 3 5 7" >&2
        echo "  • 输入 a 全选   /   n 全不选   /   q 退出" >&2
        echo "  • 直接回车确认当前选择" >&2
        echo "" >&2

        local entry id icon name desc mark
        for i in "${!ALL_ITEMS[@]}"; do
            entry="${ALL_ITEMS[$i]}"
            IFS='|' read -r id icon name desc <<< "$entry"
            if [ "${selected[$i]}" = "1" ]; then mark="[✓]"; else mark="[ ]"; fi
            printf "  %2d. %s  %s  %-32s  %s\n" $((i+1)) "$mark" "$icon" "$name" "$desc" >&2
        done

        echo "" >&2
        read -rp "输入选项 [a/n/q/编号(空格分隔)/回车确认]: " input >&2
        # 保留空格以支持 "3 5 7" 形式的批量切换
        input="${input//	/ }"  # 把 tab 替换成空格，方便统一处理

        # 空输入 → 确认当前选择
        if [ -z "$input" ]; then
            break
        fi

        # 退出请求（在整个输入视为单个词时生效，避免被当成无效编号）
        case "$input" in
            q|Q|quit|exit|:q) echo "已取消" >&2; exit 0 ;;
        esac

        # 逐个 token 处理：a / n / 编号
        local token
        for token in $input; do
            case "$token" in
                a|A)
                    for i in "${!selected[@]}"; do selected[i]=1; done ;;
                n|N)
                    for i in "${!selected[@]}"; do selected[i]=0; done ;;
                    *)
                    if [[ "$token" =~ ^[0-9]+$ ]] && [ "$token" -ge 1 ] && [ "$token" -le "${#ALL_ITEMS[@]}" ]; then
                        local idx=$((token-1))
                        if [ "${selected[idx]}" = "1" ]; then
                            selected[idx]=0
                        else
                            selected[idx]=1
                        fi
                    else
                        echo "  ⚠ 忽略无效项: $token" >&2
                    fi
                    ;;
            esac
        done
    done

    _show_summary_and_confirm selected "$result_fd"
}

# ── fzf 多选菜单（推荐）──
_menu_fzf() {
    local result_fd="${1:-1}"
    # fzf 输入: 第一行是固定头部（header-lines），后续为实际选项
    local input
    input=$(
        # printf '%s\t%s\n' "__header__" "💡 fzf 菜单模式（可用 --simple-menu 切换到简单菜单）"
        for entry in "${ALL_ITEMS[@]}"; do
            IFS='|' read -r id icon name desc <<< "$entry"
            printf '%s\t%s  %-32s  %s\n' "$id" "$icon" "$name" "$desc"
        done
    )

    local picked
    picked=$(printf '%s\n' "$input" | fzf -m --sync \
        --style full \
        --height ~100% \
        --padding 0,0 \
        --list-label ' 💡 fzf 菜单模式（可用 --simple-menu 切换到简单菜单） ' \
        --with-nth=2.. \
        --delimiter=$'\t' \
        --tabstop=2 \
        --header "Tab 切换 | Ctrl+A 全选 | Ctrl+D 全不选 | Enter 确认 | Esc 取消" \
        --no-input \
        --bind 'start:select-all' \
        --bind 'ctrl-a:select-all' \
        --bind 'ctrl-d:deselect-all') || {
        echo "已取消" >&2
        exit 0
    }

    # 直接 Enter（未选任何）= 全部安装 = 默认行为
    if [ -z "$picked" ]; then
        picked="$input"
        echo "💡 未做选择，将安装全部 ${#ALL_ITEMS[@]} 项" >&2
    fi

    # 从每行提取 id（第一列，Tab 前）
    local -a selected=()
    while IFS= read -r line; do
        [ -z "$line" ] && continue
        local id="${line%%$'\t'*}"
        selected+=("$id")
    done <<< "$picked"

    # 用 simple 模式展示 summary + 二次确认（保持 UX 一致）
    local -a selected_flags=()
    local entry id
    for entry in "${ALL_ITEMS[@]}"; do
        id="${entry%%|*}"
        if printf '%s\n' "${selected[@]}" | grep -qx "$id"; then
            selected_flags+=(1)
        else
            selected_flags+=(0)
        fi
    done

    _show_summary_and_confirm selected_flags "$result_fd"
}

# 显示汇总 + 二次确认；通过 nameref 读取勾选数组
# 参数: $1 = nameref to selected flags, $2 = result fd (default 1)
_show_summary_and_confirm() {
    local -n _sel="$1"
    local result_fd="${2:-1}"
    local entry id icon name desc
    local sel_count=0 unsel_count=0

    for i in "${!_sel[@]}"; do
        if [ "${_sel[$i]}" = "1" ]; then
            sel_count=$((sel_count + 1))
        else
            unsel_count=$((unsel_count + 1))
        fi
    done

    echo "" >&2
    echo "════════════════════════════════════════════" >&2

    if [ "$sel_count" -eq 0 ]; then
        echo "⚠ 未选择任何工具，将不做任何操作直接退出" >&2
        echo "════════════════════════════════════════════" >&2
        exit 0
    fi

    echo "✓ 已选择 $sel_count 项：" >&2
    for i in "${!_sel[@]}"; do
        [ "${_sel[$i]}" = "1" ] || continue
        entry="${ALL_ITEMS[$i]}"
        IFS='|' read -r id icon name desc <<< "$entry"
        echo "  ✓ $icon $name" >&2
    done

    if [ "$unsel_count" -gt 0 ]; then
        echo "" >&2
        echo "✗ 未选择 $unsel_count 项（将跳过安装与配置）：" >&2
        for i in "${!_sel[@]}"; do
            [ "${_sel[$i]}" = "0" ] || continue
            entry="${ALL_ITEMS[$i]}"
            IFS='|' read -r id icon name desc <<< "$entry"
            echo "  ✗ $icon $name" >&2
        done
    fi
    echo "════════════════════════════════════════════" >&2
    echo "" >&2

    read -rp "确认继续？[Y/n] " confirm >&2
    confirm="${confirm:-Y}"
    case "$confirm" in
        [Yy]*|"") ;;
        *) echo "已取消" >&2; exit 0 ;;
    esac

    # 输出选中的 id 到 result_fd（默认 stdout，调用方可以指定 fd 3 避免影响 TTY）
    for i in "${!_sel[@]}"; do
        [ "${_sel[$i]}" = "1" ] || continue
        entry="${ALL_ITEMS[$i]}"
        IFS='|' read -r id icon name desc <<< "$entry"
        echo "$id" >&"$result_fd"
    done
}

clear_screen() { printf '\033[2J\033[H' >&2; }

# ════════════════════════════════════════════
#  执行安装 + 配置
#  参数：要操作的 id 列表
# ════════════════════════════════════════════
execute_configuration() {
    local SELECTIONS=("$@")

    if [ "${#SELECTIONS[@]}" -eq 0 ]; then
        echo "未选择任何工具，退出"
        exit 0
    fi

    export SHELL_TYPE="${SHELL_TYPE:-bash}"
    export NO_TERM="${NO_TERM:-false}"

    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
    USER_BIN="$HOME/.local/bin"
    STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship.toml"

    mkdir -p "$USER_BIN" "$XDG_CONFIG_HOME/alacritty" "$XDG_CONFIG_HOME/bash" "$XDG_CONFIG_HOME/zsh"

    echo "开始配置（目标 Shell: $SHELL_TYPE）..."
    [ "$NO_TERM" = "true" ] && echo "  (--no-term 已启用，将跳过终端配置)"

    # 计算总步数（工具安装 + 配置）
    local needs_tools=false needs_term=false needs_starship=false needs_shell=false
    is_selected font "${SELECTIONS[@]}" && needs_tools=true
    is_selected lsd   "${SELECTIONS[@]}" && needs_tools=true
    is_selected bat   "${SELECTIONS[@]}" && needs_tools=true
    is_selected fd    "${SELECTIONS[@]}" && needs_tools=true
    is_selected rg    "${SELECTIONS[@]}" && needs_tools=true
    is_selected zoxide "${SELECTIONS[@]}" && needs_tools=true
    is_selected delta "${SELECTIONS[@]}" && needs_tools=true
    is_selected fzf   "${SELECTIONS[@]}" && needs_tools=true
    is_selected zellij "${SELECTIONS[@]}" && needs_tools=true
    is_selected starship "${SELECTIONS[@]}" && needs_tools=true
    is_selected unzip "${SELECTIONS[@]}" && needs_tools=true
    is_selected term  "${SELECTIONS[@]}" && [ "$NO_TERM" != "true" ] && needs_term=true
    is_selected starship "${SELECTIONS[@]}" && needs_starship=true
    is_selected starship "${SELECTIONS[@]}" && needs_shell=true
    is_selected fzf      "${SELECTIONS[@]}" && needs_shell=true
    is_selected zoxide   "${SELECTIONS[@]}" && needs_shell=true
    is_selected zellij   "${SELECTIONS[@]}" && needs_shell=true
    is_selected shell    "${SELECTIONS[@]}" && needs_shell=true

    # 计算工具安装子步骤数（与 install_tools.sh 的 TOTAL_STEPS 逻辑一致）
    local tool_steps=0 apt_count=0
    is_selected lsd    "${SELECTIONS[@]}" && apt_count=$((apt_count + 1))
    is_selected bat    "${SELECTIONS[@]}" && apt_count=$((apt_count + 1))
    is_selected fd     "${SELECTIONS[@]}" && apt_count=$((apt_count + 1))
    is_selected rg     "${SELECTIONS[@]}" && apt_count=$((apt_count + 1))
    is_selected zoxide "${SELECTIONS[@]}" && apt_count=$((apt_count + 1))
    is_selected delta  "${SELECTIONS[@]}" && apt_count=$((apt_count + 1))
    is_selected unzip  "${SELECTIONS[@]}" && apt_count=$((apt_count + 1))
    [ "$apt_count" -gt 0 ] && tool_steps=$((tool_steps + 1))
    is_selected fzf      "${SELECTIONS[@]}" && tool_steps=$((tool_steps + 1))
    is_selected zellij   "${SELECTIONS[@]}" && tool_steps=$((tool_steps + 1))
    is_selected starship "${SELECTIONS[@]}" && tool_steps=$((tool_steps + 1))
    is_selected font     "${SELECTIONS[@]}" && tool_steps=$((tool_steps + 1))
    is_selected delta    "${SELECTIONS[@]}" && tool_steps=$((tool_steps + 1))

    local config_steps=0
    $needs_term     && config_steps=$((config_steps + 1))
    $needs_starship && config_steps=$((config_steps + 1))
    $needs_shell    && config_steps=$((config_steps + 1))
    local grand_total=$((tool_steps + config_steps))
    local STEP=0

    # 1. 安装工具（子步骤由 install_tools.sh 输出）
    if [ "$needs_tools" = true ]; then
        echo ""
        local tools_args=(--yes)
        [ "$SKIP_APT_UPDATE" = true ] && tools_args+=(--no-update)
        TOOLS_STEP_BASE=0 TOOLS_STEP_TOTAL=$grand_total \
            bash "$SCRIPT_DIR/install_tools.sh" "${tools_args[@]}" "${SELECTIONS[@]}"
    fi

    # 2. 配置 Alacritty
    if [ "$needs_term" = true ]; then
        STEP=$((tool_steps + STEP + 1))
        if command -v alacritty >/dev/null 2>&1; then
            echo ""
            echo "─── [$STEP/$grand_total] 🎨 配置 Alacritty ───"
            local cfg_args=()
            is_selected font   "${SELECTIONS[@]}" && cfg_args+=(font)
            is_selected zellij "${SELECTIONS[@]}" && cfg_args+=(zellij)
            ZELLIJ_PATH="$USER_BIN/zellij" bash "$SCRIPT_DIR/config_alacritty.sh" "${cfg_args[@]}"
        else
            echo ""
            echo "─── [$STEP/$grand_total] ⚠ Alacritty 未安装，跳过配置 ───"
            echo "   请手动安装: sudo apt install alacritty"
        fi
    elif is_selected term "${SELECTIONS[@]}" && [ "$NO_TERM" = "true" ]; then
        echo ""
        echo "⏭️  跳过终端配置 (--no-term 已启用)"
    fi

    # 3. Starship 主题
    if [ "$needs_starship" = true ]; then
        STEP=$((STEP + 1))
        echo ""
        echo "─── [$STEP/$grand_total] 🎨 配置 Starship 主题 ───"
        if command -v starship >/dev/null 2>&1; then
            if starship preset catppuccin-powerline -o "$STARSHIP_CONFIG" 2>/dev/null; then
                sed -i '/^\[line_break\]/,/^\[/{s/disabled = true/disabled = false/}' "$STARSHIP_CONFIG"
                echo "  ✓ 主题已应用 (catppuccin-powerline)"
            else
                echo "  ⚠ 预设应用失败，使用默认配置"
            fi
        else
            echo "  ⚠ Starship 未安装，跳过主题配置"
        fi
    fi

    # 4. Shell 配置（marked block 注入）
    if [ "$needs_shell" = true ]; then
        STEP=$((STEP + 1))
        echo ""
        echo "─── [$STEP/$grand_total] 🐚 配置 Shell ───"
        configure_shell "$SHELL_TYPE" "${SELECTIONS[@]}"
    fi

    echo ""
    echo "════════════════════════════════════════════"
    echo "✅ 配置完成！"
    if [ "$SHELL_TYPE" = "bash" ]; then
        echo "请执行: source ~/.bashrc 刷新终端"
    else
        echo "请执行: source ~/.zshrc 刷新终端"
    fi
    echo ""
    echo "════════════════════════════════════════════"
    echo "总结:"
    echo ""
    echo "── 配置文件（创建/修改） ──"
    echo "  ~/.config/alacritty/alacritty.toml    Alacritty 终端配置"
    echo "  ~/.config/starship.toml               Starship 提示符主题"
    echo "  ~/.bashrc / ~/.zshrc                  通过 marked block 注入 shell 初始化"
    echo "  ~/.config/{bash,zsh}/extras           别名与 PATH 扩展配置"
    echo "  ~/.gitconfig                          Git delta 高亮全局配置"
    echo ""
    echo "── 可执行文件（安装路径） ──"
    echo "  apt    lsd, bat, fd-find, ripgrep, zoxide, git-delta, unzip    → /usr/bin/"
    echo "  apt    fzf                                                      → /usr/bin/ 或 Homebrew"
    echo "  wget   zellij                                                   → ~/.local/bin/zellij"
    echo "  curl   starship                                                 → ~/.local/bin/starship"
    echo "  wget   JetBrainsMono Nerd Font                                  → ~/.local/share/fonts/JetBrainsMono/"
    echo ""
    echo "  用户二进制目录 ~/.local/bin/ 已自动加入 PATH（通过 extras 配置）"
}

# ════════════════════════════════════════════
#  配置 Shell (bash/zsh)
#  使用 marked block 注入；只对选中的工具写入对应配置
# ════════════════════════════════════════════
configure_shell() {
    local SHELL_TYPE="$1"; shift
    local SELECTED=("$@")

    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

    if [ "$SHELL_TYPE" = "bash" ]; then
        CONFIG_FILE="$HOME/.bashrc"
        SHELL_EXTRAS="$XDG_CONFIG_HOME/bash/extras"
        SHELL_CONFIG_DIR="$XDG_CONFIG_HOME/bash"
    else
        CONFIG_FILE="$HOME/.zshrc"
        SHELL_EXTRAS="$XDG_CONFIG_HOME/zsh/extras"
        SHELL_CONFIG_DIR="$XDG_CONFIG_HOME/zsh"
    fi
    mkdir -p "$SHELL_CONFIG_DIR"

    echo "配置 $SHELL_TYPE shell → $CONFIG_FILE"

    # ── 1. 收集需要写入 bashrc 标记块内的内容 ──
    local -a block_lines=()

    if is_selected starship "${SELECTED[@]}" && command -v starship >/dev/null 2>&1; then
        block_lines+=("# Starship - Prompt")
        block_lines+=("eval \"\$(starship init $SHELL_TYPE)\"")
        block_lines+=("eval \"\$(starship completions $SHELL_TYPE)\"")
    fi

    if is_selected fzf "${SELECTED[@]}" && command -v fzf >/dev/null 2>&1; then
        local FZF_MIN_VERSION="0.48.0"
        local FZF_VERSION
        FZF_VERSION=$(fzf --version 2>/dev/null | awk '{print $1}')
        if [ -n "$FZF_VERSION" ] && printf '%s\n' "$FZF_MIN_VERSION" "$FZF_VERSION" | sort -V -C >/dev/null 2>&1; then
            block_lines+=("# fzf - 模糊搜索")
            block_lines+=("eval \"\$(fzf --$SHELL_TYPE)\"")
        else
            echo "  ⚠ fzf ($FZF_VERSION) 低于 $FZF_MIN_VERSION，跳过 --$SHELL_TYPE 配置"
        fi
    fi

    if is_selected zoxide "${SELECTED[@]}" && command -v zoxide >/dev/null 2>&1; then
        block_lines+=("# zoxide - 智能目录跳转")
        block_lines+=("eval \"\$(zoxide init $SHELL_TYPE)\"")
    fi

    if is_selected zellij "${SELECTED[@]}" && command -v zellij >/dev/null 2>&1; then
        block_lines+=("# zellij - 终端多窗口管理")
        block_lines+=("eval \"\$(zellij setup --generate-completion $SHELL_TYPE)\"")
    fi

    # ── 2. 判断是否需要生成 extras 文件（以及 source 行） ──
    local need_extras=false
    if is_selected shell "${SELECTED[@]}"; then
        is_selected lsd "${SELECTED[@]}" && need_extras=true
        is_selected bat "${SELECTED[@]}" && need_extras=true
        is_selected fd  "${SELECTED[@]}" && need_extras=true
        is_selected fzf "${SELECTED[@]}" && need_extras=true
    fi

    if [ "$need_extras" = true ]; then
        block_lines+=("# Shell 扩展配置（别名等）")
        block_lines+=("source \"$SHELL_EXTRAS\"")
    fi

    # ── 3. 应用到 bashrc（marked block 方式） ──
    if [ "${#block_lines[@]}" -gt 0 ]; then
        backup_file "$CONFIG_FILE"
        remove_marked_block "$CONFIG_FILE" "$BLOCK_BEGIN" "$BLOCK_END"

        {
            echo ""
            echo "$BLOCK_BEGIN"
            echo "$BLOCK_HINT"
            local line
            for line in "${block_lines[@]}"; do
                echo "$line"
            done
            echo "$BLOCK_END"
        } >> "$CONFIG_FILE"
        echo "  ✓ 已写入标记块（${#block_lines[@]} 行）"
    else
        # 没有要写入的初始化行，但要确保清理旧的 marked block
        remove_marked_block "$CONFIG_FILE" "$BLOCK_BEGIN" "$BLOCK_END"
        echo "  - 无 shell 初始化项需写入"
    fi

    # ── 4. 写入 extras 文件（按选中项生成） ──
    if [ "$need_extras" = true ]; then
        echo "  生成扩展配置 → $SHELL_EXTRAS"
        local extras_content="# ── PATH ──
export PATH=\"\$HOME/.local/bin:\$PATH\"
"
        if is_selected lsd "${SELECTED[@]}"; then
            extras_content+="
# ── ls 增强 (lsd) ──
alias ls='lsd'
alias l='lsd -l'
alias la='lsd -a'
alias ll='lsd -l'
alias lt='lsd --tree'
"
        fi
        if is_selected bat "${SELECTED[@]}"; then
            extras_content+="
# ── cat 增强 (bat) ──
alias cat='batcat'
alias bat='batcat'
"
        fi
        if is_selected fd "${SELECTED[@]}"; then
            extras_content+="
# ── find 增强 (fd) ──
alias fd='fdfind'
"
        fi
        if is_selected fzf "${SELECTED[@]}" && is_selected fd "${SELECTED[@]}"; then
            extras_content+="
# ── fzf 增强配置（仅当 fd 已启用时）──
export FZF_DEFAULT_COMMAND='fd --type f'
"
        fi
        printf '%s' "$extras_content" > "$SHELL_EXTRAS"
        echo "  ✓ 扩展配置已写入"
    fi
}

# ════════════════════════════════════════════
#  测试钩子：source 时只加载函数定义，不执行主逻辑
#  用法: AWESOME_TERM_TEST=true source shell/install.sh
# ════════════════════════════════════════════
[[ "${AWESOME_TERM_TEST:-}" == "true" ]] && return 0 2>/dev/null

# ════════════════════════════════════════════
#  解析参数和主逻辑
# ════════════════════════════════════════════
SHELL_TYPE="bash"
MODE="interactive"
NO_TERM=false
FORCE_SIMPLE_MENU=false
SKIP_APT_UPDATE=false

while [ $# -gt 0 ]; do
    case "$1" in
        --interactive|-i)
            MODE="interactive"; shift ;;
        --all|-a)
            MODE="all"; shift ;;
        --shell)
            SHELL_TYPE="$2"; shift 2 ;;
        --no-term)
            NO_TERM=true; shift ;;
        --no-update)
            SKIP_APT_UPDATE=true; shift ;;
        --simple-menu)
            FORCE_SIMPLE_MENU=true; shift ;;
        --term)
            if [ "$2" = "alacritty" ]; then
                MODE="term-alacritty"
            fi
            shift 2 ;;
        -h|--help)
            show_help; exit 0 ;;
        *)
            echo "❌ 未知参数: $1"; echo ""; show_help; exit 1 ;;
    esac
done

# 验证 shell 类型
if [ "$SHELL_TYPE" != "bash" ] && [ "$SHELL_TYPE" != "zsh" ]; then
    echo "❌ 错误: --shell 参数必须是 bash 或 zsh"
    exit 1
fi

# 根据模式执行
case "$MODE" in
    interactive)
        # 关键：必须在主 shell 里直接调用，不能用 $(...) / <(...)
        # 原因 1: 进程替换 / 命令替换会让 fd 1 变成管道 → [ -t 1 ] 假，fzf 路径进不去
        # 原因 2: 子 shell 里的 `exit 0` 只能退出子 shell，主脚本继续跑（q 退不出）
        # 解决: 用临时文件收集结果，通过 fd 3 传递，保留 fd 1 = TTY
        tmpfile=$(mktemp)
        exec 3>"$tmpfile"
        interactive_menu "$SHELL_TYPE" 3
        exec 3>&-
        mapfile -t selections < "$tmpfile"
        rm -f "$tmpfile"
        execute_configuration "${selections[@]}"
        ;;
    all)
        echo "全自动安装模式（目标 Shell: $SHELL_TYPE）"
        ALL_IDS=()
        entry=""
        for entry in "${ALL_ITEMS[@]}"; do
            id="${entry%%|*}"
            ALL_IDS+=("$id")
        done
        execute_configuration "${ALL_IDS[@]}"
        ;;
    term-alacritty)
        echo "配置 Alacritty（目标 Shell: $SHELL_TYPE）"
        export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
        USER_BIN="$HOME/.local/bin"
        ZELLIJ_PATH="$USER_BIN/zellij" bash "$SCRIPT_DIR/config_alacritty.sh"
        ;;
esac

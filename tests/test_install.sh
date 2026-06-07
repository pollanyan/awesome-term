#!/bin/bash
# ════════════════════════════════════════════════════════════
#  test_install.sh - install.sh 单元测试
# ════════════════════════════════════════════════════════════
#  用法: bash tests/test_install.sh
#  不需要 sudo、不修改用户配置、不安装任何包
# ════════════════════════════════════════════════════════════
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
INSTALL_SH="$ROOT_DIR/shell/install.sh"

[[ -f "$INSTALL_SH" ]] || { echo "❌ 找不到 $INSTALL_SH"; exit 1; }

# ── 颜色（无 TTY 时自动降级）──
if [ -t 1 ]; then
    C_RED=$'\033[31m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'
    C_BLUE=$'\033[34m'; C_BOLD=$'\033[1m'; C_RST=$'\033[0m'
else
    C_RED=''; C_GREEN=''; C_YELLOW=''; C_BLUE=''; C_BOLD=''; C_RST=''
fi

# ── 临时工作目录（每个测试用例用独立子目录隔离）──
WORK_ROOT=$(mktemp -d)
trap 'rm -rf "$WORK_ROOT"' EXIT

# ── 加载被测脚本（仅函数）──
AWESOME_TERM_TEST=true
# shellcheck disable=SC1090
source "$INSTALL_SH"

# ── 桩函数 / 桩命令：防止任何真实副作用 ──
execute_configuration() { printf 'EXEC:%s\n' "$*"; }
apt()      { printf 'STUB_APT:%s\n'      "$*"; return 0; }
cargo()    { printf 'STUB_CARGO:%s\n'    "$*"; return 0; }
wget()     { printf 'STUB_WGET:%s\n'     "$*"; return 0; }
curl()     { printf 'STUB_CURL:%s\n'     "$*"; return 0; }
starship() { printf 'STUB_STARSHIP:%s\n' "$*"; return 0; }
fzf()      { printf 'STUB_FZF:%s\n'      "$*"; return 0; }
fc-list()  { printf 'STUB_FCLIST:%s\n'   "$*"; return 0; }
unzip()    { printf 'STUB_UNZIP:%s\n'    "$*"; return 0; }
export -f execute_configuration apt cargo wget curl starship fzf fc-list unzip

# ── 简易测试框架 ──
PASS=0
FAIL=0
FAILED_NAMES=()
GROUP=""
SUITE_FAIL=0

reset_suite() {
    GROUP="$1"
    SUITE_FAIL=0
    printf '\n%s%s%s\n' "$C_BOLD" "$GROUP" "$C_RST"
}

record() {
    local name="$1" rc="$2"
    if [ "$rc" -eq 0 ]; then
        PASS=$((PASS + 1))
        printf '  %s✓%s %s\n' "$C_GREEN" "$C_RST" "$name"
    else
        FAIL=$((FAIL + 1))
        SUITE_FAIL=$((SUITE_FAIL + 1))
        FAILED_NAMES+=("$GROUP > $name")
        printf '  %s✗%s %s\n' "$C_RED" "$C_RST" "$name"
    fi
}

assert_eq() {
    local expected="$1" actual="$2" name="$3"
    if [ "$expected" = "$actual" ]; then
        record "$name" 0
    else
        record "$name" 1
        printf '    %s期望:%s %q\n' "$C_YELLOW" "$C_RST" "$expected"
        printf '    %s实际:%s %q\n' "$C_YELLOW" "$C_RST" "$actual"
    fi
}

assert_contains() {
    local haystack="$1" needle="$2" name="$3"
    if [[ "$haystack" == *"$needle"* ]]; then
        record "$name" 0
    else
        record "$name" 1
        printf '    %s期望包含:%s %q\n' "$C_YELLOW" "$C_RST" "$needle"
        printf '    %s实际:%s        %q\n' "$C_YELLOW" "$C_RST" "$haystack"
    fi
}

assert_true() {
    local name="$1"
    shift
    if "$@"; then record "$name" 0; else record "$name" 1; fi
}

assert_fails() {
    local name="$1"
    shift
    if "$@" 2>/dev/null; then
        record "$name" 1
        printf '    %s期望失败但成功了%s\n' "$C_YELLOW" "$C_RST"
    else
        record "$name" 0
    fi
}

# ─────────────────────────────────────────────
#  is_selected
# ─────────────────────────────────────────────
reset_suite "is_selected"

assert_true  "找到匹配项返回 0"     is_selected lsd lsd bat fd
assert_fails "未找到返回非 0"       is_selected xxx lsd bat fd
assert_fails "空 needle 不匹配"     is_selected "" lsd bat fd
assert_eq    "0" "$(is_selected bat lsd bat fd; echo $?)" "bat 存在于列表"
assert_eq    "1" "$(is_selected XXX lsd bat fd; echo $?)" "XXX 不存在"

# ─────────────────────────────────────────────
#  find_item
# ─────────────────────────────────────────────
reset_suite "find_item"

out=$(find_item lsd "${ALL_ITEMS[@]}")
assert_eq "📦|lsd|ls 增强版，彩色 + 图标" "$out" "lsd 找到"

out=$(find_item shell "${ALL_ITEMS[@]}")
assert_eq "🐚|Shell Config|初始化 hooks + 扩展别名" "$out" "shell 找到"

assert_fails "找不到的 id 返回非 0" find_item nonexistent_id "${ALL_ITEMS[@]}"

# ─────────────────────────────────────────────
#  remove_marked_block
# ─────────────────────────────────────────────
reset_suite "remove_marked_block"

f="$WORK_ROOT/rm1.txt"
cat > "$f" <<'EOF'
line before
# >>> awesome-term initialize >>>
# !! 此区间由 awesome-term 自动管理，请勿手动编辑 !!
some content
# <<< awesome-term initialize <<<
line after
EOF

remove_marked_block "$f" "# >>> awesome-term initialize >>>" "# <<< awesome-term initialize <<<"
result=$(cat "$f")
assert_contains "$result" "line before"  "保留 begin 之前的内容"
assert_contains "$result" "line after"   "保留 end 之后的内容"
assert_fails   "移除了 begin marker" grep -q "awesome-term initialize >>>" "$f"
assert_fails   "移除了 end marker"   grep -q "awesome-term initialize <<<" "$f"
assert_fails   "移除了块内内容"      grep -q "some content" "$f"

# 幂等：再删一次不报错
remove_marked_block "$f" "# >>> awesome-term initialize >>>" "# <<< awesome-term initialize <<<"
assert_eq "0" "$?" "二次删除不报错"

# 不存在的文件不报错
assert_eq "0" "$(remove_marked_block /nonexistent/file '# >>>' '# <<<'; echo $?)" "缺失文件静默"

# 没有块的文件保持不变
f2="$WORK_ROOT/rm2.txt"
echo "no block here" > "$f2"
remove_marked_block "$f2" "# >>>" "# <<<"
assert_eq "no block here" "$(cat "$f2")" "无块文件不被改动"

# ─────────────────────────────────────────────
#  backup_file
# ─────────────────────────────────────────────
reset_suite "backup_file"

f3="$WORK_ROOT/bu.txt"
echo "original" > "$f3"
backup_file "$f3"
backups=( "$f3".install-bak.* )
assert_eq "1" "${#backups[@]}" "创建了 1 个备份"
assert_eq "original" "$(cat "${backups[0]}")" "备份内容是原文件"

# 缺失文件应自动创建
f4="$WORK_ROOT/missing.txt"
backup_file "$f4"
assert_true "缺失文件被创建" test -f "$f4"

# ─────────────────────────────────────────────
#  _show_summary_and_confirm
# ─────────────────────────────────────────────
reset_suite "_show_summary_and_confirm"

# 全选 + 确认 → 输出所有 id
declare -a all_sel=()
for entry in "${ALL_ITEMS[@]}"; do all_sel+=(1); done
# 用函数调用捕获 stdout，喂入 Y
out=$(printf 'Y\n' | { _show_summary_and_confirm all_sel 1 2>/dev/null; } | grep -v '^$' | grep -v '已选\|未选\|未选择\|===\|确认\|已取消\|Shell\|安装' )
count=$(echo "$out" | grep -cE '^(term|font|lsd|bat|fd|rg|zoxide|delta|fzf|zellij|starship|unzip|shell)$')
assert_eq "13" "$count" "全选+确认输出 13 个 id"

# 不选任何 → 退出码 0 + "未选择任何工具"
empty_sel=(0 0 0 0 0 0 0 0 0 0 0 0 0)
set +e
out=$(printf '\n' | _show_summary_and_confirm empty_sel 1 2>&1)
rc=$?
set -e
assert_contains "$out" "未选择任何工具" "空选择退出提示"
assert_eq "0" "$rc" "空选择退出码为 0"

# 选部分 → 输出部分 id
part_sel=(1 0 1 0 0 0 0 0 0 0 0 0 0)  # term, lsd
out=$(printf 'Y\n' | _show_summary_and_confirm part_sel 1 2>/dev/null)
assert_contains "$out" "term" "选 term 出现"
assert_contains "$out" "lsd"  "选 lsd 出现"
assert_fails  "未选 font" grep -qx "font" <<< "$out"

# 取消输入 n
set +e
out=$(printf 'n\n' | _show_summary_and_confirm all_sel 1 2>&1)
rc=$?
set -e
assert_contains "$out" "已取消" "n 取消"
assert_eq "0" "$rc" "n 退出码 0"

# ─────────────────────────────────────────────
#  主 case：--shell 参数校验
#  用临时 SCRIPT_DIR 隔离，桩掉 install_tools.sh / config_alacritty.sh
# ─────────────────────────────────────────────
reset_suite "参数解析（隔离 SCRIPT_DIR）"

# 构建隔离执行环境
TEST_HOME="$WORK_ROOT/fakehome"
TEST_SCRIPT_DIR="$WORK_ROOT/scripts"
mkdir -p "$TEST_HOME" "$TEST_SCRIPT_DIR"

# 复制 install.sh 到隔离目录
cp "$INSTALL_SH" "$TEST_SCRIPT_DIR/install.sh"

# 桩 install_tools.sh：打印 env + 成功退出
cat > "$TEST_SCRIPT_DIR/install_tools.sh" <<'STUB'
#!/bin/bash
echo "[STUB install_tools] args: $*"
echo "[STUB install_tools] TOOLS_STEP_BASE=${TOOLS_STEP_BASE:-}"
echo "[STUB install_tools] TOOLS_STEP_TOTAL=${TOOLS_STEP_TOTAL:-}"
exit 0
STUB
chmod +x "$TEST_SCRIPT_DIR/install_tools.sh"

# 桩 config_alacritty.sh：成功退出
cat > "$TEST_SCRIPT_DIR/config_alacritty.sh" <<'STUB'
#!/bin/bash
echo "[STUB config_alacritty] args: $*"
exit 0
STUB
chmod +x "$TEST_SCRIPT_DIR/config_alacritty.sh"

run_install() {
    HOME="$TEST_HOME" USER="$TEST_HOME" \
    PATH="/usr/bin:/bin" \
    bash "$TEST_SCRIPT_DIR/install.sh" "$@" 2>&1
}

# --help 应打印帮助并退出 0
out=$(run_install --help)
assert_contains "$out" "用法" "--help 显示帮助"
assert_contains "$out" "--simple-menu" "帮助里包含 --simple-menu"
assert_contains "$out" "强制使用简单菜单" "帮助说明 --simple-menu 行为"

# 未知参数 → 错误退出
set +e
run_install --bogus-flag >/dev/null 2>&1
rc=$?
set -e
assert_eq "1" "$rc" "未知参数退出码 1"

# --shell 必须是 bash 或 zsh
set +e
run_install --shell fish >/dev/null 2>&1
rc=$?
set -e
assert_eq "1" "$rc" "非法 --shell 值退出 1"

# --all 模式识别（不真跑安装；执行可能因 stub 不完整中途失败，不影响断言）
set +e
out=$(run_install --all --no-term 2>&1)
set -e
assert_contains "$out" "全自动安装模式" "--all 模式识别"
assert_contains "$out" "[STUB install_tools]" "--all 调到了 install_tools 桩"

# --no-update 模式：透传到 install_tools 桩
set +e
out=$(run_install --all --no-term --no-update 2>&1)
set -e
assert_contains "$out" "TOOLS_STEP_TOTAL="      "--no-update 传了 TOOLS_STEP_TOTAL"
assert_contains "$out" "TOOLS_STEP_BASE=0"      "--no-update 传了 TOOLS_STEP_BASE=0"

# ─────────────────────────────────────────────
#  Simple 菜单：'q' 必须真退出（同样用隔离 SCRIPT_DIR）
# ─────────────────────────────────────────────
reset_suite "Simple 菜单交互"

# 'q' 触发后整脚本退出，不应继续 configure
set +e
out=$(printf 'q\n' | HOME="$TEST_HOME" bash "$TEST_SCRIPT_DIR/install.sh" 2>&1)
rc=$?
set -e
assert_contains "$out" "已取消" "'q' 触发已取消提示"
assert_eq "0" "$rc" "'q' 让脚本退出码 0"
if [[ "$out" == *"开始配置"* || "$out" == *"配置完成"* ]]; then
    record "'q' 后没有继续执行配置" 1
else
    record "'q' 后没有继续执行配置" 0
fi

# 空回车 + 确认 → 应进入 simple 菜单（无 TTY+fzf）→ 走到 execute_configuration
# 断言：出现"操作说明"（证明进了 simple 菜单）
out=$(printf '\nY\n' | HOME="$TEST_HOME" bash "$TEST_SCRIPT_DIR/install.sh" 2>&1 || true)
assert_contains "$out" "操作说明" "无 TTY+fzf 时进入 simple 菜单"

# ─────────────────────────────────────────────
#  fzf 默认全选绑定
# ─────────────────────────────────────────────
reset_suite "fzf 绑定"

# 抽取 fzf 命令行，验证关键绑定
fzf_block=$(awk '/^_menu_fzf\(\)/,/^}$/' "$INSTALL_SH")
assert_contains "$fzf_block" "--sync"             "fzf 加 --sync（关键：start 事件必须等输入读完）"
assert_contains "$fzf_block" "start:select-all"  "fzf 启动时全选（默认全选）"
assert_contains "$fzf_block" "ctrl-a:select-all" "Ctrl+A 全选"
assert_contains "$fzf_block" "ctrl-d:deselect-all" "Ctrl+D 全不选"

# ─────────────────────────────────────────────
#  ALL_ITEMS 完整性
# ─────────────────────────────────────────────
reset_suite "ALL_ITEMS 数据完整性"

assert_eq "13" "${#ALL_ITEMS[@]}" "13 个组件"

# 每个条目必须有 4 段 (id|icon|name|desc)
bad=0
for entry in "${ALL_ITEMS[@]}"; do
    IFS='|' read -r id icon name desc <<< "$entry"
    [ -n "$id" ]   || { bad=$((bad+1)); continue; }
    [ -n "$icon" ] || bad=$((bad+1))
    [ -n "$name" ] || bad=$((bad+1))
    [ -n "$desc" ] || bad=$((bad+1))
done
assert_eq "0" "$bad" "所有条目 id/icon/name/desc 都非空"

# 所有 id 必须唯一
declare -A seen_ids
dup=0
for entry in "${ALL_ITEMS[@]}"; do
    id="${entry%%|*}"
    if [ -n "${seen_ids[$id]:-}" ]; then dup=$((dup+1)); fi
    seen_ids[$id]=1
done
assert_eq "0" "$dup" "id 唯一"

# ─────────────────────────────────────────────
#  config_alacritty.sh（真实执行，不桩化）
# ─────────────────────────────────────────────
reset_suite "config_alacritty.sh"

CONFIG_SH="$ROOT_DIR/shell/config_alacritty.sh"
run_config() {
    local cfg_dir cfg_file zp
    cfg_dir=$(mktemp -d "$WORK_ROOT/config.XXXXXX")
    cfg_file="$cfg_dir/alacritty/alacritty.toml"
    # 默认创建 stub zellij；调用者可通过 ZELLIJ_PATH 环境变量覆盖
    if [ -z "${ZELLIJ_PATH:-}" ]; then
        mkdir -p "$cfg_dir/stub-zellij-dir"
        touch "$cfg_dir/stub-zellij-dir/zellij" && chmod +x "$cfg_dir/stub-zellij-dir/zellij"
        zp="$cfg_dir/stub-zellij-dir/zellij"
    else
        zp="$ZELLIJ_PATH"
    fi
    XDG_CONFIG_HOME="$cfg_dir" ZELLIJ_PATH="$zp" bash "$CONFIG_SH" "$@" >/dev/null 2>&1
    cat "$cfg_file" 2>/dev/null || echo "FILE_NOT_FOUND"
}

# 默认（无参数）：使用 monospace + bash
conf=$(run_config)
assert_contains "$conf" 'family = "monospace"'      "默认字体 monospace"
assert_contains "$conf" 'program = "bash"'          "默认 shell bash"
assert_fails  "默认无 zellij args" grep -q 'args = \[' <<< "$conf"

# 指定 font：使用 JetBrainsMono
conf=$(run_config font)
assert_contains "$conf" 'family = "JetBrainsMono Nerd Font Mono"' "font 参数生效"
assert_contains "$conf" 'program = "bash"'                       "font 不影响 shell"

# 指定 zellij：shell 设为 zellij
conf=$(run_config zellij)
assert_contains "$conf" '/zellij' "zellij 参数生效（路径含 zellij）"
assert_fails  "zellij 无 args 行" grep -q 'args = \[' <<< "$conf"
assert_contains "$conf" 'program = "'  "zellij 使用 path 值"

# zellij 二进制不存在时 fallback 到 bash
conf=$(ZELLIJ_PATH=/nonexistent/zellij run_config zellij)
assert_contains "$conf" 'program = "bash"' "zellij 二进制缺失时 fallback 到 bash"

# font + zellij 组合
conf=$(run_config font zellij)
assert_contains "$conf" 'family = "JetBrainsMono Nerd Font Mono"' "组合: 字体正确"
assert_contains "$conf" '/zellij' "组合: shell 正确"

# SHELL_TYPE 环境变量
conf=$(SHELL_TYPE=zsh run_config)
assert_contains "$conf" 'program = "zsh"' "SHELL_TYPE=zsh 生效"

# 完整配置关键字段
conf=$(run_config font)
assert_contains "$conf" 'live_config_reload = true' "general 段存在"
assert_contains "$conf" 'opacity = 0.92'            "window 段存在"
assert_contains "$conf" 'size = 18.0'              "font size 存在"
assert_contains "$conf" 'background = "0x1e1e2e"'   "颜色存在"
assert_contains "$conf" 'history = 100000'          "scrolling 存在"

# ─────────────────────────────────────────────
#  报告
# ─────────────────────────────────────────────
TOTAL=$((PASS + FAIL))
printf '\n%s══════════════════════════════════════════════%s\n' "$C_BOLD" "$C_RST"
if [ "$FAIL" -eq 0 ]; then
    printf '%s✓ 全部通过%s  %d/%d\n' "$C_GREEN" "$C_RST" "$PASS" "$TOTAL"
    exit 0
else
    printf '%s✗ 失败 %d 项%s  通过 %d/%d\n' "$C_RED" "$FAIL" "$C_RST" "$PASS" "$TOTAL"
    printf '\n%s失败用例:%s\n' "$C_RED" "$C_RST"
    for n in "${FAILED_NAMES[@]}"; do printf '  • %s\n' "$n"; done
    exit 1
fi

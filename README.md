# 1. 脚本说明

> 适用于 **Ubuntu 24.04 + Bash/Zsh**，一键安装并配置现代化终端工具集。
> 支持脚本重入（已安装的工具会自动跳过或检查更新）。
> 支持交互式选择和独立配置各个组件。

## 1.1. 功能概览

将 `ls`、`cat`、`find`、`grep`、`cd` 等老旧命令替换为现代化增强版，并配置 Alacritty 终端模拟器、Starship 主题、Zellij 多窗口管理，让终端体验焕然一新。

| 工具                      | 作用                    |
| ----------------------- | --------------------- |
| ＞ Alacritty Config     | GPU 加速终端配置           |
| lsd                     | `ls` 增强，彩色 + 图标       |
| bat                     | `cat` 增强，语法高亮 + 行号    |
| fd                      | `find` 增强，更快更智能       |
| ripgrep                 | `grep` 增强，极速代码搜索      |
| zoxide                  | `cd` 增强，智能目录跳转        |
| delta                   | Git diff 高亮，侧边对比 + 行号 |
| unzip                   | 解压工具，用于安装字体           |
| fzf                     | 通用模糊搜索神器              |
| zellij                  | 终端多窗口管理（tmux 替代）      |
| starship                | 极简 prompt 主题          |
| JetBrainsMono Nerd Font | 编程字体，图标支持             |
| Alacritty               | 终端模拟器配置               |
| Starship 主题             | catppuccin-powerline  |
| Shell 配置                | 初始化 hooks + 扩展配置      |

## 1.2. 脚本列表

本项目包含以下脚本：

| 脚本                    | 功能                              |
| --------------------- | ------------------------------- |
| `install.sh`          | **主入口脚本**，支持交互式选择、全自动安装、单独配置等模式 |
| `install_tools.sh`    | 工具安装脚本，只负责安装工具（不配置）             |
| `config_alacritty.sh` | Alacritty 终端配置脚本                |
| `uninstall.sh`        | 卸载脚本                            |

## 1.3. 使用方式

### 1.3.1. 主脚本 install.sh（推荐）

```bash
# 赋予执行权限后运行
chmod +x shell/install.sh
./shell/install.sh
```

**install.sh 支持以下模式：**

| 模式         | 命令                                       | 说明                             |
| ------------ | ---------------------------------------- | -------------------------------- |
| 交互式（默认）  | `./shell/install.sh` 或 `./shell/install.sh -i` | 交互式选择要配置的组件                      |
| 全自动安装      | `./shell/install.sh --all` 或 `./shell/install.sh -a` | 安装并配置所有组件                        |
| 只配置终端      | `./shell/install.sh --term alacritty`    | 只配置终端 Alacritty                  |
| 不配置终端      | `./shell/install.sh --all --no-term`     | 安装所有组件但不配置终端                    |
| 跳过 apt update | `./shell/install.sh --all --no-update`   | 跳过 `apt update`（加速测试/重跑）         |
| 指定 Shell   | `./shell/install.sh --shell zsh`         | 为 zsh shell 配置（默认 bash）          |
| 简单菜单       | `./shell/install.sh --simple-menu`       | 强制使用编号简单菜单（不使用 fzf）            |
| 查看帮助       | `./shell/install.sh --help`              | 显示所有选项和示例                        |

**交互模式可选组件（每个工具单独列出，支持多选）：**

```
   1. [✓]  ＞  Alacritty Config               - GPU 加速终端
   2. [✓]  🔤  JetBrainsMono Nerd Font        - 编程字体，图标支持
   3. [✓]  📦  lsd                            - ls 增强版，彩色 + 图标
   4. [✓]  📄  bat                            - cat 增强版，语法高亮 + 行号
   5. [✓]  🔍  fd                             - find 增强版，更快更智能
   6. [✓]  🔎  ripgrep                        - grep 增强版，极速代码搜索
   7. [✓]  🧭  zoxide                         - cd 增强版，智能目录跳转
   8. [✓]  📊  delta                          - git diff 高亮，侧边对比 + 行号
   9. [✓]  ✨  fzf                            - 通用模糊搜索神器
  10. [✓]  🚀  zellij                         - 终端多窗口管理（tmux 替代）
  11. [✓]  🎨  starship                       - 极简 prompt 主题
  12. [✓]  📦  unzip                          - 解压工具，用于安装字体
  13. [✓]  🐚  Shell Config                   - 初始化 hooks + 扩展别名
```

**菜单操作（简单模式）：**
- `1 3 5` — 切换编号对应项的勾选（空格分隔）
- `a` — 全选
- `n` — 全不选
- 直接回车 — 确认当前选择

**fzf 交互模式（推荐）：**
检测到 fzf 时自动启用，支持：
- `Tab` / `Shift+Tab` — 切换多选
- `Ctrl+A` — 全选
- `Ctrl+D` — 全不选
- `Enter` — 确认
- `Esc` — 取消

**关键行为：**
- 不勾选的项**不会安装、也不会写入配置**（别名、eval 等都跳过）
- 如果一个工具都没选，直接退出，不修改任何文件
- `~/.bashrc` / `~/.zshrc` 以**标记块**（`# >>> awesome-term initialize >>>`）形式注入，多次运行幂等，不污染已有内容
- 终端检测到 `fzf` 时自动启用 fzf 多选模式，可用 `--simple-menu` 强制切换到编号菜单

### 1.3.2. 直接安装工具(可选)

```bash
# 只安装工具，不进行配置
./shell/install_tools.sh --yes lsd bat fd zoxide fzf starship  # 示例：只安装部分工具
# 跳过 apt update（加速测试/重跑）
./shell/install_tools.sh --yes --no-update lsd bat fd            # 不执行 apt update
# 不带参数时直接退出，不做任何操作
```

### 1.3.3. 单独配置 Alacritty(可选)

```bash
# 只配置 Alacritty 终端
./shell/config_alacritty.sh
# 也可指定: ./shell/config_alacritty.sh font zellij
```

## 1.4. 目录结构（安装后）

```
~/.config/
├── alacritty/alacritty.toml         Alacritty 配置
├── starship.toml                    Starship 主题配置
├── bash/extras                      Bash 扩展配置（由 .bashrc source 引入）
└── zsh/extras                       Zsh 扩展配置（由 .zshrc source 引入）
~/.local/bin/
├── zellij                           终端多窗口管理
├── starship                         prompt 引擎
└── ...                              其他安装的工具
~/.local/share/fonts/JetBrainsMono/  编程字体
```

## 1.5. 注意事项

- 脚本依赖 `sudo apt` 安装系统包，需要管理员权限
- 如已安装 Homebrew，fzf 会优先通过 Homebrew 安装
- fzf 版本需 ≥ 0.48.0 才会启用 `--bash` 自动补全配置
- 安装完成后需执行 `source ~/.bashrc`（bash）或 `source ~/.zshrc`（zsh）或重启终端生效
- 脚本幂等设计，重复运行会自动跳过已安装的组件
- 支持 Bash 和 Zsh 两种 Shell，使用 `--shell` 参数指定
- 使用 `--no-term` 可跳过终端配置，适用于已有终端配置的情况

# 2. 开始使用

## 2.1. 日常命令速查

| 输入           | 实际命令          | 效果                          |
| ------------ | ------------- | --------------------------- |
| `ls`         | `lsd`         | 彩色 + 图标文件列表                 |
| `l` / `ll`   | `lsd -l`      | 详细列表（权限、大小、日期）              |
| `la`         | `lsd -a`      | 含隐藏文件                       |
| `lt`         | `lsd --tree`  | 树形目录结构                      |
| `cat file`   | `batcat file` | 语法高亮 + 行号查看文件               |
| `fd pattern` | `fdfind`      | 按文件名模糊搜索（自动忽略 `.gitignore`） |
| `rg pattern` | `rg`          | 按内容递归搜索（支持正则）               |
| `z keyword`  | `zoxide`      | 智能跳转到匹配最多的路径                |
| `git diff`   | `delta`       | 侧边对比 + 行号 + 语法高亮 diff       |

---

## 2.2. Alacritty — 终端模拟器

**配置文件**：`~/.config/alacritty/alacritty.toml`

**关键配置项**：

```toml
[general]
live_config_reload = true        # 修改配置后即时生效，无需重启终端

[window]
opacity = 0.92                   # 背景透明度（0=全透明，1=不透明）
decorations = "none"             # 隐藏窗口标题栏 / 无边框

[font.normal]
family = "JetBrainsMono Nerd Font Mono"  # 等宽字体 + Nerd Font 图标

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
```

**配置注意**：

- **`live_config_reload = true`**：修改配置文件后即时生效，无需重启终端
- **`decorations = "none"`**：窗口无标题栏，移动窗口需在桌面按住 `Alt` 拖动，或通过窗口管理器快捷键操作
- **`opacity = 0.92`**：透明度需桌面环境支持混成（GNOME 自带，其他环境可安装 `picom`），否则不生效但不会报错
- **`font.family = "JetBrainsMono Nerd Font Mono"`**：字体名必须与 fc-list 注册名完全一致（脚本安装后会校验），字体缺失时 Alacritty 静默回退到系统默认等宽字体

**快捷键**（配置对应 `[mouse]` + `[keyboard]` 节）：

| 快捷键             | 作用      |
| --------------- | ------- |
| `Shift+鼠标滚轮上/下` | 放大/缩小字体 |
| `Ctrl+0`        | 重置字体大小  |
| `Ctrl+Shift+C`  | 复制      |
| `Ctrl+Shift+V`  | 粘贴      |

> **为什么用 Shift 而非 Ctrl？** 由于启用了 Zellij，`Ctrl+鼠标滚轮` 会被 Zellij 拦截用于其窗格管理，Alacritty 收不到该事件。因此将缩放快捷键改为 `Shift+鼠标滚轮` 绕过冲突。
> 
> **Zellij 下的拷贝/粘贴变化**：Alacritty 的 `Ctrl+Shift+C` / `Ctrl+Shift+V` 在 Zellij 中失效。拷贝由 Zellij 的 `copy_on_select = true`（选中即拷）取代，无需按复制键；粘贴则通过 Zellij 的 `Ctrl+Shift+V` 完成。参见：[[#1.5.2.10 Zellij — 终端多窗口管理]]

> 完整指南：[Alacritty 官方配置文档](https://alacritty.org/config-alacritty.html)

---

## 2.3. lsd — 目录列表增强

**配置内容**（位于 `~/.config/bash/extras` 或 `~/.config/zsh/extras`）：

```bash
alias ls='lsd'
alias l='lsd -l'
alias la='lsd -a'
alias ll='lsd -l'
alias lt='lsd --tree'
```

**配置注意**：

- **图标显示**：lsd 默认启用图标，需安装 Nerd Font 才能正确渲染（脚本第 5 步已安装 JetBrainsMono Nerd Font）
- **字体故障**：若图标显示为方框，检查 Alacritty 配置中 `font.family` 是否为 `JetBrainsMono Nerd Font Mono`
- **`alias l='lsd -l'`**：`l` 和 `ll` 功能相同，`l` 更简短，`ll` 是肌肉记忆兼容

**常用操作**：

| 操作    | 命令          | 说明                |
| ----- | ----------- | ----------------- |
| 基本列表  | `ls`        | 彩色 + Nerd Font 图标 |
| 详细信息  | `l` 或 `ll`  | 权限、硬链接数、所有者、大小、日期 |
| 含隐藏文件 | `la`        | 显示以 `.` 开头的文件/目录  |
| 树形结构  | `lt`        | 类似 `tree` 命令      |
| 按时间排序 | `lsd -lt`   | 最新修改的文件排最前        |
| 按大小排序 | `lsd -lS`   | 最大文件排最前           |
| 只列目录  | `lsd -d */` | 仅列出子目录            |

> 完整指南：[lsd GitHub](https://github.com/lsd-rs/lsd#readme)

---

## 2.4. bat — 文件查看增强

**配置内容**（位于 `~/.config/bash/extras` 或 `~/.config/zsh/extras`）：

```bash
alias cat='batcat'
alias bat='batcat'
```

**配置注意**：

- **`batcat` 而非 `bat`**：Ubuntu 中 `bat` 包名冲突（与 `bacula` 相关），故二进制名为 `batcat`，脚本已设别名cat/bat
- **自动禁用高亮**：检测到 stdout 不是终端时（如管道），bat 自动禁用高亮，等效于 `--plain`
- **强制彩色管道**：`cat --color=always file | less -R`

**常用操作**：

| 操作      | 命令                             | 说明              |
| ------- | ------------------------------ | --------------- |
| 查看文件    | `cat file.py`                  | 自动语法高亮 + 行号     |
| 管道兼容    | `cat --plain`file              | 不带行号和装饰，适合管道    |
| 强制语言    | `cat --language=py file.xml`   | 强制按 Python 语法高亮 |
| 预览主题    | `cat --list-themes`            | 列出所有内置配色主题      |
| 测试主题    | `cat --theme=OneHalfDark file` | 用指定主题渲染文件预览效果   |
| 显示非打印字符 | `cat -A file`                  | 显示 tab、换行符等控制字符 |

> 完整指南：[bat GitHub](https://github.com/sharkdp/bat#readme)

---

## 2.5. fd — 文件搜索增强

**配置内容**（位于 `~/.config/bash/extras` 或 `~/.config/zsh/extras`）：

```bash
alias fd='fdfind'
```

**配置注意**：

- **`fdfind` 而非 `fd`**：Ubuntu 包名为 `fd-find`，二进制为 `fdfind`，脚本已设别名
- **默认忽略规则**：fd 默认忽略 `.gitignore` 中的文件及隐藏目录（日常使用更干净）
- **搜索全部**：需要搜索被忽略的文件时用 `fd -I`（`--no-ignore`）
- **`-t` / `--type` 类型筛选**：`f`（普通文件）、`d`（目录）、`l`（符号链接），可组合如 `-t f -t d`

**常用操作**：

| 操作    | 命令                                  | 说明                      |
| ----- | ----------------------------------- | ----------------------- |
| 基本搜索  | `fd keyword`                        | 递归搜索当前目录含 `keyword` 的文件 |
| 扩展名筛选 | `fd -e md`                          | 只搜索 Markdown 文件         |
| 包含隐藏  | `fd -H keyword`                     | 搜索隐藏目录或文件（如 `.config`）  |
| 区分大小写 | `fd -s Keyword`                     | 默认不大小写敏感，`-s` 启用大小写敏感   |
| 只搜文件  | `fd --type f`                       | 只搜索普通文件，排除目录、链接等        |
| 只搜目录  | `fd -t d src`                       | 只搜索目录类型                 |
| 指定路径  | `fd keyword ~/Documents`            | 在指定目录下搜索                |
| 执行命令  | `fd -e jpg -x ffmpeg -i {} {.}.png` | 对每个结果执行命令（`{.}`=无扩展名路径） |

> 完整指南：[fd 官方文档](https://github.com/sharkdp/fd#readme)

---

## 2.6. ripgrep (rg) — 内容搜索增强

**说明**：无别名，直接使用 `rg` 命令。

**配置注意**：

- **自动递归**：ripgrep 默认递归搜索，无需 `-r`
- **默认忽略**：自动跳过 `.gitignore` 中的文件和隐藏目录（与 fd 一致）
- **性能**：搜索速度远超 `grep -r`，特别适合大型代码库
- **搜索隐藏**：`rg --hidden` 搜索隐藏文件，`rg --no-ignore` 搜索被 gitignore 的文件
- **忽略规则**：在 Git 仓库中忽略行为与 fdfind（fd） 相同

**常用操作**：

| 操作    | 命令                     | 说明                                  |
| ----- | ---------------------- | ----------------------------------- |
| 基本搜索  | `rg pattern`           | 递归搜索当前目录                            |
| 扩展正则  | `rg 'foo\|bar'`        | 用 `\|` 表示或                          |
| 上下文行  | `rg -C 3 pattern`      | 显示匹配行前后各 3 行                        |
| 分别控制  | `rg -A 5 -B 5 pattern` | `-A` 后，`-B` 前                       |
| 文件类型  | `rg -t py pattern`     | 只搜索 Python 文件（`--type-list` 查看支持列表） |
| 反向匹配  | `rg -v pattern`        | 输出不匹配的行                             |
| 统计匹配  | `rg -c pattern`        | 只输出每个文件的匹配行数                        |
| 大小写敏感 | `rg -i Pattern`        | 默认大小写敏感，`-i` 启用大小写不敏感               |

> 完整指南：[ripgrep 官方文档](https://github.com/BurntSushi/ripgrep/blob/master/GUIDE.md)

---

## 2.7. zoxide — 智能目录跳转

**关键配置**（位于 `~/.bashrc` 或 `~/.zshrc`）：

```bash
eval "$(zoxide init bash)"   # 对于 Bash
eval "$(zoxide init zsh)"    # 对于 Zsh
```

> 这行命令会动态生成 `z` 和 `zi` 两个 Shell 函数（而非普通别名），分别对应 `zoxide query` 和 `zoxide query --interactive`，可通过 `type z` / `type zi` 查看完整定义。

**配置注意**：

- **Shell 支持**：支持 Bash 和 Zsh，根据 `--shell` 参数自动配置到对应文件
- **学习机制**：zoxide 根据使用频率和最近性自动排名，越常去的目录排越前
- **冷启动**：首次使用需积累数据，建议先手动 `cd` 到常用目录几次
- **Tab 补全**：`z foo<Tab>` 列出所有匹配项（需已安装对应的补全包）
- **数据文件**：存储在 `~/.local/share/zoxide/db.zo`，删除会清空所有学习数据
- **查询不跳转**：`zoxide query -l proj` 列出匹配路径及分数，适合脚本中使用

**常用操作**：

| 操作   | 命令                     | 说明                        |
| ---- | ---------------------- | ------------------------- |
| 基本跳转 | `z proj`               | 跳转到匹配 `proj` 的最近路径        |
| 多关键词 | `z foo bar`            | 跳转到同时包含 `foo` 和 `bar` 的路径 |
| 回退   | `z -`                  | 等价于 `cd -`，回到上一目录         |
| 交互选择 | `zi`                   | 用 fzf 交互式选择历史目录           |
| 查询排名 | `zoxide query -l proj` | 列出所有匹配路径                  |

> 完整指南：[zoxide 官方文档](https://github.com/ajeetdsouza/zoxide#readme)

---

## 2.8. fzf — 通用模糊搜索

**关键配置**（位于 `~/.bashrc` 或 `~/.zshrc`）：

```bash
# fzf ≥ 0.48.0 时启用
eval "$(fzf --bash)"   # 对于 Bash
eval "$(fzf --zsh)"    # 对于 Zsh
```

**脚本自动配置的环境变量**（位于 `~/.config/bash/extras` 或 `~/.config/zsh/extras`）：

```bash
# 已由脚本写入
# 搜索普通文件
export FZF_DEFAULT_COMMAND='fd --type f'
```

**配置注意**：

- **版本要求**：[内置快捷键](#shortcut) 由 `fzf --bash` 提供
- **`FZF_DEFAULT_COMMAND`**：只在 fzf 没有输入管道时生效（如直接运行 `fzf` 或按 `Ctrl+T`）
- **`--preview` 不要写入 `FZF_DEFAULT_OPTS`**：fzf 是通用文本过滤器，不是文件查找器。若全局预设 `--preview 'bat {}'`，在非文件输入场景下会出错。例如按 `Ctrl+R` 搜索命令历史时，bat 会把每一条历史命令（如 `git log --oneline`）当作文件路径去打开，弹出错误提示 `[Error reading ...]`，干扰操作。仅在确认输入为文件路径时手动传入 `--preview 'batcat --color=always {}'` 即可
- **预览命令需使用原生命令**：fzf 的 `--preview` 在独立子进程中执行，不加载 `.bashrc`，因此别名（如 `alias cat='batcat'`）不生效，必须直接写 `batcat`、`fdfind` 等原始二进制名
- **无快捷键场景**：不习惯[内置快捷键](#shortcut)的，可用管道 `命令 | fzf` 在任何场景使用

**内置快捷键**： <a id="shortcut"></a>

| 触发方式           | 功能       |
| -------------- | -------- |
| `Shift+Ctrl+t` | 选择文件/目录  |
| `Ctrl+r`       | 模糊搜索命令历史 |
| `Alt+c`        | 选择子目录    |

**管道用法示例**：

```bash
# 交互式选择文件编辑（非文件输入，无需预览）
nvim $(fzf)

# 按内容搜索文件后预览确认（先 rg 缩小范围，预览才有意义）
rg -l 'class Foo' | fzf --preview 'batcat --color=always {}'

# 搜索代码时同时看上下文行（rg 输出含行号，确认后再打开）
rg -n 'FIXME' | fzf --preview 'batcat --color=always {1}'

# 交互式 kill 进程（非文件输入，不用预览）
kill -9 $(ps aux | fzf | awk '{print $2}')
```

> 完整指南：[fzf 官方 README](https://github.com/junegunn/fzf#usage)

---

## 2.9. Starship — Shell 提示符

**配置文件**：`~/.config/starship.toml`

脚本应用了 `catppuccin-powerline` 预设，并修改了以下配置：

```toml
[line_break]
disabled = false        # 命令提示符分两行，方便输入要执行的命令
```

安装后提示符类似：

```
󰕈 yanbaoliang …/awesome-term   main !?   12:46   in 1h21m11s852ms
❯
```

| 显示内容    | 说明                                       |
| ------- | ---------------------------------------- |
| 当前目录    | 自动截断：`…/wechat-acp-bridge`               |
| Git 分支  | `on  main`，带 `[!]`（未提交）、`[?]`（未跟踪）等状态标记 |
| 命令耗时    | 超过阈值（默认 5s）时显示                           |
| 上一命令退出码 | 失败时显示红色错误码                               |

**配置注意**：

- **预设切换**：`starship preset <名称>` 可换不同风格（如 `starship preset nerd-font-symbols -o ~/.config/starship.toml`）
- **预设列表**：[Starship Presets](https://starship.rs/presets/)

> 完整指南：[Starship 官方文档](https://starship.rs/config/)

---

## 2.10. Git Delta — Diff 高亮增强

**配置文件**：`~/.gitconfig`（`git config --global` 写入）

**关键 Git 配置**：

```ini
[core]
    pager = delta                     # 所有 Git 分页输出走 delta
[interactive]
    diffFilter = delta --color-only   # git add -p 等交互命令也高亮
[delta]
    navigate = true                   # 支持 n/N 在 diff 块间跳转
    side-by-side = true               # 左右对比显示
    line-numbers = true               # 显示行号
    syntax-theme = "Visual Studio Dark+"  # 配色主题
[merge]
    conflictStyle = zdiff3            # 合并冲突显示更丰富的上下文
[alias]
    df = diff                         # git df 代替 git diff
```

显示效果示意：

```
┌──────────────────────────┬──────────────────────────┐
│ src/main.rs (old)        │ src/main.rs (new)        │
├──────────────────────────┼──────────────────────────┤
│  · old_line              │  · new_line              │
│  · unchanged_line        │  · unchanged_line        │
│                          │  · added_line            │
└──────────────────────────┴──────────────────────────┘
```

**配置注意**：

- **`side-by-side = true`**：屏幕宽度不足时自动回退为上下对比，无需手动调整
- **临时还原**：delta 异常时用 `PAGER=less git diff`（设置环境变量 `PAGER` 为 `less`，临时覆盖 Git 默认的 delta 分页器，仅本条命令生效）临时切回默认分页器
- **主题浏览**：`delta --list-syntax-themes` | `less` 查看所有可选主题
- **Git 别名**：脚本已自动设置 `git config --global alias.df 'diff'`，之后可直接用 `git df` 代替 `git diff`

> 完整指南：[delta GitHub](https://github.com/dandavison/delta#readme)

---

## 2.11. Zellij — 终端多窗口管理

**启用方式**：Alacritty 配置中指定启动时直接进入 Zellij

```toml
[terminal.shell]
program = "bash"
args = ["-c", "/home/user/.local/bin/zellij"]
```

**配置文件**：`~/.config/zellij/config.kdl`

默认配置中：

```kdl
// Toggle enabling the mouse mode.
// On certain configurations, or terminals this could
// potentially interfere with copying text.
// Options:
//   - true (default)
//   - false
...
// Choose the destination for copied text
...
// Options:
// - system (default)
// - primary
//
// copy_clipboard "primary"
...
// Enable automatic copying (and clearing) of selection when releasing mouse
// Default: true
//
// copy_on_select true
```

Zellij 采用**模式驱动**的快捷键设计：按 `Ctrl+?` 进入对应子模式，然后**松开 Ctrl** 用单键操作；按 `Esc` 返回 normal 模式。例如 `Ctrl+p` 进入窗格模式 → `x` 关闭窗格 → `Esc` 返回。`Alt+?` 类快捷键则在 normal 模式下直接可用，无需先进入子模式。

### 2.11.1. 全局快捷键（normal / locked 模式下通用）

| 快捷键                       | 作用                                  |
| ------------------------- | ----------------------------------- |
| 选择文字                      | 自动复制到系统剪贴板（`copy_on_select = true`） |
| `Ctrl+Shift+V`            | 粘贴                                  |
| `Ctrl+q`                  | 退出 Zellij                           |
| `Ctrl+g`                  | 切换 normal ↔ locked 锁定模式             |
| `Alt+n`                   | 新建窗格（自动布局）                          |
| `Alt+f`                   | 切换浮动窗格                              |
| `Alt+h/j/k/l` / `Alt+方向键` | 移动焦点（h=左, j=下, k=上, l=右）            |
| `Alt+=` / `Alt++`         | 放大当前窗格                              |
| `Alt+-`                   | 缩小当前窗格                              |
| `Alt+[` / `Alt+]`         | 切换上一组 / 下一组布局                       |
| `Alt+i` / `Alt+o`         | 将当前标签页左移 / 右移                       |
| `Esc`                     | 返回 normal 模式（从任何子模式退出）              |

### 2.11.2. 窗格模式（按 `Ctrl+p` 进入）

| 快捷键               | 作用               |
| ----------------- | ---------------- |
| `h/j/k/l` / `方向键` | 移动焦点到相邻窗格        |
| `n`               | 新建窗格             |
| `d`               | 下方新建窗格           |
| `r`               | 右方新建窗格           |
| `s`               | 堆叠新建窗格           |
| `x`               | 关闭当前窗格           |
| `f`               | 当前窗格全屏切换         |
| `z`               | 切换窗格边框显示         |
| `w`               | 切换浮动窗格显示         |
| `e`               | 切换窗格嵌入 / 浮动      |
| `p`               | 在堆叠窗格间切换焦点       |
| `i`               | 固定/取消固定窗格（滚动不跟随） |
| `c`               | 重命名当前窗格          |

### 2.11.3. 标签页模式（按 `Ctrl+t` 进入）

| 快捷键                    | 作用                   |
| ---------------------- | -------------------- |
| `n`                    | 新建标签页                |
| `x`                    | 关闭当前标签页              |
| `h`/`Left`/`k`/`Up`    | 切换到上一个标签页            |
| `l`/`Right`/`j`/`Down` | 切换到下一个标签页            |
| `Tab`                  | 在最近两个标签页间切换          |
| `1` ~ `9`              | 直接跳转到第 1～9 个标签页      |
| `r`                    | 重命名当前标签页             |
| `s`                    | 切换同步输入模式（所有窗格同步键盘输入） |
| `b`                    | 将当前窗格分离为新标签页         |
| `]` / `[`              | 将窗格右移 / 左移到相邻标签页     |

### 2.11.4. 滚动模式（按 `Ctrl+s` 进入）

| 快捷键                                   | 作用            |
| ------------------------------------- | ------------- |
| `j` / `Down`                          | 向下滚动 1 行      |
| `k` / `Up`                            | 向上滚动 1 行      |
| `Ctrl+f` / `PageDown` / `l` / `Right` | 向下翻页          |
| `Ctrl+b` / `PageUp` / `h` / `Left`    | 向上翻页          |
| `d` / `u`                             | 向下 / 上翻半页     |
| `Ctrl+c`                              | 滚动到底部（回到最新输出） |
| `s`                                   | 进入搜索模式        |
| `e`                                   | 用编辑器打开回滚缓冲区   |
| `鼠标滚动` / `PgUp` / `PgDn`              | 翻页浏览输出        |

### 2.11.5. 搜索模式（在滚动模式中按 `s` 进入）

| 快捷键 | 作用       |
| --- | -------- |
| `n` | 下一个匹配    |
| `p` | 上一个匹配    |
| `c` | 切换大小写敏感  |
| `w` | 切换是否循环搜索 |
| `o` | 切换全词匹配   |

### 2.11.6. 调整大小模式（按 `Ctrl+n` 进入）

| 快捷键                     | 作用              |
| ----------------------- | --------------- |
| `h`/`j`/`k`/`l` / `方向键` | 向该方向扩大窗格        |
| `H`/`J`/`K`/`L`         | 向该方向缩小窗格（Shift） |
| `=` / `+`               | 均匀增大所有窗格        |
| `-`                     | 均匀缩小所有窗格        |

**配置注意**：

- **`exit` 关闭终端**：Zellij 退出后 Alacritty 也会随之关闭（因为 Alacritty 的 shell 就是 `zellij`）
- **模式驱动**：所有操作用 `Ctrl+?` 进入子模式 → 单键操作 → `Esc` 返回 normal，无需记忆大量组合键
- **鼠标操作与 Shift 透传**：`mouse_mode` 默认开启，Zellij 接管鼠标事件以提供窗格内文字选择、复制等能力。当需要执行终端原生操作（如跨窗格选择文字、点击链接、中键粘贴、使用终端原生滚动）时，**按住 <kbd>Shift</kbd> 再操作鼠标**，即可临时透传鼠标事件到 Alacritiy 原生处理。这也是在 Zellij 内使用中键粘贴（`Shift+中键`）的唯一方式。
- **两种选择方式的区别**：
  - **直接鼠标拖选**（不按 Shift）：Zellij 接管，选择范围**不超出当前窗格**，松开即自动复制到系统剪贴板
  - **按住 Shift 拖选**：透传终端原生，可**跨窗格选择**，选择范围不受 Zellij 约束

> 完整指南：[Zellij 官方文档](https://zellij.dev/documentation/)
> 快捷键速查：[Zellij Keybindings](https://zellij.dev/documentation/keybindings.html)

---

## 2.12. 高效组合工作流

```bash
# 1. 快速编辑项目文件
cd $(z proj)                # 跳转到项目目录
nvim $(fd -e py | fzf)       # 交互式选择 Python 文件编辑

# 2. 搜索代码并定位
rg -n 'FIXME' --color=always | fzf --preview 'batcat --color=always {1}'

# 3. Git 交互
git log --oneline | fzf --preview 'git show --stat {1}' | awk '{print $1}'

# 4. 快速查看目录
z project && lt              # 跳到项目并查看树形结构
la                           # 查看含隐藏文件的详细信息

# 5. 文件内容查找 + 编辑
nvim $(rg -l 'TODO' | fzf)   # 搜索含 TODO 的文件并选择编辑

# 6. 多选文件
# 多选 .log 文件（Tab/Shift-Tab 标记，Enter 确认）
fd -e log -H | fzf -m
```

---

## 2.13. 故障排查

| 问题                  | 可能原因          | 解决方法                                                |
| ------------------- | ------------- | --------------------------------------------------- |
| 图标显示为方框             | Nerd Font 未生效 | 检查 Alacritty 字体设为 `JetBrainsMono Nerd Font Mono`    |
| `cat` 提示命令未找到       | `batcat` 未安装  | 执行 `which batcat` 确认，否则重装 `sudo apt install bat`    |
| `fd` 提示未找到          | 别名未加载         | 执行 `source ~/.bashrc`（bash）或 `source ~/.zshrc`（zsh） |
| `z` 不跳转             | 未积累数据         | 先手动用 `cd` 去常用目录几次，再试 `z`                            |
| git diff 没有侧边对比     | 终端宽度不足        | 放大窗口或缩小字体，delta 自动处理                                |
| 使用 zsh 配置后无效果       | 未切换 Shell     | 执行 `chsh -s $(which zsh)` 切换默认 shell，重启终端           |
| 使用 --no-term 后终端未配置 | 参数生效          | 如需配置终端，重新运行不带 `--no-term` 的命令                       |

# 3. 3 常见问题 (FAQ)

## 3.1. 支持哪些 Shell？

支持 **Bash** 和 **Zsh** 两种 Shell。使用 `--shell` 参数指定：

```bash
# 为 Bash 配置（默认）
./shell/install.sh -i

# 为 Zsh 配置
./shell/install.sh -i --shell zsh
```

## 3.2. 如何切换到 Zsh？

```bash
# 安装 zsh
sudo apt install zsh

# 使用脚本配置
./shell/install.sh --shell zsh

# 切换默认 shell
chsh -s $(which zsh)

# 重启终端生效
```

## 3.3. --no-term 参数有什么用？

`--no-term` 参数跳过 Alacritty 终端配置，适用于以下情况：

- 已经配置了其他终端（如 GNOME Terminal、Kitty 等）
- 使用 SSH 远程连接（不涉及本地终端配置）
- 只想安装工具，不想修改终端配置

```bash
# 安装所有组件但不配置终端
./shell/install.sh --all --no-term
```

## 3.4. 如何只更新已安装的工具？

直接运行 `install_tools.sh`，传入要更新的工具 ID：

```bash
./shell/install_tools.sh --yes lsd bat fd zoxide fzf starship
```

或者：

```bash
./shell/install.sh --all --no-term
```

## 3.5. 如何卸载？

运行卸载脚本：

```bash
./shell/uninstall.sh
```

## 3.6. 配置文件在哪里？

| 配置项       | Bash                                 | Zsh                    |
| --------- | ------------------------------------ | ---------------------- |
| Shell 配置  | `~/.bashrc`                          | `~/.zshrc`             |
| 扩展配置      | `~/.config/bash/extras`              | `~/.config/zsh/extras` |
| Alacritty | `~/.config/alacritty/alacritty.toml` | 同 Bash                 |
| Starship  | `~/.config/starship.toml`            | 同 Bash                 |
| Zellij    | `~/.config/zellij/config.kdl`        | 同 Bash                 |

## 3.7. 脚本可以重复运行吗？

可以，所有脚本都支持幂等操作：

- `install_tools.sh`：自动检测并跳过已安装的工具
- `config_alacritty.sh`：覆盖现有配置
- `install.sh`：根据选择的组件重新配置

# 4. License



MIT 许可证 - 详见 [MIT LICENSE](https://opensource.org/license/mit)。

# 5. 参考

## 5.1. [awesome-terminals](https://github.com/cdleon/awesome-terminals)

## 5.2. [terminal-boost](https://github.com/joeseesun/terminal-boost)

## 5.3. [term](https://github.com/msdeleyto/term)

## 5.4. [custom-terminal](https://github.com/marchetti2/custom-terminal)

## 5.5. [cool-terminal-setup](https://github.com/cybertechajju/cool-terminal-setup-)

## 5.6. [style-linux-terminal](https://github.com/giorgitchanturidze/style-linux-terminal)

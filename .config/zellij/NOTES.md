# Zellij on Windows 注意事项

适用：Zellij 0.46.1 + WezTerm + Windows。只保留已验证结论和仍然有效的坑。

## 结构

- WezTerm 负责 workspace/tab；Zellij 每个 workspace 一个 session。
- `Ctrl-a`：WezTerm leader；`Ctrl-g`：Zellij prefix。
- 不用 `Ctrl-h/j/k/l` 做 pane 导航：Windows 控制台里它们与 Backspace / Enter / Ctrl-L 同字节。用 `Ctrl-g` 模式或 Alt 组合。
- Zellij 鼠标处理关闭（`mouse_mode false`），选区交给终端。

## 入口

| 命令 | 用途 |
|---|---|
| `zellij` | default 布局，`~/Downloads` 一个 shell |
| `zellij --layout minimal` | 同上 + zjstatus |
| `zellij-session.sh .` | 以当前目录名创建/连接 session |

- `zellij --session X` 只 attach，不创建；创建 session 必须有真实交互终端。
- 布局：`default` / `minimal` / `two-panes`。

## 当前 config.kdl

- `default_shell "cmd.exe"`、`default_layout "default"`、`session_serialization true`、`serialize_pane_viewport false`、`tab_name_to_number false`、`default_tab_bar false`、`mouse_mode false`、`include "themes.kdl"`。
- keybinds：`Ctrl-g` 进 Tmux 模式；Tmux 模式 `1..9` 跳 tab；`shared` / `normal` / `move` 各自解绑 `Ctrl-h/j/k/l`。

## 坑（已验证）

### Tab 名

- Zellij 0.46 用当前 pane 标题命名 tab；pane 里是未改名的 `cmd.exe` 时，tab 名就是 `cmd.exe ...`。
- 在 pane 内改标题用 Clink 的 `console.settitle(leaf)`（全局 `console` 表）。不要 `os.execute('title ...')`：Clink 会加引号、可能吞反斜杠，显示成 `1:"Downloads"`。
- `clink.console` 在脚本上下文是 nil；`clink lua -e` 没有交互表，探测要从 `clink.onbeginedit` 钩子做。
- 给 `default_tab_template` 加 pane 会让 0.46 把 tab 名改成 `Tab #1`，但 `query-tab-names` 仍报旧名。

### 按键

- `Ctrl-Space` 到不了 pane（ConPTY 丢 NUL）；改用 `Alt-/`。
- `unbind` 只作用于当前模式；`shared` / `normal` / `move` 要各自解绑。

### pane 与 CLI

- 从 keybind 的 `Run` pane 里执行 `zellij action list-panes` 返回空表。
- `new-pane --in-place` 不能和 `--direction` 同用。
- 多个 session 时 `zellij action` 必须带 `--session`；`EXITED` 残留 session 用 `zellij delete-session <name>` 删（`kill-session` 删不掉）。
- `zellij --layout swap` 不是 session 布局，只会得到没有 tab 的 session。
- KDL 注释只认 `//`；`#` 会报 `Failed to deserialize KDL node`。

### 鼠标

- `HKCU\Console` 的 `QuickEdit = 1`：点击会暂停输出，再点可能直接杀掉全屏程序。Zellij 右键菜单已关，选区和复制用终端自身。

### 粘贴

- 多行粘贴被拆成 3 个 `Write`（起始标记、正文、结束标记），顺序无保证；nvim 把标记当按键，首行出现 `+q4D73` 之类的垃圾，文件内容仍正确。
- `xterm-256color` 下 `t_BE` / `t_BR` / `t_PS` / `t_PE` / `t_BD` 为空，在 `init.lua` 里设置也无效。
- 一次坏粘贴会让 nvim 卡在 dangling paste（neovim#10865），该实例里 `p` / `P` 失效。
- 规避：多行内容在 WezTerm tab（不经过 Zellij）里编辑，再 `:w` / `:r`。

### nvim

- `E1568: Terminal did not respond to DSR request for 'background' color`：nvim 0.12.6 询问终端背景色，查询穿过 cmd ConPTY + Zellij 后没人应答。在 Zellij 内跳过该查询，不要改 Zellij。

## TODO

- `swap.kdl` / 预设布局已移除；真用到再加。
- 上游修好 Windows 粘贴（zellij #5333、#5335）后，再评估去掉 WezTerm 层。

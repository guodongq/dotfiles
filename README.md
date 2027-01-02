# Dotfiles

macOS 个人配置（zsh、Git、tmux、Neovim 0.12+），使用 [Dotbot](https://github.com/anishathalye/dotbot) 管理。

## 新机安装

先安装 [Homebrew](https://brew.sh/)，然后执行：

```sh
brew install dotbot neovim tmux git-lfs ripgrep fd tree-sitter-cli buf lua-language-server node go
git clone https://github.com/guodongq/dotfiles.git ~/.dotfiles
cd ~/.dotfiles && ./install
```

安装会创建软链接，并按需安装 Oh My Zsh 及其插件。已有的同名文件或链接不会被覆盖；如有冲突，先备份再重试。
首次打开 Neovim 时会自动安装插件；缺少的语言服务或格式化工具可通过 Homebrew 或 `:Mason` 安装。

## 日常维护

仓库根目录对应 `~/`，例如 `.config/nvim` 对应 `~/.config/nvim`。软链接指向同一份文件，直接编辑任意一边即可。

```sh
cd ~/.dotfiles
./install             # 安装或补齐软链接
./install --dry-run   # 预览安装操作
git status            # 查看变更
git diff              # 查看具体修改
git add -A            # 暂存变更
git diff --cached     # 检查待提交内容
git commit -m "Update zsh"
git push
git pull && ./install # 提交本地修改后拉取并应用更新
```

新增配置时，按 `~/` 中的路径放进仓库，在 `install.conf.yaml` 的 `link` 中添加映射，再运行 `./install`。取消管理时，删除映射并手动删除对应的软链接。

## 本机独立配置

`~/.zshrc.local` 和 `~/.gitconfig.local` 会自动加载，但不由 Dotbot 管理，也不要提交密钥或凭据。
例如设置本机 Git 身份：

```sh
git config --file ~/.gitconfig.local user.name "Your Name"
git config --file ~/.gitconfig.local user.email "you@example.com"
```

## 常用快捷键

### tmux（前缀 `<C-b>`）

- `|` / `-` / `c`：左右分屏 / 上下分屏 / 新窗口（继承当前目录）
- `h/j/k/l` / `H/J/K/L`：切换窗格 / 调整窗格大小
- `z` / `d` / `r`：缩放窗格 / 脱离会话（`tmux attach` 恢复） / 重载配置
- `[`：进入 Vi 复制模式（`v` 选择、`C-v` 块选、`y` 复制到系统剪贴板）

### Neovim（Leader `<Space>`，停顿可看 `which-key`）

- **文件与窗口**：`<leader><space>` 找文件（含隐藏文件）、`<leader>/` 全局搜、`<leader>ss` 全局替换、`<leader>sw` 搜光标词/选区、`<leader>sr` 最近文件、`<leader>sR` 恢复上次搜索、`<leader>sp` 切项目、`<leader>sq`/`<leader>sj` Quickfix/跳转列表、`<leader>,` 切 buffer、`<leader>e` 文件树、`[b`/`]b` 切上/下 buffer、`<leader>bd`/`<leader>bo` 关闭当前/其他 buffer、`<leader>q` 退出、`<C-h/j/k/l>` 切窗口、`<C-Up/Down/Left/Right>` 调窗大小、`<leader>uz` 最大化当前窗口
- **编辑与 Markdown**：`jk` 退出插入、`<C-l>` 插入模式右移、`sa`/`sd`/`sr` 包裹符号、`[[`/`]]` 跳上/下一个同词引用、`[e`/`]e` 跳上/下一个 Error、`<C-/>` 开关浮动终端、`<Esc><Esc>` 离开终端、`<leader>uu` 撤销树；Markdown 默认显示原始语法（`<leader>um` 开关行内渲染、`<leader>cp` 浏览器实时预览含 Mermaid）、`gO` 标题大纲、`za` 折叠章节、保存时 Prettier 格式化，`<leader>us` 开关拼写检查
- **代码与 LSP**：`gd`/`gD`/`gO` 定义/声明/文档符号、`grr`/`gri`/`grt` 引用/实现/类型定义、`K` 文档、`gl` 行诊断、`<leader>cS` 工作区符号、`<leader>cd`/`<leader>cD` 全部/当前诊断、`<leader>ca` Code Action、`<leader>cr` 重命名、`<leader>cf` 格式化、`<leader>ch` C/C++ 切头/源文件、`<leader>uf`/`<leader>uh`/`<leader>ui` 开关自动格式化/内联提示/行内补全
- **AI 与补全**：首次运行 `:LspCopilotSignIn` 登录 Copilot；`<leader>aa`（普通/可视）向 Copilot 提问并自动发送提交（直接回车默认解释选中代码或当前位置），`<leader>ac` 开关 Copilot CLI 面板（面板内 `<C-h>` 回代码、`<C-.>` 隐藏、`<C-p>` 预设指令）；补全先选再 `<CR>` 接受（避免误换行），`<Tab>` 跳 snippet / NES / 行内补全
- **语言工具**：优先使用 `PATH` 中的系统工具，Mason 作为兜底（用 `:Mason` 管理）。扩展语言时修改 `.config/nvim/lua/plugins/lsp.lua` 中的 `servers` 和 `formatters`。

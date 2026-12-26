# Dotfiles

macOS 个人配置（zsh、Git、tmux、Neovim 0.12+），使用 [Dotbot](https://github.com/anishathalye/dotbot) 管理。

## 新机安装

先安装 [Homebrew](https://brew.sh/)，然后执行：

```sh
brew install dotbot neovim tmux git-lfs ripgrep fd tree-sitter-cli buf lazygit lua-language-server node go
git clone https://github.com/guodongq/dotfiles.git ~/.dotfiles
cd ~/.dotfiles && ./install
```

安装会创建软链接，并按需安装 Oh My Zsh 及其插件。已有的同名文件或链接不会被覆盖；如有冲突，先备份再重试。
首次打开 Neovim 文件时会自动安装插件、语言服务和格式化工具；等待完成后重启 Neovim。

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

- **文件与窗口**：`<leader><space>` 找文件、`<leader>/` 全局搜、`<leader>ss` 全局替换、`<leader>sR` 恢复上次搜索、`<leader>sq`/`<leader>sj` Quickfix/跳转列表、`<leader>,` 切 buffer、`<leader>e` 文件树、`<leader>bn`/`<leader>bp`/`<leader>bl`/`<leader>bd`/`<leader>bD` 管理 buffer、`<leader>q` 退出、`<C-h/j/k/l>` 切窗口
- **编辑与工具**：`jk` 退出插入、`<C-l>` 插入模式右移、`s`/`S` Flash 跳转、`gsa`/`gsd`/`gsr` 包裹符号、`[f`/`]f` 与 `[c`/`]c` 函数/类跳转、`[h`/`]h` 与 `gh`/`gH` Git hunk 跳转/暂存还原、`<C-/>` 开关终端、`<Esc><Esc>` 离开终端、`<leader>gg` Lazygit、`<leader>gb` 行级 Blame、`<leader>gd` 行内 diff、`<leader>gs`/`<leader>gh` Git 状态/文件历史、`<leader>uu` 撤销树
- **代码与 LSP**：`gd` 定义、`grr` 引用、`gri` 实现、`K` 文档、`gl` 行诊断、`<leader>ci`/`<leader>co` 调用层级、`<leader>ch` C/C++ 切头/源文件、`<leader>cd`/`<leader>cD` 全部/当前诊断、`<leader>ca` Code Action、`<leader>cr` 重命名、`<leader>cf` 格式化、`<leader>ct` 跑文件/测试、`<leader>uf`/`<leader>uh`/`<leader>ui` 开关保存格式化/内联提示/行内补全
- **AI 与补全**：首次运行 `:LspCopilotSignIn` 登录 Copilot；`<leader>aa` 弹窗发自定义 prompt、`<leader>ac` Copilot CLI、`<leader>ap` 预设提示、Picker 内 `<A-a>` 发送到 CLI；补全 `<CR>` 接受，`<Tab>` 跳 snippet / NES / 行内补全
- **语言工具**：语言服务优先使用已安装的程序，缺少的工具由 Mason 安装；用 `:Mason` 查看。扩展语言时修改 `.config/nvim/lua/plugins/lsp.lua` 中的 `servers` / `formatters` / `tools`。

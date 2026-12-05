# Dotfiles

macOS 个人配置（zsh、Git、tmux、Neovim 0.12+），使用 [chezmoi](https://www.chezmoi.io/) 管理。

## 新机安装

```sh
brew install chezmoi
chezmoi init --apply https://github.com/guodongq/dotfiles.git
```

如果把仓库放在 `~/.dotfiles`（而非默认的 `~/.local/share/chezmoi`），在 `~/.config/chezmoi/chezmoi.toml` 中指定源目录后执行 `chezmoi apply`：

```toml
sourceDir = "/Users/<your-username>/.dotfiles"
```

常用 CLI 工具（可选）：

```sh
brew install neovim tmux ripgrep fd tree-sitter-cli buf git-lfs node go
```

## 常用维护命令

| 命令 | 用途 |
| --- | --- |
| `chezmoi diff` | 预览源目录与 `~/` 的差异（应用前先看） |
| `chezmoi apply` | 应用所有配置到 `~/`（`-v` 显示详情） |
| `chezmoi status` | 查看待同步或本地已改动的文件 |
| `chezmoi edit ~/.zshrc` | 编辑源文件（加 `--apply` 保存后立即生效） |
| `chezmoi re-add` | 直接改了 `~/` 下的文件后，反向同步回源目录 |
| `chezmoi add ~/.foo` | 将新文件加入 chezmoi 管理 |
| `chezmoi forget ~/.foo` | 取消管理某个文件（不删本地文件） |
| `chezmoi cd` | 进入源目录，方便执行 `git status` / `commit` / `push` |
| `chezmoi update` | 拉取远程最新提交（`git pull`）并自动 `apply` |
| `chezmoi managed` | 查看所有受管理的目标文件 |

### 典型更新流程

```sh
# 方式 1：编辑源文件并立即生效（推荐）
chezmoi edit --apply ~/.zshrc

# 方式 2：直接改了 ~/.zshrc 后同步回仓库
chezmoi re-add ~/.zshrc

# 提交推送
chezmoi cd
git status && git add -A && git commit -m "Update zshrc" && git push
```

## 目录与命名说明

`.chezmoiroot` 将 `home/` 设为源根目录，只用到两条规则：

- `dot_` → `.`（如 `home/dot_zshrc` → `~/.zshrc`，`home/dot_config/nvim` → `~/.config/nvim`）
- `run_once_` → 首次 `apply` 执行一次（`run_once_install-omz.sh` 安装 Oh My Zsh 及 3 个插件）

## 本机独立配置（按需自建，不入库）

- **Shell (`~/.zshrc.local`)**：本机 PATH、代理、token、私有别名（`.zshrc` 末尾自动加载）。
- **Git (`~/.gitconfig.local`)**：设置身份信息（`.gitconfig` 自动 `[include]`）：
  ```sh
  git config --file ~/.gitconfig.local user.name "Your Name"
  git config --file ~/.gitconfig.local user.email "you@example.com"
  ```

## 常用快捷键速查

### tmux（前缀 `<C-b>`）

- `|` / `-` / `c`：左右分屏 / 上下分屏 / 新窗口（继承当前目录）
- `h/j/k/l` / `H/J/K/L`：切换窗格 / 调整窗格大小
- `z` / `d` / `r`：缩放窗格 / 脱离会话（`tmux attach` 恢复） / 重载配置
- `[`：进入 Vi 复制模式（`v` 选择、`C-v` 块选、`y` 复制到系统剪贴板）

### Neovim（Leader `<Space>`，停顿可看 `which-key`）

- **文件与窗口**：`<leader><space>` 找文件、`<leader>/` 全局搜、`<leader>,` 切 buffer、`<leader>e` 文件树、`<leader>bd` 关 buffer、`<leader>q` 退出、`<C-h/j/k/l>` 切窗口
- **编辑与工具**：`jk` 退出插入、`<C-/>` 开关终端、`<Esc><Esc>` 离开终端、`<leader>gg` Lazygit、`<leader>gd` 行内 diff、`<leader>uu` 撤销树
- **代码与 LSP**：`gd` 定义、`grr` 引用、`gri` 实现、`K` 文档、`<leader>ca` Code Action、`<leader>cr` 重命名、`<leader>cf` 格式化、`<leader>uf` 开关保存自动格式化
- **AI 与补全**：首次运行 `:LspCopilotSignIn` 登录 Copilot；`<leader>ac` Copilot CLI、`<leader>ap` AI 提示；补全 `<CR>` 接受，`<Tab>` 跳 snippet / NES
- **扩展语言**：在 `home/dot_config/nvim/lua/plugins/lsp.lua` 的 `servers` / `formatters` / `tools` 中按需增删即可。


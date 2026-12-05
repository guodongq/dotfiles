# Dotfiles

zsh, Git, tmux, Neovim and desktop-app configuration for macOS (Apple Silicon and
Intel) and WSL (Ubuntu). One set of files, with platform checks only where
needed; machine-specific settings and credentials stay out of Git.

## Install

You need Git, Python 3 and zsh. On macOS, run `xcode-select --install` if Git
or a C compiler is missing. On WSL (Ubuntu/Debian):

```sh
sudo apt update
sudo apt install git python3 zsh build-essential curl unzip
```

Then, on either platform:

```sh
git clone https://github.com/guodongq/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install
```

`./install` runs [Dotbot](https://github.com/anishathalye/dotbot) with
`install.conf.yaml` and is safe to rerun. It:

- links the shell, Git, GitHub CLI, tmux and Neovim configs, plus the iTerm2 profile
  and VS Code Go snippets on macOS, and removes dead links to deleted files;
- clones Oh My Zsh and three zsh plugins when missing (it never updates them);
- creates the local settings files from the examples when missing.

It replaces old symlinks but never overwrites regular files or directories;
move those aside and rerun. `./install --only link` only creates links.

Configs go to `~/.config` and zsh files to `~`, or to `$XDG_CONFIG_HOME` and
`$ZDOTDIR` when set. If you set them, use absolute paths and export them before
zsh starts, in every session.

The installer does not change your login shell: run `chsh -s "$(command -v zsh)"`
and reopen the terminal. On WSL, keep the checkout in the Linux filesystem, such
as `~/.dotfiles`, not under `/mnt/c`.

## Local settings

`${ZDOTDIR:-$HOME}/.zshrc.local` and `~/.gitconfig.local` hold machine-specific
settings. They load last, so they win, and `./install` never changes them once
they exist.

- **Git:** set your name and email here. Use `git config --file ~/.gitconfig.local`;
  `git config --global` would write into this repo through the `~/.gitconfig` link.
- **Shell:** environment variables and aliases. Oh My Zsh has already loaded, so
  this is not the place to choose its plugins or theme.
- **Editor:** Git follows `VISUAL` / `EDITOR`. zsh sets both to Neovim when it is
  installed and otherwise keeps your editor. Override both in `.zshrc.local`, or
  set `core.editor` in `.gitconfig.local` for Git alone.

## macOS and WSL

Both use the same files. The differences:

- **Homebrew and PATH:** `.zprofile` finds Homebrew on Apple Silicon, Intel or
  Linux. `~/.local/bin` and `~/.npm-global/bin` come first; on WSL, Windows PATH
  entries stay at the end for interoperability.
- **Shell:** `.zshenv` stops Ubuntu's `/etc/zsh/zshrc` from running `compinit`
  before Oh My Zsh does. Ubuntu has no `python`, so zsh aliases `python` and
  `pip` to Python 3, but only when those commands are missing; virtual
  environments and version managers still win.
- **Clipboard:** macOS uses Neovim's built-in provider. WSL uses win32yank,
  Wayland (`sudo apt install wl-clipboard` on WSLg) or X11 when available, and
  otherwise `clip.exe` / `powershell.exe` with Unicode and line endings handled;
  this needs WSL interoperability. An explicit `g:clipboard` always wins. tmux
  uses OSC 52 plus the same local clipboard tools in copy mode.
- **Git over HTTPS:** macOS uses the Keychain; on WSL, enable the GitHub CLI
  helper in `~/.gitconfig.local` (see `.gitconfig.local.example`).
- **Desktop apps:** the iTerm2 profile and VS Code snippets are linked on macOS
  only. On WSL, use Windows Terminal and VS Code's WSL extension, install the
  Nerd Font in Windows, where the terminal runs, and keep tools and projects
  inside WSL.

## Layout

```text
.
├── install                 Dotbot bootstrap
├── install.conf.yaml       links and setup steps
├── .zshenv                 every zsh: skip Ubuntu's global compinit
├── .zprofile               login environment: Homebrew, PATH
├── .zshrc                  interactive shell: Oh My Zsh, editor, aliases
├── .gitconfig              Git preferences
├── .gitignore_global       OS and editor noise, private Claude settings
├── *.local.example         templates for the local settings
├── gh/                     GitHub CLI: `gh co` checks out a PR
├── iterm2/                 iTerm2 profile
├── vscode/                 VS Code settings and Go snippets
├── tmux/                   tmux configuration
├── nvim/                   Neovim, see below
├── tests/                  behavior tests
└── dotbot/                 installer submodule
```

## Tools

`./install` sets up configs, not development tools. Install the same toolchain
on macOS and WSL with [Homebrew](https://brew.sh/):

```sh
brew install neovim tmux ripgrep fd tree-sitter-cli buf git-lfs gh node go
```

`ripgrep` and `fd` power search, `tree-sitter-cli` (not `tree-sitter`, the
library) builds parsers, `buf` formats Protobuf and `git-lfs` backs the LFS
filter in `.gitconfig`. Node.js, Go and Python run language tools; Mason
installs language servers, formatters, linters and debug adapters, but not
their runtimes or a C compiler. Install CMake (`brew install cmake`) for CMake
projects and use the package manager and dependencies specified by each
project. npm keeps its defaults, so nvm, fnm and Volta work;
`.zshrc.local.example` shows how to set a mirror or a global prefix.

## Desktop apps

- **iTerm2:** a [dynamic profile](https://iterm2.com/documentation-dynamic-profiles.html)
  named `Dotfiles` with Hack Nerd Font 16 pt (install the font yourself); other
  settings come from your default profile. Select it in the Profiles menu and
  restart iTerm2 after editing `iterm2/profile.json`.
- **VS Code:** merge `vscode/settings.json` into your user settings by hand
  (**Preferences: Open User Settings (JSON)**); it is not linked because local
  settings hold machine paths. Go snippets: `pln` for `fmt.Println`, `plf` for
  `fmt.Printf`; on WSL, import them with **Snippets: Configure Snippets**.

## tmux

Minimal, plugin-free configuration at `~/.config/tmux/tmux.conf` (or
`$XDG_CONFIG_HOME/tmux/tmux.conf`, requires tmux 3.2+), matching Neovim's
Dracula theme and supporting true color, undercurls, focus events (for Neovim
auto-reload), extended keys, mouse scrolling, 1-based indexing and Vi copy mode.

| Key | Action |
| --- | --- |
| `<C-b>` | Prefix (default; avoids shell `<C-a>` and macOS `<C-Space>`) |
| `prefix` + `\|` / `-` | Split pane right / down (inherits current directory) |
| `prefix` + `c` | New window (inherits current directory) |
| `prefix` + `h/j/k/l` | Focus left / lower / upper / right pane |
| `prefix` + `H/J/K/L` | Resize pane (repeatable) |
| `prefix` + `z` | Zoom / unzoom current pane |
| `prefix` + `[` | Enter Vi copy mode (`v` select, `C-v` block, `y` copy) |
| `prefix` + `d` | Detach from session (`tmux attach` to resume) |
| `prefix` + `r` | Reload `tmux.conf` |

## Neovim

Requires Neovim 0.12+ on both systems (Ubuntu's `apt` package is too old) and a
[Nerd Font](https://www.nerdfonts.com). Plugins, language tools and Treesitter
parsers install themselves on first use.

```text
nvim/
├── init.lua                load order and lazy.nvim bootstrap
└── lua/
    ├── options.lua         editor options, diagnostics and WSL clipboard
    ├── keymaps.lua         editor, window, buffer and native tool keymaps
    ├── autocmds.lua        auto-reload, winbar, native Undotree, outline
    ├── languages.lua       single source of truth: LSP, formatters, tools
    └── plugins/
        ├── ui.lua          Dracula, Snacks (explorer/pickers/Git/toggles), sessions, which-key
        ├── editor.lua      Treesitter, mini.nvim, grug-far, blink.cmp
        ├── lsp.lua         LSP navigation (Snacks) and conform.nvim
        └── ai.lua          Copilot suggestions and CLI
```

- **Projects & sessions:** Start Neovim in the project root (`cd project && nvim`),
  like opening a folder in an IDE. Pickers, the explorer, terminal and Lazygit
  all use Neovim's working directory. Sessions save automatically per directory;
  `<leader>fp` switches projects and restores their session, and `<leader>fs`
  restores the current one.
- **Formatting:** Runs on save and via `<leader>cf` (`<leader>uf` toggles
  autoformat on save). Web/JSON use Prettier, or Biome when the project has a
  `biome.json`; Python runs Ruff import sorting and formatting; unlisted
  filetypes fall back to LSP.
- **Diagnostics & hints:** Inline virtual text + underlines; `[d` / `]d` jump
  with float details, `<leader>cd` opens workspace diagnostics, `<leader>ud`
  toggles diagnostics, and `<leader>uh` toggles LSP inlay hints.
- **Outline & built-ins:** `gO` opens the right-hand outline sidebar (`q` closes
  list and helper windows). Neovim 0.12's built-in `:Undotree` (`<leader>uu`),
  `an`/`in` Treesitter selection and `gc` commenting are enabled.
- Buffers automatically reload when external tools (Copilot CLI, Git, terminal)
  modify files on disk. Run builds and tests in the built-in terminal (`<C-/>`).
- Run `:LspCopilotSignIn` once; `:Sidekick cli select` picks another AI CLI.
- Restart Neovim to install newly declared plugins and Mason tools. Check
  `:Mason`, `:checkhealth vim.lsp`, and `:ConformInfo` if tooling is missing.
- **Other languages:** Edit `nvim/lua/languages.lua` (`servers`, `formatters`,
  `tools`). Java is pre-wired as a commented `jdtls` entry (needs a JDK).

### Languages

| Language | LSP | Formatting |
| --- | --- | --- |
| Go | `gopls` (staticcheck, inlay hints) | `goimports` + `gofumpt` |
| C/C++ | `clangd` (`--background-index`, `--clang-tidy`) | `clang-format` |
| Python | `pyright` (`.venv`/`venv` discovery) + `ruff` | Ruff import sort + format |
| JS/TS/JSX/TSX | `vtsls` (workspace TypeScript, inlay hints) + `eslint` | `biome` (with `biome.json`) or `prettier` |
| Markdown / JSON / YAML | `marksman` | `prettier` / `biome` |

- **Python:** An activated environment is the fallback when the project has no
  `.venv`. Use `:LspPyrightSetPythonPath /path/to/bin/python` to override the
  interpreter for the current workspace.
- **JavaScript/TypeScript:** Install project dependencies before using ESLint or
  a project-local formatter.

| Key | Action |
| --- | --- |
| `<Space>` | Leader; pause to see available keys |
| `<leader><space>` / `<leader>/` / `<leader>,` | Find files / search text / switch buffer |
| `<leader>e` / `<leader>bd` / `<leader>q` | File explorer / close buffer / quit Neovim |
| `<leader>fp` / `<leader>fr` / `<leader>fw` | Switch project (with session) / recent files / search word |
| `<leader>f/` / `<leader>fs` / `<leader>fh` | Search current buffer / restore session / search help |
| `<leader>sr` | Multi-file search and replace (`grug-far`) |
| `gsa` / `gsd` / `gsr` | Add / delete / replace surrounding (`mini.surround`) |
| `[b` / `]b` | Previous / next buffer |
| `<C-h/j/k/l>` | Focus windows |
| `jk` (insert mode) | Leave insert mode |
| `<C-/>` | Toggle terminal |
| `<Esc><Esc>` (terminal mode) | Leave terminal mode |
| `<leader>ac` / `<leader>ap` | Copilot CLI / AI prompt with context |
| `gd` / `grr` / `gri` / `grt` / `K` | Definition / references / implementations / type def / hover |
| `<leader>ci` / `<leader>co` | Incoming / outgoing call hierarchy |
| `<leader>ca` / `<leader>cr` / `<leader>cR` / `<leader>cf` | Code action / rename symbol / rename file / format |
| `<leader>cs` / `<leader>cS` / `<leader>cd` | Document symbols / workspace symbols / diagnostics |
| `gO` / `<leader>ch` | Outline sidebar / switch C/C++ header |
| `]]` / `[[` | Next / previous symbol reference |
| `<leader>gg` / `<leader>gS` / `<leader>gd` | Lazygit / Git status picker / toggle inline diff overlay |
| `<leader>gl` / `<leader>gb` | File history / blame line |
| `[h` / `]h` | Previous / next Git hunk |
| `<leader>uf` / `<leader>uh` / `<leader>ud` / `<leader>uw` | Toggle autoformat / inlay hints / diagnostics / wrap |
| `<leader>uu` / `<leader>un` | Built-in undo tree (`:Undotree`) / notification history |
| `q` (lists and helper windows) | Close window |

**Completion** (blink.cmp): `<CR>` accepts the selected item and `<C-n>` /
`<C-p>` move through items; command-line keys stay at Blink's defaults.
`<Tab>` never selects items: it jumps to the next snippet field (insert mode),
else jumps to or applies the next AI edit suggestion, else acts as usual.

**Explorer** (NERDTree-style): `o` / `l` / `<CR>` open, `h` collapses, `u` goes
up, `C` roots the tree at the selection, `R` refreshes and `?` lists all keys.

## Tests

```sh
python3 -m unittest discover -s tests -v
```

Tests use temporary home directories and stub the network and Windows
commands, so they never touch your real clipboard. Neovim tests use the
installed plugins and are skipped when those are missing; the PowerShell check
runs only where `powershell.exe` exists.

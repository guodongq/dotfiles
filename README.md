# Dotfiles

zsh, Git, Neovim and desktop-app configuration for macOS (Apple Silicon and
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

- links the shell, Git, GitHub CLI and Neovim configs, plus the iTerm2 profile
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
  this needs WSL interoperability. An explicit `g:clipboard` always wins.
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
├── nvim/                   Neovim, see below
├── tests/                  behavior tests
└── dotbot/                 installer submodule
```

## Tools

`./install` sets up configs, not development tools. Install the same toolchain
on macOS and WSL with [Homebrew](https://brew.sh/):

```sh
brew install neovim ripgrep fd tree-sitter-cli buf git-lfs gh node go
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

## Neovim

Requires Neovim 0.12+ on both systems (Ubuntu's `apt` package is too old) and a
[Nerd Font](https://www.nerdfonts.com). Plugins, language tools and Treesitter
parsers install themselves on first use.

```text
nvim/
├── init.lua                load order and lazy.nvim bootstrap
└── lua/
    ├── options.lua         editor options and WSL clipboard fallback
    ├── keymaps.lua         editor keymaps
    ├── autocmds.lua        yank highlight, cursor restore, terminals, outline
    ├── workspace.lua       project folders and Python interpreters
    ├── tasks/              project build/test and VS Code task definitions
    └── plugins/
        ├── ui.lua          theme, explorer, pickers, Git and key hints
        ├── editor.lua      Treesitter, pairs, icons, indentation, completion
        ├── lsp.lua         language servers, formatting, linting
        ├── tasks.lua       task runner, output and quickfix
        ├── debug.lua       debug adapters, launch configurations and panel
        └── ai.lua          Copilot suggestions and CLI
```

- **Notebooks:** After Mason installs `jupytext`, open an existing Python
  notebook with `nvim example.ipynb`. Edit `# %%` code cells or
  `# %% [markdown]` cells and save with `:w`. The plugin can overwrite a
  same-named `example.py`; for paired notebooks, edit the `.py` and run
  `:!jupytext --sync example.ipynb` instead. Use JupyterLab to create notebooks,
  run cells and view outputs.
- Formatting runs on save and via `<leader>f`. JS/TS uses the CLI formatter
  only; other filetypes can fall back to LSP.
- Diagnostics show as signs and underlines; `[d` / `]d` jump and show details.
- `gO` shows an outline on the right: LSP symbols, or headings in Markdown and
  help. Other location lists open there too; `q` closes list windows.
- Run `:LspCopilotSignIn` once; `:Sidekick cli select` picks another AI CLI.
- Restart Neovim to install newly declared plugins and Mason tools. Check
  `:Mason`, `:checkhealth vim.lsp`, and `:ConformInfo` if tooling is missing.

### Develop, test and debug

| Language | Editing | Build and test | Debug |
| --- | --- | --- | --- |
| Go | `gopls`, `goimports` then `gofumpt` | `go build ./...` / `go test ./...` in the current module | Delve: package or package tests |
| C/C++ | `clangd`, `clang-format` | CMake/CTest in `build/`, or `make` / `make test` | LLDB: choose the built executable |
| Python | Pyright uses the project's `.venv/bin/python` when present; Ruff formats and lints | Pyright / `uv run --locked pytest` in uv projects, otherwise `python -m pytest` | debugpy: active file and project interpreter |
| JS/TS/JSX/TSX | `vtsls` uses the project's TypeScript; ESLint runs in configured projects | The nearest package's scripts using its npm, pnpm, Yarn or Bun | js-debug: Node launch/attach or project browser launch |

- **CMake:** With a new project, use `<leader>ta` → `CMake: configure Debug`
  once to produce `build/compile_commands.json` (Makefiles or Ninja).
  Then build before debugging. If the project uses presets or a different
  build directory, use its own configure/build tasks; point `.clangd` at
  the compilation database if clangd doesn't find it. Debugging prefers
  `lldb-dap` from `PATH` or `xcrun --find lldb-dap` on macOS, with CodeLLDB
  as the fallback when `lldb-dap` is unavailable.
- **Python:** An activated environment is the fallback when the project has
  no `.venv`. Use `:LspPyrightSetPythonPath /path/to/bin/python` to override
  the interpreter for the current Pyright workspace. `pytest` must be a
  project dependency.
- **JavaScript/TypeScript:** Install the project dependencies before using
  ESLint or a project-local formatter. Prettier is the default; a Biome
  config selects Biome unless a closer Prettier config exists. The Node
  debug configuration uses a locally installed `tsx` loader when available.
  Otherwise it requires a Node version that can run the file directly;
  for transpiled or browser apps use the project's source maps and launch
  configuration. To attach, start Node with `--inspect=127.0.0.1:9229` and
  choose `Node: attach (localhost:9229)`.
- **Project tasks:** `<leader>ta` lists language defaults and project
  `.vscode/tasks.json` entries. `<leader>tt` selects tests, and `<leader>tb`
  selects build/type-check tasks. Use `<leader>tl` to see output (`o` on a
  task) or stop a running task (`Enter` for actions). Failed default tasks
  open quickfix for recognized file/line errors; use `:cnext` / `:cprev`.
  `<leader>tr` reruns the most recent task in its original directory.
- **Debug:** `F9` sets a breakpoint and `F5` starts or continues. The debug
  panel shows scopes, watches, call stacks, breakpoints and a REPL. To
  supply arguments, attach to another process, launch a browser, or build
  before launch, use the project's `.vscode/launch.json` with a supported
  adapter and optionally `preLaunchTask` from `.vscode/tasks.json`. Run
  project tasks and tools only in workspaces you trust. On macOS, run
  native debugging from an interactive terminal so macOS can request
  Developer Tools access if needed. Use `:DapShowLog` to inspect failures.

| Key | Action |
| --- | --- |
| `<Space>` | Leader; pause to see available keys |
| `<leader>sf` / `<leader>sg` | Find files / search text in the project |
| `<leader>sw` | Search selection or current word |
| `<leader>sb` / `<leader>bd` | Find / close a buffer |
| `<leader>sd` / `<leader>ss` | Diagnostics / workspace symbols |
| `<leader>sh` / `<leader>sk` | Search help / keymaps |
| `<leader>e` | File explorer |
| `<leader>f` | Format |
| `H` / `L` | Previous / next buffer |
| `<C-h/j/k/l>` | Focus left / lower / upper / right window |
| `jk` (insert mode) | Leave insert mode |
| `<C-/>` | Toggle project terminal |
| `<Esc><Esc>` (terminal mode) | Leave terminal mode |
| `<leader>ac` / `<leader>ap` | Copilot CLI / AI prompt with context |
| `gd` / `K` | Go to definition / hover |
| `grn` / `gra` / `grr` / `gO` | Rename / code action / references / outline |
| `<leader>li` / `<leader>lh` | Inlay hints / switch C/C++ header/source |
| `<leader>gs` / `<leader>gd` / `<leader>gl` | Git status and staging / diff / file history |
| `<leader>tb` / `<leader>tt` / `<leader>tr` | Build or type-check / test / rerun task |
| `<leader>ta` / `<leader>tl` | Task picker / task list and output |
| `F5` or `<leader>dc` / `F9` or `<leader>db` | Continue or launch / toggle breakpoint |
| `F10` or `<leader>dn` / `F11` or `<leader>di` / `<leader>do` | Step over / into / out |
| `<leader>du` / `<leader>dx` | Toggle debug panel / stop debugging |
| `q` (quickfix or location list) | Close the list |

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

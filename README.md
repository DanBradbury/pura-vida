# Pura Vida
Just the good life. Turn your new Mac, Ubuntu LTS or Windows machine into a fully-configured modern development machine by running a single command.

## Install

### macOS and Ubuntu
On a fresh macOS or Ubuntu LTS (22.04 / 24.04+) machine, paste this into a terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/DanBradbury/pura-vida/main/install.sh | bash
```

Want to see what it would do first? Do a dry run (nothing is installed or changed):

```sh
curl -fsSL https://raw.githubusercontent.com/DanBradbury/pura-vida/main/install.sh | bash -s -- --dry-run
```

Options (pass after `bash -s --`):
- `-n`, `--dry-run`: print every command instead of running it
- `--skip-gh-auth`: skip the `gh auth login` step at the end
- `-h`, `--help`: show help

The installer detects your OS, then runs `mac-setup.sh` or `ubuntu-setup.sh`. Set `PURA_VIDA_REF=<branch>` to install from a different branch. From a clone you can also run `./install.sh --dry-run` directly.

### Windows

Open Windows PowerShell 5.1 or PowerShell 7 on Windows 10 or 11 with [WinGet](https://learn.microsoft.com/windows/package-manager/winget/) installed. Run as your usual user and approve individual installer prompts as needed.

```powershell
& ([scriptblock]::Create((Invoke-RestMethod https://raw.githubusercontent.com/DanBradbury/pura-vida/main/install.ps1)))
```

Append `-DryRun` to preview, `-SkipGhAuth` to skip GitHub login or `-Help` for options. From a clone, run `.\install.ps1 -DryRun`. To try a branch, replace `main` in the URL. The PowerShell script is self-contained.

Setup uses native Windows tools and leaves your shell profiles alone. It accepts WinGet package and source agreements, skips installed packages and reports failed steps together at the end. You can rerun it to retry. It adds [mise shims](https://mise.jdx.dev/shell-setup.html) to your user PATH. Reopen Windows Terminal after setup. WSL and Docker Desktop are left for you to configure separately.

Setup also installs the Vim config and plugins from [DanBradbury/dotfiles](https://github.com/DanBradbury/dotfiles). An existing `_vimrc` that differs is kept next to the new one as `_vimrc.backup-<date>`. The first Vim start asks you to sign in to GitHub Copilot.

Windows Terminal opens in [Nushell](https://www.nushell.sh/) by default. PowerShell stays in the new tab menu, your other Terminal settings are kept, and the previous settings file is saved next to it as `settings.json.backup-<date>`. Rerunning setup makes Nushell and the installed font the defaults again if you changed them.

## Inspiration
Things like [omakub.org](https://omakub.org/) and other 1-line installers ([install.sh](https://github.com/donnybrilliant/install.sh), etc) are pretty attractive in their own regards and I would recommend either if the description fits your bill.

The aim of the `pura-vida` setup is to remove the headache and initial tool indecision out of the mix and provide a set of tools to get you working effectively as soon as possible. This project is not for folks who already have their dotfiles fully-baked + copy-pasta already established for new machine setup.

## What's in the setup
| | macOS | Ubuntu LTS | Windows |
|---|---|---|---|
| Shell | zsh + Oh My Zsh | zsh + Oh My Zsh | Nushell, PowerShell 7 |
| Terminal | iTerm2 | (default GNOME Terminal) | Windows Terminal |
| Editor | vim + MacVim | vim + gVim (desktop only) | Vim / gVim |
| Vim config | [dotfiles](https://github.com/DanBradbury/dotfiles) + plugins | [dotfiles](https://github.com/DanBradbury/dotfiles) + plugins (24.04+) | [dotfiles](https://github.com/DanBradbury/dotfiles) + plugins |
| Git | GitHub CLI (`gh`) | GitHub CLI (`gh`), lazygit | Git for Windows, GitHub CLI (`gh`), lazygit |
| AI coding | GitHub Copilot CLI, OpenAI Codex CLI, Claude Code CLI | GitHub Copilot CLI, OpenAI Codex CLI, Claude Code CLI | GitHub Copilot CLI, OpenAI Codex CLI, Claude Code CLI |
| Herdr | Terminal + app (Apple Silicon only for app) | Terminal + app on desktops | Terminal + app (x64 only for app) |
| Desktop apps | ChatGPT, Claude Desktop, Grok Bot, Obsidian | ChatGPT web launcher, Claude Desktop, Grok Bot (amd64/arm64), Obsidian (desktop only) | ChatGPT, Claude Desktop, Grok Bot, Obsidian |
| Clipboard | | Copyous (GNOME 48–51) | Win+V (built in) |
| Containers | | Docker Engine + Compose |  |
| System monitor | | btop++ (`btop`) |  |
| Fonts | Nerd Font (Cascadia Mono) | Nerd Font (Cascadia Mono) | Nerd Font (Cascadia Mono) |
| Languages | mise: Python/Ruby/Go/Java/Node.js/Rust | mise: Python/Ruby/Go/Java/Node.js/Rust | mise: Python/Ruby/Go/Java/Node.js/Rust |
| Window mgmt | Divvy (App Store) | |  |

Run `herdr` for the [terminal interface](https://herdr.dev/tui/docs/install/). The separate [Herdr desktop app](https://github.com/herdrdev/herdr-app) is installed on Apple Silicon Macs, Ubuntu desktops (x86-64 or ARM64 with Vulkan required to run) and x64 Windows. Headless Ubuntu gets the terminal interface only. Setup skips existing Herdr commands.

On macOS and Ubuntu, setup installs the Vim config from [DanBradbury/dotfiles](https://github.com/DanBradbury/dotfiles) and its plugins. If you already have a different `~/.vimrc`, it is moved to `~/.vimrc.backup-<date>` first. Ubuntu 22.04 ships Vim 8.2, which is too old for these plugins, so setup leaves Vim unconfigured there. The first time you open Vim, `copilot-chat.vim` asks you to sign in to GitHub.

macOS installs ChatGPT, Grok Bot, and the other desktop apps through Homebrew casks. Windows installs Codex CLI with [OpenAI's installer](https://github.com/openai/codex#installing-and-running-codex-cli), and ChatGPT and Grok Bot through WinGet alongside the other desktop apps, then pins available Start-menu apps to the taskbar; Windows may restrict programmatic pinning, in which case pin the app manually. Ubuntu installs ChatGPT as a launcher that opens the official web app, Grok Bot through the official release feed's `.deb` package, Claude Desktop through Anthropic's apt repository, and Obsidian through Snap. Desktop apps are skipped on Ubuntu machines without a desktop environment. See [Grok Bot's installation guide](https://docs.x.ai/grok-bot/get-started#linux) and [release feed documentation](https://prod.cursor.com/docs/grok-bot/deployment).

mise languages are pinned globally to an exact version on first install. Re-running the installer keeps the existing global versions (an older floating `latest` entry is pinned to the newest installed version), so tools installed into them, such as npm globals or `go install` binaries, keep working. Run `mise use -g --pin <lang>@latest` to upgrade a language deliberately.

Ubuntu GNOME desktops also install Copyous's dependencies and the [upstream release](https://github.com/boerdereinar/copyous/releases) for GNOME 48–51. Other GNOME versions are skipped. If Copyous cannot be enabled immediately, log out and back in, then run `gnome-extensions enable copyous@boerdereinar.dev`. Toggle the clipboard with Super+Shift+V.

All platforms install CaskaydiaMono Nerd Font (the patched Cascadia Mono font). On Windows, setup makes `CaskaydiaMono Nerd Font Mono` the default font in Windows Terminal. Profiles that set their own font keep it. Sign out and back in if Terminal can’t find the font. On macOS and Ubuntu desktops, the installer prompts you to select `CaskaydiaMono Nerd Font Mono` in iTerm2 on macOS or GNOME Terminal on Ubuntu desktops. Press Enter when done or to skip the step. For SSH sessions, install and select the font on the machine running your terminal.

After setup, run `copilot` and use `/login`, run `codex` and `claude` to sign in, and open ChatGPT, Claude Desktop, and Grok Bot to sign in. Grok Bot uses your Cursor account and requires an eligible plan. GitHub CLI authentication does not sign you into these tools.

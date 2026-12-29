#!/usr/bin/env bash
# Shared helpers for pura-vida setup scripts. Source, don't execute.

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
NC='\033[0m'

DRY_RUN="${DRY_RUN:-0}"
SKIP_GH_AUTH="${SKIP_GH_AUTH:-0}"

print_status()  { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error()   { echo -e "${RED}[ERROR]${NC} $1"; }
print_dry()     { echo -e "${MAGENTA}[DRY-RUN]${NC} $1"; }

usage() {
    cat <<EOF
Usage: $(basename "$0") [options]

Options:
  -n, --dry-run        Print what would be done without changing anything
      --skip-gh-auth   Don't run 'gh auth login' at the end
  -h, --help           Show this help
EOF
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -n|--dry-run) DRY_RUN=1 ;;
            --skip-gh-auth) SKIP_GH_AUTH=1 ;;
            -h|--help) usage; exit 0 ;;
            *) print_error "Unknown option: $1"; usage; exit 1 ;;
        esac
        shift
    done
    export DRY_RUN SKIP_GH_AUTH
}

is_dry_run() { [[ "$DRY_RUN" == "1" ]]; }

# Running as root without sudo installed (e.g. minimal containers): make `sudo` a passthrough.
if [[ "$EUID" -eq 0 ]] && ! command -v sudo &> /dev/null; then
    sudo() {
        while [[ "${1:-}" == -* ]]; do shift; done
        "$@"
    }
    export -f sudo
fi

# Run a command (argv form), or just print it in dry-run mode.
run() {
    if is_dry_run; then
        print_dry "$*"
    else
        "$@"
    fi
}

# Run a shell snippet (for pipes/redirects), or just print it in dry-run mode.
run_shell() {
    if is_dry_run; then
        print_dry "$1"
    else
        bash -c "$1"
    fi
}

# Append a line to a file unless it is already present.
append_line_once() {
    local line="$1" file="$2"
    if grep -qxF "$line" "$file" 2>/dev/null; then
        return 0
    fi
    if is_dry_run; then
        print_dry "append '$line' to $file"
    else
        echo "$line" >> "$file"
    fi
}

has_tty() { { : < /dev/tty; } 2>/dev/null; }

# Prompt the user, reading from the terminal even when the script is piped into bash.
pause_for_user() {
    if is_dry_run; then
        print_dry "would prompt: $1"
        return 0
    fi
    if has_tty; then
        read -r -p "$1" < /dev/tty || true
    fi
}

# Ask for sudo up front and keep the credential alive for the run.
keep_sudo_alive() {
    if is_dry_run; then
        print_dry "sudo -v (request administrator privileges)"
        return 0
    fi
    print_status "Requesting administrator privileges..."
    if has_tty; then
        sudo -v < /dev/tty
    else
        sudo -v
    fi
    while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
}

MISE_LANGUAGES=("python" "ruby" "go" "java" "node" "rust")

# Idempotent: keep any globally configured version so binaries installed into it
# (npm -g, go install, cargo install, ...) stay reachable through the mise shims.
# New installs are pinned to an exact version; a floating "latest" is pinned to
# the newest version already installed instead of jumping to a new release.
install_mise_languages() {
    local lang requested installed
    for lang in "${MISE_LANGUAGES[@]}"; do
        requested="$(mise config get --global "tools.${lang}" 2>/dev/null || true)"
        if [[ -z "$requested" ]]; then
            print_status "Installing ${lang} with mise..."
            run mise use --global --yes --pin "${lang}@latest"
        elif [[ "$requested" == "latest" ]]; then
            installed="$(mise latest --installed "$lang" 2>/dev/null || true)"
            if [[ -n "$installed" ]]; then
                print_status "Pinning ${lang} to installed version ${installed}..."
                run mise use --global --yes --pin "${lang}@${installed}"
            else
                print_status "Installing ${lang} with mise..."
                run mise use --global --yes --pin "${lang}@latest"
            fi
        else
            print_success "${lang} already configured globally (${requested})"
            (cd "$HOME" && run mise install --yes "$lang")
        fi
    done
}

verify_mise_languages() {
    for lang in "${MISE_LANGUAGES[@]}"; do
        if mise which "$lang" &> /dev/null; then
            print_success "$lang installed: $(mise current "$lang" 2>/dev/null || echo unknown)"
        else
            print_error "$lang installation failed"
        fi
    done
}

# Must run before anything else writes to ~/.zshrc: the installer replaces it with its template.
install_oh_my_zsh() {
    if [[ -d "$HOME/.oh-my-zsh" ]]; then
        print_success "Oh My Zsh already installed"
        return 0
    fi
    print_status "Installing Oh My Zsh..."
    # --unattended: don't drop into a new zsh mid-script or change the login shell (handled separately)
    run_shell 'RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended'
}

set_default_shell_zsh() {
    local zsh_path
    zsh_path="$(command -v zsh || echo /bin/zsh)"
    if [[ "$(basename "${SHELL:-}")" == "zsh" ]]; then
        print_success "zsh is already the default shell"
        return 0
    fi
    print_status "Setting zsh as default shell..."
    if ! grep -qx "$zsh_path" /etc/shells 2>/dev/null; then
        run_shell "echo '$zsh_path' | sudo tee -a /etc/shells > /dev/null"
    fi
    run sudo chsh -s "$zsh_path" "${USER:-$(id -un)}"
    print_success "Default shell set to zsh. Log out and back in for it to take effect."
}

github_auth() {
    if [[ "$SKIP_GH_AUTH" == "1" ]]; then
        print_status "Skipping GitHub CLI authentication (--skip-gh-auth)."
        return 0
    fi
    if is_dry_run; then
        print_dry "gh auth login"
        return 0
    fi
    command -v gh &> /dev/null || return 0
    if gh auth status &> /dev/null; then
        print_success "GitHub CLI already authenticated"
        return 0
    fi
    if ! has_tty; then
        print_warning "No terminal available; run 'gh auth login' later."
        return 0
    fi
    print_status "Setting up GitHub CLI authentication..."
    pause_for_user "Press Enter to continue with GitHub authentication..."
    if gh auth login < /dev/tty; then
        print_success "GitHub CLI authentication completed!"
    else
        print_warning "GitHub CLI authentication failed or was skipped."
        print_status "You can run 'gh auth login' later to authenticate."
    fi
}

# The terminal client and the graphical app are separate upstream releases.
install_herdr() {
    local desktop="$1" arch
    arch="$(uname -m)"
    case "$arch" in
        x86_64|amd64|arm64|aarch64) ;;
        *) print_warning "No Herdr build for $arch; skipping."; return 0 ;;
    esac

    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) export PATH="$HOME/.local/bin:$PATH" ;;
    esac
    # Ubuntu's setup PATH need not match the next interactive zsh session.
    # shellcheck disable=SC2016
    append_line_once '(( ${path[(Ie)$HOME/.local/bin]} )) || path+=("$HOME/.local/bin")' "$HOME/.zshrc"

    if command -v herdr &>/dev/null; then
        print_success "Herdr already installed"
    else
        print_status "Installing Herdr..."
        run bash -o pipefail -c 'curl -fsSL https://herdr.dev/install.sh | HERDR_INSTALL_DIR="$HOME/.local/bin" sh'
        if ! is_dry_run; then
            herdr --version
        fi
    fi

    if [[ "$desktop" != yes ]]; then
        print_status "No desktop detected: skipping the Herdr app."
    elif command -v herdr-app &>/dev/null ||
         [[ "$(uname -s)" == Darwin && ( -d "$HOME/Applications/Herdr.app" || -d /Applications/Herdr.app ) ]]; then
        print_success "Herdr app already installed"
    elif [[ "$(uname -s)" == Darwin && "$arch" != arm64 ]] && [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" != 1 ]]; then
        print_warning "The Herdr app requires Apple Silicon; skipping."
    else
        print_status "Installing the Herdr app..."
        run bash -o pipefail -c 'curl -fsSL https://releases.herdr.dev/app/install.sh | sh'
        if ! is_dry_run && ! command -v herdr-app &>/dev/null; then
            print_warning "Herdr app launcher not found on PATH."
        fi
    fi
}

# Copy a dotfile into place. An existing file that differs is kept as a dated backup.
install_dotfile() {
    local source="$1" dest="$2" backup
    if [[ -f "$dest" ]] && cmp -s "$source" "$dest"; then
        print_success "$dest is up to date"
        return 0
    fi
    mkdir -p "$(dirname "$dest")" || return 1
    if [[ -e "$dest" || -L "$dest" ]]; then
        backup="$dest.backup-$(date +%Y%m%d-%H%M%S)"
        mv "$dest" "$backup" || return 1
        print_warning "Moved your existing $dest to $backup"
    fi
    cp "$source" "$dest" || return 1
    print_success "Installed $dest"
}

# Result for report_vim_dotfiles: ok, skipped or failed.
VIM_DOTFILES=failed

# Set up https://github.com/DanBradbury/dotfiles for Vim, with its plugins.
# A failure is reported at the end of setup rather than stopping it.
install_vim_dotfiles() {
    local tmp
    if is_dry_run; then
        print_dry "install vimrc and goducks.vim from https://github.com/DanBradbury/dotfiles (backing up files that differ)"
        print_dry "install packview.vim and the Vim plugins listed in the vimrc"
        return 0
    fi
    print_status "Installing Vim dotfiles..."
    # Vim 8.2 (Ubuntu 22.04) can't run packview.vim and would show errors at every start.
    if ! vim -Nu NONE -es -c 'if !has("patch-9.1.0") | cquit | endif' -c 'qa!' < /dev/null &> /dev/null; then
        print_warning "The Vim dotfiles need Vim 9.1 or later; leaving your Vim setup unchanged."
        VIM_DOTFILES=skipped
        return 0
    fi
    tmp="$(mktemp -d)" || return 0
    if setup_vim_dotfiles "$tmp"; then
        VIM_DOTFILES=ok
    else
        print_warning "Vim dotfiles setup did not finish; continuing with the rest of the setup."
    fi
    rm -rf "$tmp"
}

# Called in a condition, where `set -e` is off, so each step checks its own result.
setup_vim_dotfiles() {
    local tmp="$1" packview="$HOME/.vim/pack/local/start/packview.vim"
    local -x GIT_TERMINAL_PROMPT=0
    git clone --quiet --depth 1 https://github.com/DanBradbury/dotfiles.git "$tmp/dotfiles" || return 1
    if [[ -d "$packview/.git" ]]; then
        git -C "$packview" pull --quiet --ff-only || print_warning "Could not update packview.vim; using the installed version."
    else
        git clone --quiet https://github.com/DanBradbury/packview.vim.git "$packview" || return 1
    fi
    install_dotfile "$tmp/dotfiles/goducks.vim" "$HOME/.vim/autoload/airline/themes/goducks.vim" || return 1
    install_dotfile "$tmp/dotfiles/vimrc" "$HOME/.vimrc" || return 1

    print_status "Installing Vim plugins (this can take a minute)..."
    # The ! makes packview wait for the install, and -es exits non-zero if it fails.
    # -es ignores ~/.vimrc without -u. stdin may be the curl pipe, so keep Vim off it.
    if ! vim -es -V1 -u "$HOME/.vimrc" -c 'PackviewInstall!' -c 'qa!' < /dev/null &> "$tmp/vim.log"; then
        print_error "Vim plugin installation failed:"
        grep -aE '^E[0-9]+:' "$tmp/vim.log" >&2 || tail -n 20 "$tmp/vim.log" >&2
        return 1
    fi
    print_success "Vim plugins installed"
}

report_vim_dotfiles() {
    case "$VIM_DOTFILES" in
        ok)
            print_success "Vim dotfiles installed"
            print_status "The first time you open Vim, copilot-chat.vim asks you to sign in to GitHub." ;;
        skipped) print_warning "Vim dotfiles skipped: they need Vim 9.1 or later" ;;
        *) print_error "Vim dotfiles installation failed. Re-run this script to retry." ;;
    esac
}

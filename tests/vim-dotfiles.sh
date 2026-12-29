#!/usr/bin/env bash
# Install the Vim dotfiles for real in a throwaway home, then rerun and break them.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
fail() { echo "FAIL: $1" >&2; exit 1; }

if [[ "$OSTYPE" == darwin* ]]; then
    # Same steps as mac-setup.sh, including a Mac that already has the vim formula.
    brew list macvim &> /dev/null || ! brew list vim &> /dev/null || brew unlink vim
    brew list macvim &> /dev/null || brew install macvim
    [[ "$(command -v vim)" == "$(brew --prefix)/bin/vim" ]] || fail "vim is not MacVim's"
elif ! command -v vim &> /dev/null || ! dpkg -s vim &> /dev/null; then
    sudo apt-get update && sudo apt-get install -y vim
fi
vim --version | sed -n 1,2p

HOME="$(mktemp -d)"
export HOME
trap 'rm -rf "$HOME"' EXIT
# shellcheck source=lib/common.sh
source lib/common.sh

echo 'set number " mine' > "$HOME/.vimrc"
install_vim_dotfiles
report_vim_dotfiles

if [[ "$VIM_DOTFILES" == skipped ]]; then
    [[ "$(vim --version | head -1)" == *" 8."* ]] || fail "skipped on a supported Vim"
    [[ "$(cat "$HOME/.vimrc")" == 'set number " mine' && ! -e "$HOME/.vim" ]] || fail "skip changed files"
    exit 0
fi

[[ "$VIM_DOTFILES" == ok ]] || fail "install failed"
grep -q mine "$HOME"/.vimrc.backup-* || fail "existing vimrc was not backed up"
grep -q packview_plugins "$HOME/.vimrc" || fail "vimrc not installed"
[[ -f "$HOME/.vim/autoload/airline/themes/goducks.vim" ]] || fail "airline theme not installed"
plugins="$(grep -c '"commit"' "$HOME/.vim/packview.json.lock")"
echo "$plugins plugins installed"
[[ "$plugins" -ge 30 ]] || fail "expected at least 30 plugins"

# A rerun changes nothing and makes no second backup.
install_vim_dotfiles
[[ "$VIM_DOTFILES" == ok ]] || fail "rerun failed"
backups=("$HOME"/.vimrc.backup-*)
[[ "${#backups[@]}" -eq 1 ]] || fail "rerun made another backup"

# A plugin that can't be installed is reported and doesn't stop setup.
VIM_DOTFILES=failed
mkdir "$HOME/.vim/packview.json.lock.busy"
install_vim_dotfiles 2>&1 | tee "$HOME/out"
grep -q 'Another sync owns' "$HOME/out" || fail "plugin error was not reported"
grep -q 'did not finish' "$HOME/out" || fail "failure was not reported"
echo "PASS"

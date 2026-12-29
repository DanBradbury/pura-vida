#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/archive/dotfiles-master/nvim" "$tmp/bin" "$tmp/home"
printf 'vim configuration\n' > "$tmp/archive/dotfiles-master/vimrc"
printf 'airline theme\n' > "$tmp/archive/dotfiles-master/goducks.vim"
printf 'keymaps\n' > "$tmp/archive/dotfiles-master/nvim/keymaps.lua"
printf 'plugins\n' > "$tmp/archive/dotfiles-master/nvim/extra_plugins.lua"
tar -czf "$tmp/dotfiles.tar.gz" -C "$tmp/archive" dotfiles-master
cat > "$tmp/bin/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ "${FAIL_DOWNLOAD:-0}" == 0 ]] || exit 22
[[ "$1" == -fsSL && "$2" == https://github.com/DanBradbury/dotfiles/archive/refs/heads/master.tar.gz && "$3" == -o ]]
cp "$TEST_ARCHIVE" "$4"
EOF
chmod +x "$tmp/bin/curl"
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/config" TEST_ARCHIVE="$tmp/dotfiles.tar.gz"
export PATH="$tmp/bin:$PATH"
source "$root/lib/common.sh"

DRY_RUN=1 FAIL_DOWNLOAD=1 install_dotfiles
[[ ! -e "$HOME/.vimrc" && ! -e "$XDG_CONFIG_HOME" ]]

DRY_RUN=0 install_dotfiles
cmp "$tmp/archive/dotfiles-master/vimrc" "$HOME/.vimrc"
cmp "$tmp/archive/dotfiles-master/goducks.vim" "$HOME/.vim/autoload/airline/themes/goducks.vim"
cmp "$tmp/archive/dotfiles-master/nvim/keymaps.lua" "$XDG_CONFIG_HOME/nvim/lua/config/keymaps.lua"
cmp "$tmp/archive/dotfiles-master/nvim/extra_plugins.lua" "$XDG_CONFIG_HOME/nvim/lua/plugins/extra_plugins.lua"

printf 'existing configuration\n' > "$HOME/.vimrc"
install_dotfiles
[[ "$(cat "$HOME/.vimrc")" == 'existing configuration' ]]
if (export FAIL_DOWNLOAD=1; install_dotfiles) >/dev/null 2>&1; then
    echo 'Failed download unexpectedly succeeded' >&2
    exit 1
fi

rm "$tmp/archive/dotfiles-master/nvim/keymaps.lua"
tar -czf "$tmp/incomplete.tar.gz" -C "$tmp/archive" dotfiles-master
export HOME="$tmp/empty-home" XDG_CONFIG_HOME="$tmp/empty-config" TEST_ARCHIVE="$tmp/incomplete.tar.gz"
mkdir "$HOME"
if install_dotfiles >/dev/null 2>&1; then
    echo 'Incomplete archive unexpectedly succeeded' >&2
    exit 1
fi
[[ ! -e "$HOME/.vimrc" && ! -e "$XDG_CONFIG_HOME" ]]

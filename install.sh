#!/usr/bin/env bash
# Pura Vida bootstrapper.
#
#   curl -fsSL https://raw.githubusercontent.com/DanBradbury/pura-vida/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/DanBradbury/pura-vida/main/install.sh | bash -s -- --dry-run
#
# Shows the banner, detects the OS, fetches the repo (if not run from a checkout)
# and hands off to mac-setup.sh or ubuntu-setup.sh with the same arguments.

# Everything lives in main() so bash reads the whole file before running anything when piped.
main() {
    set -euo pipefail

    local repo="${PURA_VIDA_REPO:-DanBradbury/pura-vida}"
    local ref="${PURA_VIDA_REF:-main}"

    local arg
    for arg in "$@"; do
        case "$arg" in
            -h|--help)
                cat <<EOF
Pura Vida - one-line dev machine setup for macOS and Ubuntu LTS.

Usage:
  curl -fsSL https://raw.githubusercontent.com/$repo/$ref/install.sh | bash [-s -- options]

Options:
  -n, --dry-run        Print what would be done without changing anything
      --skip-gh-auth   Don't run 'gh auth login' at the end
  -h, --help           Show this help

Environment:
  PURA_VIDA_REF        Git branch/tag to install from (default: main)
EOF
                return 0 ;;
        esac
    done

    print_banner

    local platform_script
    case "$(uname -s)" in
        Darwin) platform_script="mac-setup.sh" ;;
        Linux)
            if [[ -f /etc/os-release ]] && grep -qiE '^(ID|ID_LIKE)=.*ubuntu' /etc/os-release; then
                platform_script="ubuntu-setup.sh"
            else
                echo "This script supports macOS and Ubuntu. On Windows, run install.ps1 in PowerShell." >&2
                return 1
            fi ;;
        *)
            echo "This script supports macOS and Ubuntu. On Windows, run install.ps1 in PowerShell." >&2
            return 1 ;;
    esac

    # Use the local checkout when run as ./install.sh, otherwise download the repo.
    local src_dir=""
    if [[ -n "${BASH_SOURCE[0]:-}" ]] && [[ -f "${BASH_SOURCE[0]}" ]]; then
        src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    fi
    if [[ -z "$src_dir" ]] || [[ ! -f "$src_dir/$platform_script" ]] || [[ ! -f "$src_dir/lib/common.sh" ]]; then
        src_dir="$(mktemp -d "${TMPDIR:-/tmp}/pura-vida.XXXXXX")"
        trap 'rm -rf "'"$src_dir"'"' EXIT
        echo "Downloading $repo@$ref..."
        curl -fsSL "https://github.com/$repo/archive/$ref.tar.gz" | tar -xz -C "$src_dir" --strip-components=1
    fi

    # stdin may be the curl pipe; give the setup script the real terminal when there is one.
    if { : < /dev/tty; } 2>/dev/null; then
        bash "$src_dir/$platform_script" "$@" < /dev/tty
    else
        bash "$src_dir/$platform_script" "$@"
    fi
}

# The beach scene, one letter per pixel ('.' is transparent). Two rows share a line of
# text through half blocks. Keep the art and palette in sync with install.ps1.
BANNER_PALETTE="a=2b1055 b=45146b c=6b1d7a d=96277f e=c2367a f=e34d6b g=f56b57 h=fd8d4a i=ffb04a j=fff3b0 k=ffe066 l=ffc93c \
m=ff9f1c n=0b7a8f o=0a5f7d p=0a4668 q=3fc1c9 r=f4d58d s=e0b566 t=3b1f2b u=0f5132 v=2f9e44 w=ffffff"
BANNER_ART=(
    aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
    aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
    bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbwbwbwbbbbbbbbbbb
    bbbbbbbbbbvvvbbbbbbbbbbvvvbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbwbwbbbbbbbbbbbb
    ccccccccvvvuuvvccccccvvuuvvvcccccccccccccccccccccccccccccccccccccccccccc
    ccccccccvcvvuuuvvccvvuuuvvcvvcccccccccccccccccccccccccccccccccwcwcwccccc
    ddddddddvvvuuuuuuvvuuuuuuvvvdddddddddddddddddddddddddddddddddddwdwdddddd
    dddddddvvuudddvvvvvvvvddduuvvdddddddddddjjjjjjjjjjdddddddddddddddddddddd
    eeeeeeeveeeeevvumumuuvveeeeeveeeeeeeeeejjjjjjjjjjjjeeeeeeeeeeeeeeeeeeeee
    eeeeeeveeeeevvueettteuvveeeeeveeeeeeejjjjjjjjjjjjjjjjeeeeeeeeeeeeeeeeeee
    fffffvvfffffvufffttfffuvfffffvvffffffkkkkkkkkkkkkkkkkfffffffffffffffffff
    fffffvfffffvvffffttffffvvfffffvfffffkkkkkkkkkkkkkkkkkkffffffffffffffffff
    ggggvvgggggvggggttggggggvgggggvggggggggggggggggggggggggggggggggggggggggg
    ggggggggggvvggggttggggggvvgggggggggllllllllllllllllllllggggggggggggggggg
    hhhhhhhhhhvhhhhhtthhhhhhhvhhhhhhhhllllllllllllllllllllllhhhhhhhhhhhhhhhh
    hhhhhhhhhhvhhhhtthhhhhhhhvhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh
    iiiiiiiiiiviiiittiiiiiiiivviiiiiiimmmmmmmmmmmmmmmmmmmmmmiiiiiiiiiiiiiiii
    iiiiiiiiiiiiiiittiiiiiiiiiiiiiiiiimmmmmmmmmmmmmmmmmmmmmmiiiiiiiiiiiiiiii
    nnnnnnnnnnnnnnttnnnnnnnnnnnnnnnnnnnllnllllllnllllllnlllnnnnnnnnnnnnnnnnn
    nnnnnnnnnnnnnnttnnnnnnnnqqqqqnnnnnnnnnmmmnmmmmmmnmmmnnnnnnnnnnqqqqqqnnnn
    ooooooooooooottoooooooooooooooooooqqqlollllllollllllolooooooooooooooqqqq
    ooooooooooooottooooooooooooooqqqqooooooommommmmmmoooooooooqqqqqooooooooo
    ppppppppppptttppppqqqqppppppppppppppppppmmmmmmpmmmmppqqqpppppppppppppppp
    ppppppppppptttpppppppppppppppppqqqqqppppppkpkkkkppppppppppppppppqqqqqppp
    wppppppppptttpppwwwwwwwwwwwwwwwwpppppppppmmmmmmpwwwwwwwwwwwwwwwppppppppp
    rwwwwwwwwwtttwwwrrrrrrrrrrrrrrrrwwwwwwwwwwwwwwwwrrrrrrrrrrrrrrrwwwwwwwww
    ssssssssstttssssssssssssssssssssssssssssssssssssssssssssssssssssssssssss
    ssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssss
    ........................................................................
    ........................................................................
    .....kkkkk...kk..kk..kkkkk....kkkk.......kk..kk..kk..kkkkk....kkkk......
    .....ll..ll..ll..ll..ll..ll..ll..ll......ll..ll..ll..ll..ll..ll..ll.....
    .....ll..ll..ll..ll..ll..ll..ll..ll......ll..ll..ll..ll..ll..ll..ll.....
    .....mmmmm...mm..mm..mmmmm...mmmmmm......mm..mm..mm..mm..mm..mmmmmm.....
    .....gg......gg..gg..gg.gg...gg..gg.......gggg...gg..gg..gg..gg..gg.....
    .....gg.......gggg...gg..gg..gg..gg........gg....gg..ggggg...gg..gg.....
)

print_banner() {
    local tagline="just the good life" platforms="macOS · Ubuntu LTS"
    local width=${#BANNER_ART[0]} cols
    # tput asks the terminal on stderr, since stdout is captured and stdin may be the curl pipe.
    cols="$({ tput cols 2>/dev/tty; } 2>/dev/null || echo 80)"
    if [[ ! -t 1 ]] || [[ -n "${NO_COLOR:-}" ]] || [[ "${TERM:-dumb}" == dumb ]] || [[ "$cols" -lt "$width" ]]; then
        printf '\nPura Vida  |  %s  |  %s\n\n' "$platforms" "$tagline"
        return 0
    fi

    local reset=$'\033[0m' out=$'\n' row x top bottom pair last glyph
    for ((row = 0; row < ${#BANNER_ART[@]}; row += 2)); do
        last=""
        for ((x = 0; x < width; x++)); do
            top="${BANNER_ART[row]:x:1}"
            bottom="${BANNER_ART[row + 1]:x:1}"
            pair="$top$bottom"
            if [[ "$pair" != "$last" ]]; then
                last="$pair"
                out+="$reset"
                if [[ "$top" == "$bottom" ]]; then
                    glyph=" "
                    if [[ "$top" != . ]]; then banner_color 48 "$top"; out+="$REPLY"; fi
                elif [[ "$top" == . ]]; then
                    glyph="▄"
                    banner_color 38 "$bottom"; out+="$REPLY"
                else
                    glyph="▀"
                    banner_color 38 "$top"; out+="$REPLY"
                    if [[ "$bottom" != . ]]; then banner_color 48 "$bottom"; out+="$REPLY"; fi
                fi
            fi
            out+="$glyph"
        done
        out+="$reset"$'\n'
    done
    banner_color 38 l
    printf '%s\n     %s%s%s  |  %s\n\n' "$out" "$REPLY" "$tagline" "$reset" "$platforms"
}

# Set REPLY to the escape code for a palette letter; $1 is 38 (foreground) or 48 (background).
banner_color() {
    local hex="${BANNER_PALETTE#*"$2"=}"
    local r=$((16#${hex:0:2})) g=$((16#${hex:2:2})) b=$((16#${hex:4:2}))
    case "${COLORTERM:-}" in
        truecolor|24bit) REPLY=$'\033'"[$1;2;$r;$g;${b}m" ;;
        # macOS Terminal and others: nearest color in the 256-color cube (0, 95, 135 ... 255).
        *)
            r=$((r < 48 ? 0 : r < 115 ? 1 : (r - 35) / 40))
            g=$((g < 48 ? 0 : g < 115 ? 1 : (g - 35) / 40))
            b=$((b < 48 ? 0 : b < 115 ? 1 : (b - 35) / 40))
            REPLY=$'\033'"[$1;5;$((16 + 36 * r + 6 * g + b))m" ;;
    esac
}

main "$@"

# Pura Vida for Windows PowerShell 5.1 and PowerShell 7.
[CmdletBinding()]
param(
    [Alias('n', 'dry-run')][switch]$DryRun,
    [Alias('skip-gh-auth')][switch]$SkipGhAuth,
    [Alias('h')][switch]$Help
)

$ErrorActionPreference = 'Stop'
if ($Help) {
    Write-Host @'
Usage: .\install.ps1 [-DryRun] [-SkipGhAuth] [-Help]

  -DryRun       Preview setup without downloading or changing anything
  -SkipGhAuth   Skip GitHub CLI authentication
  -Help         Show this help
'@
    return
}

# The beach scene, one letter per pixel ('.' is transparent). Two rows share a line of
# text through half blocks. Keep the art and palette in sync with install.sh.
$bannerPalette = 'a=2b1055 b=45146b c=6b1d7a d=96277f e=c2367a f=e34d6b g=f56b57 h=fd8d4a i=ffb04a j=fff3b0 k=ffe066 l=ffc93c ' +
    'm=ff9f1c n=0b7a8f o=0a5f7d p=0a4668 q=3fc1c9 r=f4d58d s=e0b566 t=3b1f2b u=0f5132 v=2f9e44 w=ffffff'
$bannerArt = @'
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
'@

function Show-Banner {
    $tagline = 'just the good life'
    $art = $bannerArt -split '\r?\n'
    $width = $art[0].Length
    try { $columns = [Console]::WindowWidth } catch { $columns = 0 }
    if (!$Host.UI.SupportsVirtualTerminal -or [Console]::IsOutputRedirected -or $env:NO_COLOR -or $columns -lt $width) {
        Write-Host "Pura Vida  |  Windows  |  $tagline"
        return
    }

    # Build escape codes and glyphs from numbers so this file stays plain ASCII,
    # which Windows PowerShell 5.1 needs to read it correctly from disk.
    $esc = [string][char]27
    $reset = "$esc[0m"
    $upper = [string][char]0x2580
    $lower = [string][char]0x2584
    $fg = @{}
    $bg = @{ '.' = '' }
    foreach ($entry in $bannerPalette -split ' ') {
        $name, $hex = $entry -split '='
        $rgb = (0, 2, 4 | ForEach-Object { [Convert]::ToInt32($hex.Substring($_, 2), 16) }) -join ';'
        $fg[$name] = "$esc[38;2;${rgb}m"
        $bg[$name] = "$esc[48;2;${rgb}m"
    }

    $out = [System.Text.StringBuilder]::new()
    for ($row = 0; $row -lt $art.Count; $row += 2) {
        [void]$out.AppendLine()
        $last = ''
        for ($x = 0; $x -lt $width; $x++) {
            $top = [string]$art[$row][$x]
            $bottom = [string]$art[$row + 1][$x]
            if ("$top$bottom" -ne $last) {
                $last = "$top$bottom"
                if ($top -eq $bottom) { $glyph = ' '; $color = $bg[$top] }
                elseif ($top -eq '.') { $glyph = $lower; $color = $fg[$bottom] }
                else { $glyph = $upper; $color = $fg[$top] + $bg[$bottom] }
                [void]$out.Append($reset + $color)
            }
            [void]$out.Append($glyph)
        }
        [void]$out.Append($reset)
    }
    Write-Host $out.ToString()
    Write-Host "`n     $($fg['l'])$tagline$reset  |  Windows`n"
}

Show-Banner
if (!$DryRun) {
    if ($env:OS -ne 'Windows_NT') { throw 'Use install.sh on macOS or Ubuntu.' }
    if (!(Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        throw 'Install or update App Installer from the Microsoft Store, reopen PowerShell and retry.'
    }
    # Inspect native command exit codes ourselves, including expected misses.
    $PSNativeCommandUseErrorActionPreference = $false
}

$failures = [System.Collections.Generic.List[string]]::new()
function Invoke-Step($Name, [scriptblock]$Action) {
    if ($DryRun) {
        Write-Host "[DRY-RUN] $Name"
        return
    }
    Write-Host "[INFO] $Name"
    try {
        & $Action
    } catch {
        $failures.Add($Name)
        Write-Warning "$Name failed. $_"
    }
}

function Update-SessionPath {
    # Include installers' PATH changes without losing session-only entries.
    $paths = $env:Path, [Environment]::GetEnvironmentVariable('Path', 'Machine'),
        [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = (($paths -split ';' | Where-Object { $_ } | Select-Object -Unique) -join ';')
}

function Install-Language($Language) {
    # Windows PowerShell can turn redirected stderr into terminating errors.
    $requested = & {
        $ErrorActionPreference = 'Continue'
        mise.exe config get --global "tools.$Language" 2>$null
    }
    if ($requested -and $requested -ne 'latest') {
        mise.exe install --yes $Language
    } else {
        $version = 'latest'
        if ($requested -eq 'latest') {
            $installed = mise.exe latest --installed $Language 2>$null
            if ($installed) { $version = $installed }
        }
        mise.exe use --global --yes --pin "$Language@$version"
    }
    if ($LASTEXITCODE) { throw "mise exited with $LASTEXITCODE" }
}

function Enable-MiseShims {
    # Shims work across shells, including when profile scripts are disabled.
    $report = mise.exe doctor --json | ConvertFrom-Json
    $shims = $report.dirs.shims
    if (!$shims) { throw 'Could not determine the mise shims directory.' }
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($shims -notin ($userPath -split ';')) {
        [Environment]::SetEnvironmentVariable('Path', "$shims;$userPath", 'User')
    }
    Update-SessionPath
}

function Install-NerdFont {
    $dir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    $key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    $family = 'CaskaydiaMono Nerd Font Mono'
    $file = 'CaskaydiaMonoNerdFontMono-Regular.ttf'
    $dest = Join-Path $dir $file
    if (!(Test-Path -LiteralPath $dest)) {
        $tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
        New-Item -ItemType Directory -Path $tmp | Out-Null
        try {
            $url = 'https://github.com/ryanoasis/nerd-fonts/releases/latest/download/CascadiaMono.zip'
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile "$tmp\font.zip"
            Expand-Archive -LiteralPath "$tmp\font.zip" -DestinationPath $tmp
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Copy-Item -LiteralPath "$tmp\$file" -Destination $dest
        } finally {
            Remove-Item -LiteralPath $tmp -Recurse -Force
        }
    }
    if (!(Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    New-ItemProperty -Path $key -Name "$family (TrueType)" -Value $dest -PropertyType String -Force | Out-Null
}

function Install-FromScript($Command, $Url) {
    if (Get-Command $Command -ErrorAction SilentlyContinue) {
        Write-Host "$Command already installed"
        return
    }
    # Isolate upstream scripts (which may call exit) from the setup session.
    powershell.exe -NoProfile -Command "& ([scriptblock]::Create((Invoke-RestMethod '$Url')))"
    if ($LASTEXITCODE) { throw "Installer exited with $LASTEXITCODE" }
    Update-SessionPath
    if (!(Get-Command $Command -ErrorAction SilentlyContinue)) { throw "$Command missing from PATH" }
}

function Install-Codex {
    # Stops the upstream script from asking to start Codex during setup.
    $previous = $env:CODEX_NON_INTERACTIVE
    $env:CODEX_NON_INTERACTIVE = '1'
    try {
        Install-FromScript 'codex' 'https://chatgpt.com/codex/install.ps1'
    } finally {
        $env:CODEX_NON_INTERACTIVE = $previous
    }
}

function Find-JsonValue($Text, [string[]]$Path) {
    # Returns the position of a value in JSON that may have comments, or nothing.
    # An empty path finds the root object.
    $tokens = @([regex]::Matches($Text, '//.*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"|[{}\[\]:,]|[^\s{}\[\]:,"/]+') |
        Where-Object { $_.Value -notmatch '^/[/*]' })
    $first = 0
    foreach ($key in $Path) {
        if ($first -ge $tokens.Count -or $tokens[$first].Value -ne '{') { return }
        $depth = 0
        $match = -1
        for ($i = $first; $i -lt $tokens.Count; $i++) {
            $token = $tokens[$i].Value
            if ($token -in '{', '[') { $depth++ }
            elseif ($token -in '}', ']') { $depth--; if (!$depth) { break } }
            elseif ($depth -eq 1 -and $token -ceq "`"$key`"" -and $i + 2 -lt $tokens.Count -and $tokens[$i + 1].Value -eq ':') {
                $match = $i + 2
            }
        }
        if ($match -lt 0) { return }
        $first = $match
    }
    if ($first -ge $tokens.Count) { return }
    [pscustomobject]@{
        Index = $tokens[$first].Index
        Value = $tokens[$first].Value
        IsEmpty = $first + 1 -lt $tokens.Count -and $tokens[$first + 1].Value -eq '}'
    }
}

function Set-JsonValue($Text, [string[]]$Path, $Json) {
    # Edits the text, because rewriting it from parsed JSON would drop comments and formatting.
    $current = Find-JsonValue $Text $Path
    if ($current) {
        if ($current.Value -in '{', '[') { throw "Unexpected value for $($Path -join '.')" }
        return $Text.Remove($current.Index, $current.Value.Length).Insert($current.Index, $Json)
    }
    $parentPath = @($Path | Select-Object -SkipLast 1)
    $member = "`"$($Path[-1])`": $Json"
    $parent = Find-JsonValue $Text $parentPath
    if (!$parent -and $parentPath) { return Set-JsonValue $Text $parentPath "{ $member }" }
    if (!$parent -or $parent.Value -ne '{') { throw "Expected an object at '$($parentPath -join '.')'" }
    $comma = if ($parent.IsEmpty) { '' } else { ',' }
    $Text.Insert($parent.Index + 1, "`n$(' ' * 4 * $Path.Count)$member$comma")
}

function Set-TerminalSetting($SettingsPath, [string[]]$Path, $Value) {
    $text = ''
    if (Test-Path -LiteralPath $SettingsPath) { $text = [IO.File]::ReadAllText($SettingsPath) }
    $isNew = !$text.Trim()
    if ($isNew) {
        # Terminal hasn't run yet. It only adds these standard shortcuts when it creates the file.
        New-Item -ItemType Directory -Force -Path (Split-Path $SettingsPath) | Out-Null
        $text = @'
{
    "copyOnSelect": false,
    "copyFormatting": false,
    "actions": [
        { "command": { "action": "copy", "singleLine": false }, "keys": "ctrl+c" },
        { "command": "paste", "keys": "ctrl+v" },
        { "command": { "action": "splitPane", "split": "auto", "splitMode": "duplicate" }, "keys": "alt+shift+d" }
    ]
}
'@
    }
    if ($Path[-1] -eq 'face' -and !(Find-JsonValue $text 'profiles', 'defaults', 'font')) {
        # Terminal ignores these older settings once a font object exists, so stay with them.
        foreach ($legacy in 'fontFace', 'fontSize', 'fontWeight') {
            if (Find-JsonValue $text 'profiles', 'defaults', $legacy) { $Path = 'profiles', 'defaults', 'fontFace' }
        }
    }
    $current = Find-JsonValue $text $Path
    if ($current -and $current.Value -eq "`"$Value`"") {
        Write-Host "$($Path -join '.') is already set in $SettingsPath"
        return
    }
    $new = Set-JsonValue $text $Path "`"$Value`""
    if (!$isNew) {
        $backup = "$SettingsPath.backup-$(Get-Date -Format yyyyMMddHHmmssfff)"
        Copy-Item -LiteralPath $SettingsPath -Destination $backup
        Write-Host "Backed up $SettingsPath to $backup"
    }
    # WriteAllText writes UTF-8 without a byte order mark.
    [IO.File]::WriteAllText($SettingsPath, $new)
}

function Get-TerminalSettingsPath {
    # The Store and WinGet version, then the unpackaged one (Scoop, zip).
    $package = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe"
    $unpackaged = "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
    $settings = @(
        if (Test-Path -LiteralPath $package) { "$package\LocalState\settings.json" }
        if (Test-Path -LiteralPath $unpackaged) { $unpackaged }
    )
    if (!$settings) { throw 'Could not find Windows Terminal settings.' }
    $settings
}

function Set-NushellDefault {
    # Nushell's installer adds a Windows Terminal profile with this fixed ID.
    $guid = '{47302f9c-1ac4-566c-aa3e-8cf29889d6ab}'
    $fragments = $env:LOCALAPPDATA, $env:ProgramData | ForEach-Object { "$_\Microsoft\Windows Terminal\Fragments\*\*.json" }
    if (!(Get-Item -Path $fragments -ErrorAction SilentlyContinue | Select-String -SimpleMatch $guid -List)) {
        throw "Nushell's Windows Terminal profile is missing. Reinstall Nushell.Nushell with WinGet."
    }
    foreach ($file in Get-TerminalSettingsPath) { Set-TerminalSetting $file 'defaultProfile' $guid }
}

function Set-TerminalFont {
    if (!(Test-Path -LiteralPath "$env:LOCALAPPDATA\Microsoft\Windows\Fonts\CaskaydiaMonoNerdFontMono-Regular.ttf")) {
        throw 'The font is not installed.'
    }
    # The defaults apply to every profile that doesn't choose its own font.
    foreach ($file in Get-TerminalSettingsPath) {
        Set-TerminalSetting $file 'profiles', 'defaults', 'font', 'face' 'CaskaydiaMono Nerd Font Mono'
    }
}

function Find-Vim {
    # Vim's installer doesn't add vim.exe to PATH. Skip PATH lookups, which can find
    # the Unix-style Vim bundled with Git that reads ~/.vimrc instead of ~/_vimrc.
    $dirs = @(
        foreach ($key in 'HKLM:\SOFTWARE\Vim\Gvim', 'HKLM:\SOFTWARE\WOW6432Node\Vim\Gvim', 'HKCU:\SOFTWARE\Vim\Gvim') {
            $gvim = (Get-ItemProperty -Path $key -ErrorAction SilentlyContinue).path
            if ($gvim) { Split-Path $gvim }
        }
        foreach ($root in $env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs") {
            if ($root) { (Get-Item -Path "$root\Vim\vim*" -ErrorAction SilentlyContinue).FullName }
        }
    )
    $vim = $dirs | Where-Object { $_ } | ForEach-Object { Join-Path $_ 'vim.exe' } |
        Where-Object { Test-Path -LiteralPath $_ } | Get-Item |
        Sort-Object { [version]('{0}.{1}' -f $_.VersionInfo.FileMajorPart, $_.VersionInfo.FileMinorPart) } -Descending |
        Select-Object -First 1
    if (!$vim) { throw 'Could not find vim.exe.' }
    $version = [version]('{0}.{1}' -f $vim.VersionInfo.FileMajorPart, $vim.VersionInfo.FileMinorPart)
    if ($version -lt [version]'9.1') {
        throw "Vim $version is too old for these dotfiles. Run 'winget upgrade vim.vim' first."
    }
    $vim.FullName
}

function Install-Dotfile($Source, $Destination) {
    if (Test-Path -LiteralPath $Destination) {
        # Ignore line endings, which Git may have converted in an earlier copy.
        $old, $new = $Destination, $Source | ForEach-Object { [IO.File]::ReadAllText($_) -replace "`r" }
        if ($old -ceq $new) {
            Write-Host "$Destination is up to date"
            return
        }
        # Moving also keeps a symlink's target untouched.
        $backup = "$Destination.backup-$(Get-Date -Format yyyyMMddHHmmssfff)"
        Move-Item -LiteralPath $Destination -Destination $backup
        Write-Host "Backed up $Destination to $backup"
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $Destination) | Out-Null
    Copy-Item -LiteralPath $Source -Destination $Destination
}

function Install-VimDotfiles {
    $vim = Find-Vim
    # Vim prefers the HOME variable over the user profile when both exist.
    $vimHome = if ($env:HOME) { $env:HOME } else { $HOME }
    $vimfiles = Join-Path $vimHome 'vimfiles'
    $vimrc = Join-Path $vimHome '_vimrc'
    New-Item -ItemType Directory -Force -Path $vimfiles | Out-Null

    $tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
    $log = "$tmp\error.txt"
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        git.exe clone --quiet --depth 1 https://github.com/DanBradbury/dotfiles "$tmp\dotfiles"
        if ($LASTEXITCODE) { throw "Cloning dotfiles exited with $LASTEXITCODE" }

        # The vimrc loads a packview.vim working copy itself when there is one.
        $manager = "$vimfiles\pack\local\start\packview.vim"
        $managers = $manager, "$vimHome\Documents\GitHub\packview.vim"
        if (!($managers | Where-Object { Test-Path -LiteralPath "$_\plugin\packview.vim" })) {
            git.exe clone --quiet https://github.com/DanBradbury/packview.vim $manager
            if ($LASTEXITCODE) { throw "Cloning packview.vim exited with $LASTEXITCODE" }
        }

        Install-Dotfile "$tmp\dotfiles\goducks.vim" "$vimfiles\autoload\airline\themes\goducks.vim"
        Install-Dotfile "$tmp\dotfiles\vimrc" $vimrc

        # The bang makes Packview install in the foreground, so Vim exits when it's done.
        # Test mode stops copilot-chat.vim from opening its GitHub sign-in during setup.
        $install = "try | execute 'PackviewInstall!' | catch | " +
            "call writefile([v:exception], `$PURA_VIDA_VIM_LOG) | cquit | endtry"
        $env:PURA_VIDA_VIM_LOG = $log
        Write-Host 'Installing Vim plugins (this can take a few minutes)'
        Push-Location -LiteralPath $vimfiles
        try {
            $null | & $vim -es -n -i NONE --cmd 'let g:copilot_chat_test_mode = 1' -u $vimrc -c $install -c 'qa!'
            $code = $LASTEXITCODE
        } finally {
            Pop-Location
            Remove-Item Env:\PURA_VIDA_VIM_LOG
        }
        if (Test-Path -LiteralPath $log) { throw "Installing Vim plugins: $(Get-Content -Raw -LiteralPath $log)" }
        if ($code) { throw "Vim exited with $code while installing plugins" }
    } finally {
        # Git marks its object files read-only, which needs -Force.
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
}

$packages = @(
    'Microsoft.WindowsTerminal', 'Microsoft.PowerShell', 'Git.Git', 'GitHub.cli',
    'Nushell.Nushell', 'JesseDuffield.lazygit', 'vim.vim', 'jdx.mise', 'GitHub.Copilot',
    'Anthropic.ClaudeCode', 'Anthropic.Claude', 'OpenAI.ChatGPT',
    'xAI.GrokBot', 'Obsidian.Obsidian'
)
foreach ($id in $packages) {
    Invoke-Step "winget install --id $id --exact --source winget --no-upgrade" {
        $selection = @('--id', $id, '--exact', '--source', 'winget', '--accept-source-agreements')
        winget.exe list @selection | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "$id already installed"
        } else {
            winget.exe install @selection --no-upgrade --accept-package-agreements
            if ($LASTEXITCODE) { throw "WinGet exited with $LASTEXITCODE" }
        }
    }
}
if (!$DryRun) { Update-SessionPath }

# WinGet's Codex package has no codex command when Windows doesn't allow symlinks
# (no admin rights or Developer Mode), so use OpenAI's own installer.
Invoke-Step 'Install Codex CLI (codex)' { Install-Codex }

Invoke-Step 'Make Nushell the default Windows Terminal profile' { Set-NushellDefault }

# Avoid inheriting the invoking project's mise config.
if (!$DryRun) { Push-Location -LiteralPath $HOME }
try {
    foreach ($lang in 'python', 'ruby', 'go', 'java', 'node', 'rust') {
        Invoke-Step "Install $lang with mise (keep global pins)" { Install-Language $lang }
    }
    Invoke-Step 'Add mise shims to user PATH' { Enable-MiseShims }
} finally {
    if (!$DryRun) { Pop-Location }
}

Invoke-Step 'Install CaskaydiaMono Nerd Font Mono for this user' { Install-NerdFont }
Invoke-Step 'Use CaskaydiaMono Nerd Font Mono in Windows Terminal' { Set-TerminalFont }
Invoke-Step 'Install vim dotfiles and plugins from github.com/DanBradbury/dotfiles' { Install-VimDotfiles }
Invoke-Step 'Install Herdr (herdr.exe)' { Install-FromScript 'herdr.exe' 'https://herdr.dev/install.ps1' }
$arch = $env:PROCESSOR_ARCHITEW6432
if (!$arch) { $arch = $env:PROCESSOR_ARCHITECTURE }
if ($arch -eq 'AMD64' -or ($DryRun -and !$arch)) {
    Invoke-Step 'Install Herdr desktop (herdr-app.exe)' {
        Install-FromScript 'herdr-app.exe' 'https://releases.herdr.dev/app/install.ps1'
    }
} else {
    Write-Warning 'The Herdr desktop app requires x64 Windows. Skipping.'
}

function Pin-TaskbarApps {
    $targets = 'Windows Terminal', 'PowerShell', 'Claude', 'ChatGPT', 'Grok Bot', 'Obsidian', 'Herdr'
    $shell = New-Object -ComObject Shell.Application
    $appsFolder = $shell.Namespace('shell:AppsFolder')
    $startApps = Get-StartApps
    $shortcutDirs = @(
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
    )

    foreach ($target in $targets) {
        $item = $null
        $app = $startApps | Where-Object Name -EQ $target | Select-Object -First 1
        if ($app) { $item = $appsFolder.ParseName($app.AppID) }
        if (!$item) {
            $shortcut = Get-ChildItem -Path $shortcutDirs -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue |
                Where-Object BaseName -EQ $target | Select-Object -First 1
            if ($shortcut) {
                $item = $shell.Namespace($shortcut.DirectoryName).ParseName($shortcut.Name)
            }
        }
        if (!$item) {
            Write-Warning "No Start-menu entry found for $target; skipping taskbar pin."
            continue
        }

        $verbs = @($item.Verbs())
        $alreadyPinned = $verbs | Where-Object { $_.Name.Replace('&', '').Trim() -match '^Unpin to taskbar$|^Unpin from taskbar$' } |
            Select-Object -First 1
        if ($alreadyPinned) {
            Write-Host "$target is already pinned to the taskbar"
            continue
        }
        $pin = $verbs | Where-Object { $_.Name.Replace('&', '').Trim() -match '^Pin to taskbar$' } |
            Select-Object -First 1
        if ($pin) {
            $pin.DoIt()
            Write-Host "Pinned $target to the taskbar"
        } else {
            Write-Warning "Windows does not expose a taskbar pin action for $target; pin it manually if needed."
        }
    }
}

Invoke-Step 'Pin installed desktop apps to the taskbar where supported' { Pin-TaskbarApps }

if (!$SkipGhAuth) {
    Invoke-Step 'gh auth login (if needed)' {
        $ErrorActionPreference = 'Continue'
        gh.exe auth status *> $null
        if ($LASTEXITCODE) {
            if (![Console]::IsInputRedirected) { gh.exe auth login }
            if ($LASTEXITCODE) { Write-Warning "Run 'gh auth login' later to authenticate." }
        }
    }
}
if ($DryRun) {
    Write-Host 'Dry run complete. Re-run without -DryRun to install.'
    return
}
Write-Host "Reopen Windows Terminal to start in Nushell. If it can't find the CaskaydiaMono Nerd Font Mono font, sign out and back in."
if ($failures.Count) { throw "Setup incomplete. Retry the following steps by rerunning setup: $($failures -join ', ')" }
Write-Host 'Setup complete! Pura vida!'

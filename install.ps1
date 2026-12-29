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

Write-Host 'Pura Vida  |  Windows  |  just the good life'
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

function Install-Dotfiles {
    $url = 'https://github.com/DanBradbury/dotfiles/archive/refs/heads/master.zip'
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile (Join-Path $tmp 'dotfiles.zip')
        Expand-Archive -LiteralPath (Join-Path $tmp 'dotfiles.zip') -DestinationPath $tmp
        $source = Join-Path $tmp 'dotfiles-master'
        $files = @(
            @{ Source = 'vimrc'; Destination = (Join-Path $HOME '_vimrc') },
            @{ Source = 'goducks.vim'; Destination = (Join-Path $HOME 'vimfiles\autoload\airline\themes\goducks.vim') },
            @{ Source = 'nvim\keymaps.lua'; Destination = (Join-Path $env:LOCALAPPDATA 'nvim\lua\config\keymaps.lua') },
            @{ Source = 'nvim\extra_plugins.lua'; Destination = (Join-Path $env:LOCALAPPDATA 'nvim\lua\plugins\extra_plugins.lua') }
        )
        foreach ($file in $files) {
            if (!(Test-Path -LiteralPath (Join-Path $source $file.Source) -PathType Leaf)) {
                throw "Dotfiles archive is missing $($file.Source)"
            }
        }
        foreach ($file in $files) {
            $dest = $file.Destination
            if ((Test-Path -LiteralPath $dest) -or
                ($file.Source -eq 'vimrc' -and (Test-Path -LiteralPath (Join-Path $HOME '.vimrc')))) {
                Write-Warning "Preserving existing Vim or Neovim configuration for $dest"
                continue
            }
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
            Copy-Item -LiteralPath (Join-Path $source $file.Source) -Destination $dest
            Write-Host "Installed $dest"
        }
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
}

function Install-Herdr($Command, $Url) {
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

$packages = @(
    'Microsoft.WindowsTerminal', 'Microsoft.PowerShell', 'Git.Git', 'GitHub.cli',
    'JesseDuffield.lazygit', 'vim.vim', 'jdx.mise', 'GitHub.Copilot',
    'OpenAI.Codex', 'Anthropic.ClaudeCode', 'Anthropic.Claude', 'OpenAI.ChatGPT',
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

Invoke-Step 'Download and install Vim and Neovim dotfiles (preserve existing files)' { Install-Dotfiles }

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
Invoke-Step 'Install Herdr (herdr.exe)' { Install-Herdr 'herdr.exe' 'https://herdr.dev/install.ps1' }
$arch = $env:PROCESSOR_ARCHITEW6432
if (!$arch) { $arch = $env:PROCESSOR_ARCHITECTURE }
if ($arch -eq 'AMD64' -or ($DryRun -and !$arch)) {
    Invoke-Step 'Install Herdr desktop (herdr-app.exe)' {
        Install-Herdr 'herdr-app.exe' 'https://releases.herdr.dev/app/install.ps1'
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
Write-Host "Reopen Windows Terminal and select PowerShell. Under Settings > Profiles > Defaults > Appearance, choose 'CaskaydiaMono Nerd Font Mono'. Sign out and back in if needed."
if ($failures.Count) { throw "Setup incomplete. Retry the following steps by rerunning setup: $($failures -join ', ')" }
Write-Host 'Setup complete! Pura vida!'

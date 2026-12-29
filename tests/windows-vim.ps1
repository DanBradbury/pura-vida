# Installs the vim dotfiles into a temporary home folder, using the installer's own functions.
$ErrorActionPreference = 'Stop'
$ast = [System.Management.Automation.Language.Parser]::ParseFile("$PWD\install.ps1", [ref]$null, [ref]$null)
$functions = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
foreach ($name in 'Find-Vim', 'Install-Dotfile', 'Install-VimDotfiles') {
    . ([scriptblock]::Create(($functions | Where-Object Name -EQ $name).Extent.Text))
}

$oldHome = $env:HOME
$env:HOME = Join-Path ([IO.Path]::GetTempPath()) "pura vida $([guid]::NewGuid())"
New-Item -ItemType Directory -Path $env:HOME | Out-Null
try {
    $vimrc = "$env:HOME\_vimrc"
    $lock = "$env:HOME\vimfiles\packview.json.lock"
    Set-Content -LiteralPath $vimrc -Value '" my old vimrc'
    Write-Host "Using $(Find-Vim)"
    Install-VimDotfiles

    $backups = @(Get-ChildItem -LiteralPath $env:HOME -Filter '_vimrc.backup-*')
    if ($backups.Count -ne 1 -or (Get-Content -Raw $backups[0].FullName) -notmatch 'my old vimrc') { throw 'Old vimrc not backed up' }
    if (!(Test-Path "$env:HOME\vimfiles\autoload\airline\themes\goducks.vim")) { throw 'Airline theme missing' }

    # Every declared plugin should be locked, and loaded by a normal start.
    $report = "$env:HOME\report.txt"
    $env:REPORT = $report
    $null | & (Find-Vim) -es -n -i NONE --cmd 'let g:copilot_chat_test_mode = 1' -u $vimrc `
        -c "call writefile([len(g:packview_plugins), exists(':NERDTree'), exists(':Git'), v:errmsg], `$REPORT)" -c 'qa!'
    $declared, $nerdtree, $fugitive, $message = Get-Content $report
    $locked = @((Get-Content -Raw $lock | ConvertFrom-Json).PSObject.Properties).Count
    Write-Host "$locked of $declared plugins installed. Last Vim message: $message"
    if ([int]$declared -lt 1 -or $locked -ne [int]$declared) { throw 'Plugins missing from the lockfile' }
    if ($nerdtree -ne 2 -or $fugitive -ne 2) { throw 'Plugins did not load' }

    # A rerun changes nothing.
    $before = Get-FileHash $lock, $vimrc | ForEach-Object Hash
    Install-VimDotfiles
    $after = Get-FileHash $lock, $vimrc | ForEach-Object Hash
    if ("$before" -ne "$after") { throw 'Rerun changed files' }
    if (@(Get-ChildItem -LiteralPath $env:HOME -Filter '_vimrc.backup-*').Count -ne 1) { throw 'Rerun made another backup' }

    # A failed plugin install is reported. Packview refuses to run while this folder exists.
    New-Item -ItemType Directory -Path "$lock.busy" | Out-Null
    $failure = ''
    try { Install-VimDotfiles } catch { $failure = "$_" }
    Write-Host "Expected failure: $failure"
    if ($failure -notmatch 'Another sync owns') { throw 'Plugin failure not reported' }
} finally {
    Remove-Item -LiteralPath $env:HOME -Recurse -Force
    $env:HOME = $oldHome
}
# The last Vim run failed on purpose, so don't pass its exit code on.
exit 0

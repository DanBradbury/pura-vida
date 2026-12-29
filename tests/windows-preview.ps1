$setup = [scriptblock]::Create((Get-Content -Raw install.ps1))
$preview = & $setup -DryRun -SkipGhAuth 6>&1 | Out-String
Write-Host $preview
foreach ($expected in 'winget install', 'OpenAI.ChatGPT', 'xAI.GrokBot', 'Install Codex CLI', 'Nushell.Nushell', 'Make Nushell the default', 'Font Mono in Windows Terminal',
    'DanBradbury/dotfiles',
    'herdr.exe', 'herdr-app.exe', 'Pin installed desktop apps to the taskbar', 'Dry run complete') {
    if (!$preview.Contains($expected)) { throw "Missing $expected" }
}
if ($preview.Contains('gh auth login')) { throw 'SkipGhAuth ignored' }
.\install.ps1 -Help

# The art needs a real console, which CI steps don't have, so preview in a new window.
$log = Join-Path ([IO.Path]::GetTempPath()) 'pura-vida-banner.txt'
# PowerShell 7 strips colors from redirected output unless told otherwise.
$command = "if (`$PSStyle) { `$PSStyle.OutputRendering = 'Ansi' }; .\install.ps1 -DryRun -SkipGhAuth 6> '$log'"
Start-Process (Get-Process -Id $PID).Path -Wait -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', "`"$command`""
$banner = Get-Content -Raw $log
if (!$banner.Contains("$([char]27)[48;2;") -or !$banner.Contains([string][char]0x2580)) { throw 'Colored banner missing' }

$setup = [scriptblock]::Create((Get-Content -Raw install.ps1))
$preview = & $setup -DryRun -SkipGhAuth 6>&1 | Out-String
Write-Host $preview
foreach ($expected in 'winget install', 'dotfiles', 'OpenAI.ChatGPT', 'xAI.GrokBot',
    'herdr.exe', 'herdr-app.exe', 'Pin installed desktop apps to the taskbar', 'Dry run complete') {
    if (!$preview.Contains($expected)) { throw "Missing $expected" }
}
if ($preview.Contains('gh auth login')) { throw 'SkipGhAuth ignored' }
.\install.ps1 -Help

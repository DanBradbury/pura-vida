$setup = [scriptblock]::Create((Get-Content -Raw install.ps1))
$preview = & $setup -DryRun -SkipGhAuth 6>&1 | Out-String
Write-Host $preview
foreach ($expected in 'winget install', 'dotfiles', 'herdr.exe', 'herdr-app.exe', 'Dry run complete') {
    if (!$preview.Contains($expected)) { throw "Missing $expected" }
}
if ($preview.Contains('gh auth login')) { throw 'SkipGhAuth ignored' }
.\install.ps1 -Help

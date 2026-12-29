# Makes Nushell the default profile in sample Windows Terminal settings, using the installer's own functions.
$ErrorActionPreference = 'Stop'
$ast = [System.Management.Automation.Language.Parser]::ParseFile("$PWD/install.ps1", [ref]$null, [ref]$null)
$functions = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
foreach ($name in 'Set-DefaultTerminalProfile', 'Set-NushellDefault') {
    . ([scriptblock]::Create(($functions | Where-Object Name -EQ $name).Extent.Text))
}
function Assert-Equal($Actual, $Expected) {
    if ($Actual -cne $Expected) { throw "Expected:`n$Expected`nGot:`n$Actual" }
}

$guid = '{47302f9c-1ac4-566c-aa3e-8cf29889d6ab}'
$dir = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$file = Join-Path $dir 'settings.json'
try {
    # First run: Terminal hasn't created its settings yet.
    Set-DefaultTerminalProfile $file $guid
    Assert-Equal ([IO.File]::ReadAllText($file) | ConvertFrom-Json).defaultProfile $guid

    # Only the value changes. Comments, trailing commas and non-ASCII text stay.
    $sample = "// { top`r`n{`r`n  // `"defaultProfile`": `"old`",`r`n  `"defaultProfile`": `"{1}`",`r`n  `"name`": `"caf$([char]0xe9) // {`",`r`n}"
    [IO.File]::WriteAllText($file, $sample)
    Set-DefaultTerminalProfile $file $guid
    Assert-Equal ([IO.File]::ReadAllText($file)) $sample.Replace('{1}', $guid)
    $backups = @(Get-ChildItem $dir -Filter 'settings.json.backup-*')
    Assert-Equal $backups.Count 1
    Assert-Equal ([IO.File]::ReadAllText($backups[0].FullName)) $sample

    # A rerun changes nothing.
    Set-DefaultTerminalProfile $file $guid
    Assert-Equal @(Get-ChildItem $dir -Filter 'settings.json.backup-*').Count 1

    # Settings without a default profile get one.
    [IO.File]::WriteAllText($file, "/* { */ {`"theme`": `"dark`"}")
    Set-DefaultTerminalProfile $file $guid
    $text = [IO.File]::ReadAllText($file)
    Assert-Equal $text "/* { */ {`n    `"defaultProfile`": `"$guid`",`"theme`": `"dark`"}"

    # With Nushell really installed, its Terminal profile must have the expected ID.
    if ($env:OS -eq 'Windows_NT') {
        $package = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe"
        New-Item -ItemType Directory -Force -Path $package | Out-Null
        Set-NushellDefault
        Assert-Equal (Get-Content -Raw "$package\LocalState\settings.json").Contains($guid) $true
    }
} finally {
    Remove-Item -LiteralPath $dir -Recurse -Force
}
Write-Host 'Windows Terminal checks passed'

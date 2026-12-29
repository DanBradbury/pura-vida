# Sets the default profile and font in sample Windows Terminal settings, using the installer's own functions.
$ErrorActionPreference = 'Stop'
$ast = [System.Management.Automation.Language.Parser]::ParseFile("$PWD/install.ps1", [ref]$null, [ref]$null)
$functions = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
foreach ($name in 'Find-JsonValue', 'Set-JsonValue', 'Set-TerminalSetting', 'Get-TerminalSettingsPath',
    'Install-NerdFont', 'Set-NushellDefault', 'Set-TerminalFont') {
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
    Set-TerminalSetting $file 'defaultProfile' $guid
    Assert-Equal ([IO.File]::ReadAllText($file) | ConvertFrom-Json).defaultProfile $guid

    # Only the value changes. Comments, trailing commas and non-ASCII text stay.
    $sample = "// { top`r`n{`r`n  // `"defaultProfile`": `"old`",`r`n  `"defaultProfile`": `"{1}`",`r`n  `"name`": `"caf$([char]0xe9) // {`",`r`n}"
    [IO.File]::WriteAllText($file, $sample)
    Set-TerminalSetting $file 'defaultProfile' $guid
    Assert-Equal ([IO.File]::ReadAllText($file)) $sample.Replace('{1}', $guid)
    $backups = @(Get-ChildItem $dir -Filter 'settings.json.backup-*')
    Assert-Equal $backups.Count 1
    Assert-Equal ([IO.File]::ReadAllText($backups[0].FullName)) $sample

    # A rerun changes nothing.
    Set-TerminalSetting $file 'defaultProfile' $guid
    Assert-Equal @(Get-ChildItem $dir -Filter 'settings.json.backup-*').Count 1

    # Settings without a default profile get one.
    [IO.File]::WriteAllText($file, "/* { */ {`"theme`": `"dark`"}")
    Set-TerminalSetting $file 'defaultProfile' $guid
    $text = [IO.File]::ReadAllText($file)
    Assert-Equal $text "/* { */ {`n    `"defaultProfile`": `"$guid`",`"theme`": `"dark`"}"

    # The font goes into the defaults for all profiles, whatever is there already.
    $font = 'CaskaydiaMono Nerd Font Mono'
    $face = 'profiles', 'defaults', 'font', 'face'
    $list = '"list": [{ "font": { "face": "Mine" }, "defaults": {} }]'
    foreach ($case in @(
        @('{}', "{`n    `"profiles`": { `"defaults`": { `"font`": { `"face`": `"$font`" } } }}"),
        @("{ `"profiles`": { $list } }", "{ `"profiles`": {`n        `"defaults`": { `"font`": { `"face`": `"$font`" } }, $list } }"),
        @("{ `"profiles`": { `"defaults`": {}, $list } }", "{ `"profiles`": { `"defaults`": {`n            `"font`": { `"face`": `"$font`" }}, $list } }"),
        @('{ "profiles": { "defaults": { "font": { "size": 9, /* "face" */ "face": "Old" } } } }',
            "{ `"profiles`": { `"defaults`": { `"font`": { `"size`": 9, /* `"face`" */ `"face`": `"$font`" } } } }"),
        @('{ "profiles": { "defaults": { "fontSize": 9 } } }',
            "{ `"profiles`": { `"defaults`": {`n            `"fontFace`": `"$font`", `"fontSize`": 9 } } }")
    )) {
        [IO.File]::WriteAllText($file, $case[0])
        Set-TerminalSetting $file $face $font
        Set-TerminalSetting $file $face $font
        $text = [IO.File]::ReadAllText($file)
        Assert-Equal $text $case[1]
    }

    # With Nushell really installed, its Terminal profile must have the expected ID.
    if ($env:OS -eq 'Windows_NT') {
        $package = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe"
        New-Item -ItemType Directory -Force -Path $package | Out-Null
        Set-NushellDefault
        Assert-Equal (Get-Content -Raw "$package\LocalState\settings.json").Contains($guid) $true
        Install-NerdFont
        Set-TerminalFont
        $settings = Get-Content -Raw "$package\LocalState\settings.json" | ConvertFrom-Json
        Assert-Equal $settings.defaultProfile $guid
        Assert-Equal $settings.profiles.defaults.font.face $font
    }
} finally {
    Remove-Item -LiteralPath $dir -Recurse -Force
}
Write-Host 'Windows Terminal checks passed'

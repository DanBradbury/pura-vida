# Installs Codex CLI with the installer's own functions, then runs it the way a new terminal would.
$ErrorActionPreference = 'Stop'
$ast = [System.Management.Automation.Language.Parser]::ParseFile("$PWD/install.ps1", [ref]$null, [ref]$null)
$functions = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
foreach ($name in 'Update-SessionPath', 'Install-FromScript', 'Install-Codex') {
    . ([scriptblock]::Create(($functions | Where-Object Name -EQ $name).Extent.Text))
}

# A leftover WinGet package without a codex command must not count as installed.
$package = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $package | Out-Null
New-Item -ItemType File -Path "$package\codex-x86_64-pc-windows-msvc.exe" | Out-Null
$env:Path = "$package;$env:Path"
Install-Codex
Install-Codex

# New terminals only get the PATH saved in the registry.
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
    [Environment]::GetEnvironmentVariable('Path', 'User')
$codex = (Get-Command codex).Source
if ((Split-Path -Leaf $codex) -ne 'codex.exe') { throw "Unexpected codex command: $codex" }
$version = codex --version
if ($LASTEXITCODE -or $version -notmatch '^codex-cli \d') { throw "Codex didn't run: $version" }
$fromNushell = nu --no-config-file -c 'codex --version'
if ($LASTEXITCODE -or $fromNushell -ne $version) { throw "Codex didn't run from Nushell: $fromNushell" }
Remove-Item -LiteralPath $package -Recurse -Force
Write-Host "Codex checks passed ($version, $codex)"

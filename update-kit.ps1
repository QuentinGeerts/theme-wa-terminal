#Requires -Version 7.2
<#
.SYNOPSIS
    Updates the kit with this PC's current configuration.

.DESCRIPTION
    1. Copies this PC's current configuration into the kit:
       VS Code settings and extensions, Windows Terminal (color scheme, window theme,
       PowerShell profile settings), the PowerShell profile and its modules.
    2. Shows what changed. Committing and pushing is left to you.

    The Wa VS Code theme has its own repository (theme-wa-vscode) and is not handled here.

    Run it from PowerShell 7, in the kit folder:
        pwsh -File .\update-kit.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$kit = $PSScriptRoot

# VS Code extensions left out of the kit (local.* = the Wa theme, installed from theme-wa-vscode)
$ignoredExtensions = @('local.*', 'enkia.tokyo-night')

function Write-Step([string]$Text) { Write-Host "`n▸ $Text" -ForegroundColor Magenta }
function Write-Ok([string]$Text)   { Write-Host "  ✓ $Text" -ForegroundColor Green }
function Write-Note([string]$Text) { Write-Host "  · $Text" -ForegroundColor DarkGray }

$git = [bool](Get-Command git -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $kit '.git'))
$code = Get-Command code -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
if (-not $code) {
    $c = Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd'
    if (Test-Path $c) { $code = $c }
}

Write-Host '🌸 Updating the Wa kit' -ForegroundColor Magenta

# ───────────────────────── VS Code settings and extensions ─────────────────────────
Write-Step 'VS Code: settings and extensions'
Copy-Item -LiteralPath (Join-Path $env:APPDATA 'Code\User\settings.json') -Destination (Join-Path $kit 'vscode\settings.json') -Force
Write-Ok 'settings.json'
if ($code) {
    $ext = & $code --list-extensions 2>$null | Where-Object {
        $e = $_; -not ($ignoredExtensions | Where-Object { $e -like $_ })
    }
    @('# VS Code extensions installed by install.ps1 (one per line, # = comment)') + $ext |
        Set-Content -Encoding utf8NoBOM -LiteralPath (Join-Path $kit 'vscode\extensions.txt')
    Write-Ok "extensions.txt ($(@($ext).Count) extensions)"
} else {
    Write-Warning 'VS Code not found: extension list not updated.'
}

# ─────────────────────────── Windows Terminal ───────────────────────────
Write-Step 'Windows Terminal'
$terminalSettings = @(
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json"
    "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $terminalSettings) {
    Write-Warning 'Windows Terminal settings not found: windows-terminal\wa.json not updated.'
} else {
    $wt = Get-Content -Raw -LiteralPath $terminalSettings | ConvertFrom-Json
    $list = if ($wt.profiles -is [array]) { $wt.profiles } else { $wt.profiles.list }
    $pwsh = $list | Where-Object { $_.source -eq 'Windows.Terminal.PowershellCore' } | Select-Object -First 1
    $scheme = $wt.schemes | Where-Object { $_.name -eq $pwsh.colorScheme } | Select-Object -First 1
    $theme  = $wt.themes  | Where-Object { $_.name -eq $wt.theme } | Select-Object -First 1
    if (-not $pwsh -or -not $scheme -or -not $theme) {
        Write-Warning 'PowerShell 7 profile, color scheme or window theme not found: windows-terminal\wa.json not updated.'
    } else {
        # Profile settings kept in the kit (guid, name, source and hidden are specific to each PC)
        $profileSettings = [ordered]@{}
        foreach ($p in $pwsh.PSObject.Properties) {
            if ($p.Name -notin 'guid', 'name', 'source', 'hidden') { $profileSettings[$p.Name] = $p.Value }
        }
        [ordered]@{ scheme = $scheme; theme = $theme; profile = $profileSettings } | ConvertTo-Json -Depth 10 |
            Set-Content -Encoding utf8NoBOM -LiteralPath (Join-Path $kit 'windows-terminal\wa.json')
        Write-Ok "color scheme '$($scheme.name)', window theme '$($theme.name)', PowerShell profile"
    }
}

# ─────────────────────────── PowerShell profile ───────────────────────────
Write-Step 'PowerShell profile'
$profilePath = $PROFILE.CurrentUserCurrentHost
if (Test-Path -LiteralPath $profilePath) {
    Copy-Item -LiteralPath $profilePath -Destination (Join-Path $kit 'powershell\Microsoft.PowerShell_profile.ps1') -Force
    Write-Ok (Split-Path -Leaf $profilePath)
} else {
    Write-Warning "Profile not found: $profilePath"
}
# Modules of the kit (powershell\Modules\<name>): this PC's version of each one
$modulesDir = Join-Path (Split-Path -Parent $profilePath) 'Modules'
foreach ($m in Get-ChildItem (Join-Path $kit 'powershell\Modules') -Directory -ErrorAction SilentlyContinue) {
    $installed = Join-Path $modulesDir $m.Name
    if (-not (Test-Path -LiteralPath $installed)) { Write-Warning "Module not installed on this PC: $($m.Name)"; continue }
    Get-ChildItem -LiteralPath $installed -File | Where-Object Name -notlike '*.backup-*' |
        Copy-Item -Destination $m.FullName -Force
    Write-Ok "module $($m.Name)"
}

# ─────────────────────────── Summary ───────────────────────────
Write-Step 'What changed'
if (-not $git) {
    Write-Note 'no Git repository here: compare the files yourself.'
} else {
    $changes = git -C $kit status --porcelain
    if (-not $changes) {
        Write-Ok 'nothing: the kit was already up to date.'
    } else {
        git -C $kit -c core.quotePath=false status --short
        Write-Host ''
        Write-Note 'See the details:  git diff'
        Write-Note 'Send to GitHub:'
        Write-Host '      git add -A' -ForegroundColor Cyan
        Write-Host '      git commit -m "Update the kit"' -ForegroundColor Cyan
        Write-Host '      git push' -ForegroundColor Cyan
    }
}

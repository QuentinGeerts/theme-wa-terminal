#Requires -Version 7.2
<#
.SYNOPSIS
    Installs the "Wa" environment on this PC: fonts, VS Code settings and extensions,
    Windows Terminal and PowerShell profile.

.DESCRIPTION
    The Wa VS Code theme is not installed here: it has its own repository (theme-wa-vscode).
    Everything is installed for the current user only, no administrator rights needed.
    Every file that gets replaced is backed up next to it first (….backup-<date>).
    Run it from PowerShell 7:
        pwsh -ExecutionPolicy Bypass -File .\install.ps1

.PARAMETER SkipFonts         Do not install the fonts.
.PARAMETER SkipVSCode        Leave VS Code alone (no extensions, no settings).
.PARAMETER SkipExtensions    Copy the VS Code settings but do not install the extensions.
.PARAMETER WithSync          VS Code Settings Sync is on: leave the settings and extensions to it.
.PARAMETER SkipTerminal      Leave Windows Terminal alone.
.PARAMETER SkipProfile       Do not copy the PowerShell profile, its modules nor CompletionPredictor.
.PARAMETER VSCodeUserDir     VS Code settings folder (default: %APPDATA%\Code\User).
.PARAMETER TerminalSettings  Windows Terminal settings.json (detected automatically).
.PARAMETER ProfilePath       PowerShell profile file (default: $PROFILE).
#>
[CmdletBinding()]
param(
    [switch]$SkipFonts,
    [switch]$SkipVSCode,
    [switch]$SkipExtensions,
    [switch]$WithSync,
    [switch]$SkipTerminal,
    [switch]$SkipProfile,
    [string]$VSCodeUserDir = (Join-Path $env:APPDATA 'Code\User'),
    [string]$TerminalSettings,
    [string]$ProfilePath = $PROFILE.CurrentUserCurrentHost
)

$ErrorActionPreference = 'Stop'
$kit   = $PSScriptRoot
$stamp = Get-Date -Format 'yyyy-MM-dd-HHmmss'

function Write-Step([string]$Text) { Write-Host "`n▸ $Text" -ForegroundColor Magenta }
function Write-Ok([string]$Text)   { Write-Host "  ✓ $Text" -ForegroundColor Green }
function Write-Note([string]$Text) { Write-Host "  · $Text" -ForegroundColor DarkGray }

function Backup-File([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        $copy = "$Path.backup-$stamp"
        Copy-Item -LiteralPath $Path -Destination $copy
        Write-Note "previous version backed up: $copy"
    }
}

function Set-Property($Object, [string]$Name, $Value) {
    $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force
}

Write-Host '🌸 Installing the Wa environment' -ForegroundColor Magenta

# ─────────────────────────────── Fonts ───────────────────────────────
if (-not $SkipFonts) {
    Write-Step 'Fonts: IBM Plex Mono and JetBrains Mono (current user)'
    $fontsDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    $registry = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
    New-Item -ItemType Directory -Force $fontsDir | Out-Null
    if (-not (Test-Path $registry)) { New-Item -Path $registry -Force | Out-Null }
    Add-Type -AssemblyName PresentationCore

    $copied = 0; $present = 0
    foreach ($f in Get-ChildItem (Join-Path $kit 'fonts') -Recurse -Filter *.ttf) {
        $target = Join-Path $fontsDir $f.Name
        # A font in use by an app is locked: don't copy it again if it is identical.
        if ((Test-Path -LiteralPath $target) -and (Get-Item -LiteralPath $target).Length -eq $f.Length) {
            $present++
        } else {
            Copy-Item -LiteralPath $f.FullName -Destination $target -Force
            $copied++
        }
        $name = try {
            $g = [System.Windows.Media.GlyphTypeface]::new([Uri]$target)
            "$($g.Win32FamilyNames['en-US']) $($g.Win32FaceNames['en-US'])"
        } catch { $f.BaseName }
        New-ItemProperty -Path $registry -Name "$name (TrueType)" -Value $target -PropertyType String -Force | Out-Null
    }
    Write-Ok "$copied fonts installed, $present already present"
}

# ─────────────────────────────── VS Code ───────────────────────────────
if (-not $SkipVSCode) {
    Write-Step 'VS Code'
    if (-not $SkipExtensions -and -not $WithSync) {
        $code = Get-Command code -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
        if (-not $code) {
            $c = Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd'
            if (Test-Path $c) { $code = $c }
        }
        if (-not $code) {
            Write-Warning 'VS Code not found: install it, then run this script again for the extensions.'
        } else {
            $installed = @(& $code --list-extensions 2>$null)
            $wanted    = Get-Content (Join-Path $kit 'vscode\extensions.txt') |
                         ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }
            foreach ($e in $wanted) {
                if ($installed -contains $e) { Write-Note "$e (already installed)"; continue }
                & $code --install-extension $e 2>$null | Out-Null
                if ($LASTEXITCODE) { Write-Warning "Failed: $e" } else { Write-Ok $e }
            }
        }
    }
    if ($WithSync) {
        Write-Note 'settings and extensions: left to VS Code Settings Sync'
    } else {
        New-Item -ItemType Directory -Force $VSCodeUserDir | Out-Null
        $settings = Join-Path $VSCodeUserDir 'settings.json'
        Backup-File $settings
        Copy-Item -LiteralPath (Join-Path $kit 'vscode\settings.json') -Destination $settings -Force
        Write-Ok "settings copied: $settings"
        Write-Note 'they select the Wa Dark / Wa Light theme: install it from the theme-wa-vscode repository'
    }
}

# ─────────────────────────── Windows Terminal ──────────────────────────
if (-not $SkipTerminal) {
    Write-Step 'Windows Terminal'
    if (-not $TerminalSettings) {
        $TerminalSettings = @(
            "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
            "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json"
            "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
        ) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    }
    if (-not $TerminalSettings -or -not (Test-Path -LiteralPath $TerminalSettings)) {
        Write-Warning ('Windows Terminal settings not found. Open Windows Terminal once, close it, ' +
                       'then run:  pwsh -ExecutionPolicy Bypass -File .\install.ps1 -SkipFonts -SkipVSCode -SkipProfile')
    } else {
        $wa  = Get-Content -Raw (Join-Path $kit 'windows-terminal\wa.json') | ConvertFrom-Json
        $cfg = Get-Content -Raw -LiteralPath $TerminalSettings | ConvertFrom-Json
        Backup-File $TerminalSettings

        # "Wa" color scheme and window theme (replaced if they already exist)
        Set-Property $cfg 'schemes' @(@($cfg.schemes | Where-Object { $_ -and $_.name -ne $wa.scheme.name }) + $wa.scheme)
        Set-Property $cfg 'themes'  @(@($cfg.themes  | Where-Object { $_ -and $_.name -ne $wa.theme.name })  + $wa.theme)
        Set-Property $cfg 'theme' $wa.theme.name

        # PowerShell 7 profile
        if (-not $cfg.profiles) { Set-Property $cfg 'profiles' ([pscustomobject]@{ defaults = [pscustomobject]@{}; list = @() }) }
        $list = if ($cfg.profiles -is [array]) { $cfg.profiles } else { $cfg.profiles.list }
        $pwsh = $list | Where-Object { $_.source -eq 'Windows.Terminal.PowershellCore' } | Select-Object -First 1
        if (-not $pwsh) {
            $pwsh = [pscustomobject]@{
                guid = '{574e775e-4f2a-5b96-ac1e-a2962a402336}'; name = 'PowerShell'
                source = 'Windows.Terminal.PowershellCore'; hidden = $false
            }
            if ($cfg.profiles -is [array]) { Set-Property $cfg 'profiles' @($list + $pwsh) }
            else { Set-Property $cfg.profiles 'list' @(@($list) + $pwsh) }
            Write-Note 'PowerShell 7 profile added'
        }
        foreach ($p in $wa.profile.PSObject.Properties) { Set-Property $pwsh $p.Name $p.Value }
        Set-Property $cfg 'defaultProfile' $pwsh.guid

        $cfg | ConvertTo-Json -Depth 32 | Set-Content -LiteralPath $TerminalSettings -Encoding utf8NoBOM
        Write-Ok 'Wa color scheme, Wa window theme and PowerShell profile set (default profile)'
        Write-Note $TerminalSettings
    }
}

# ─────────────────────────── PowerShell profile ─────────────────────────
if (-not $SkipProfile) {
    Write-Step 'PowerShell profile (prompt, greeting, ls colors, claude completion)'
    New-Item -ItemType Directory -Force (Split-Path -Parent $ProfilePath) | Out-Null
    Backup-File $ProfilePath
    Copy-Item -LiteralPath (Join-Path $kit 'powershell\Microsoft.PowerShell_profile.ps1') -Destination $ProfilePath -Force
    Unblock-File -LiteralPath $ProfilePath
    Write-Ok "profile copied: $ProfilePath"

    # Modules loaded by the profile (ClaudeCompletion: Tab completion for the claude command)
    $modulesDir = Join-Path (Split-Path -Parent $ProfilePath) 'Modules'
    foreach ($m in Get-ChildItem (Join-Path $kit 'powershell\Modules') -Directory -ErrorAction SilentlyContinue) {
        $target = Join-Path $modulesDir $m.Name
        New-Item -ItemType Directory -Force $target | Out-Null
        foreach ($f in Get-ChildItem -LiteralPath $m.FullName -File) {
            $dest = Join-Path $target $f.Name
            if ((Test-Path -LiteralPath $dest) -and
                (Get-FileHash -LiteralPath $dest).Hash -eq (Get-FileHash -LiteralPath $f.FullName).Hash) { continue }
            Backup-File $dest
            Copy-Item -LiteralPath $f.FullName -Destination $dest -Force
            Unblock-File -LiteralPath $dest
        }
        Write-Ok "module $($m.Name): $target"
    }

    # CompletionPredictor (Microsoft, PowerShell Gallery): Tab completions in the suggestion list
    if (Get-Module CompletionPredictor -ListAvailable) {
        Write-Note 'CompletionPredictor (already installed)'
    } else {
        try {
            Install-Module CompletionPredictor -Repository PSGallery -Scope CurrentUser -Force -ErrorAction Stop
            Write-Ok 'CompletionPredictor (PowerShell Gallery)'
        } catch {
            Write-Warning "Could not install CompletionPredictor: suggestions will only come from history. ($($_.Exception.Message))"
        }
    }
}

Write-Host "`n🌸 Done. Fully close VS Code and Windows Terminal, then reopen them:" -ForegroundColor Magenta
Write-Host '   newly installed fonts only show up after a real restart.' -ForegroundColor Magenta

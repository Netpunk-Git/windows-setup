<#
  Windows Setup
  -------------
  Setzt meine Windows-Einstellungen auf einem laufenden System.
  Idempotent: kann nach jedem Funktionsupdate erneut laufen.

  Aufruf (PowerShell als Administrator, mit dem eigenen Konto):
    irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1 | iex

  Mit Optionen:
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1))) -SkipApps

  Optionen:
    -SkipSystem   keine systemweiten Einstellungen/Features
    -SkipApps     keine vorinstallierten Apps entfernen
    -SkipUser     keine Benutzereinstellungen

  Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
#>
param(
    [string]$Repo   = 'Netpunk-Git/windows-setup',
    [string]$Branch = 'main',
    [switch]$SkipSystem,
    [switch]$SkipApps,
    [switch]$SkipUser
)

$ErrorActionPreference = 'Stop'
$Version = '1.0.0'

function Step($m) { Write-Host ""; Write-Host "  [ $m ]" -ForegroundColor Green }
function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }

Write-Host ""
Write-Host "  WINDOWS SETUP v$Version" -ForegroundColor Green
Write-Host "  -----------------------" -ForegroundColor Green

# --- Adminrechte ------------------------------------------------------
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "  Bitte PowerShell mit dem eigenen Konto 'Als Administrator' starten." -ForegroundColor Red
    return
}

# --- Quelldateien -----------------------------------------------------
Step 'Dateien'
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'scripts\user.ps1'))) {
    $Src = $PSScriptRoot
    Say "Nutze lokale Dateien aus $Src"
} else {
    $tmp = Join-Path $env:TEMP "windows-setup-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Path $tmp | Out-Null
    $zip = Join-Path $tmp 'repo.zip'
    $url = "https://github.com/$Repo/archive/refs/heads/$Branch.zip"
    Say "Lade $url"
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
    Expand-Archive -Path $zip -DestinationPath $tmp -Force
    $Src = (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName
}

# Teilskripte als Scriptblock starten (unabhaengig von der ExecutionPolicy)
function Invoke-Part([string]$file) {
    $code = Get-Content -Path (Join-Path $Src "scripts\$file") -Raw
    $ErrorActionPreference = 'Continue'
    & ([scriptblock]::Create($code))
}

# --- Teile ausfuehren -------------------------------------------------
if (-not $SkipSystem) {
    Step 'System'
    Invoke-Part 'system.ps1'
    Say 'Widgets, KI (Recall, Copilot, Click to Do), Drucker-Ballast, Altlasten, PowerShell 2.0'
}
if (-not $SkipApps) {
    Step 'Apps'
    Invoke-Part 'apps.ps1'
    Say 'Vorinstallierte Apps bereinigt'
}
if (-not $SkipUser) {
    Step 'Benutzer'
    Invoke-Part 'user.ps1'
    Say 'Explorer, Startmenue, Taskleiste, Kontextmenue, Werbung, Tastatur'
}

Step 'Fertig'
Say 'Einige Features (PowerShell 2.0, Recall, Drucker) brauchen einen Neustart.'
Write-Host ""
Write-Host "  Einmalig von Hand:" -ForegroundColor Green
Write-Host "   Snipping Tool -> ... -> Einstellungen -> 'Screenshots automatisch speichern' aus" -ForegroundColor Green
Write-Host ""

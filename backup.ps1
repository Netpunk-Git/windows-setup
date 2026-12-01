<#
  Sichert die aktuellen Einstellungen von MSI Afterburner und FanControl.
  Aufruf (PowerShell als Administrator):
    irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/backup.ps1 | iex

  - Aus einem lokalen Klon gestartet: schreibt direkt nach configs\ im Repo.
  - Sonst: legt pc-configs.zip auf den Desktop. Die Datei an Claude
    schicken, dann landet sie im Repo.
  Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
#>

$ErrorActionPreference = 'Stop'
function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }
function Warn($m) { Write-Host "  ! $m" -ForegroundColor Yellow }

if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'configs'))) {
    $out = Join-Path $PSScriptRoot 'configs'
    $zip = $null
} else {
    $out = Join-Path $env:TEMP "pc-configs-$(Get-Date -Format yyyyMMdd-HHmmss)"
    $zip = Join-Path ([Environment]::GetFolderPath('Desktop')) 'pc-configs.zip'
}

# --- MSI Afterburner ----------------------------------------------------
$ab = "${env:ProgramFiles(x86)}\MSI Afterburner\Profiles"
if (Test-Path $ab) {
    $d = Join-Path $out 'afterburner'
    New-Item -ItemType Directory -Path $d -Force | Out-Null
    Copy-Item "$ab\*.cfg" $d -Force
    Say "Afterburner: $((Get-ChildItem $d).Count) Dateien"
} else { Warn 'MSI Afterburner nicht gefunden' }

# --- FanControl ---------------------------------------------------------
$fc = @("${env:ProgramFiles(x86)}\FanControl", "$env:ProgramFiles\FanControl") |
    Where-Object { Test-Path "$_\FanControl.exe" } | Select-Object -First 1
if ($fc) {
    $d = Join-Path $out 'fancontrol'
    New-Item -ItemType Directory -Path $d -Force | Out-Null
    foreach ($f in 'CACHE', 'userConfig.json') {
        if (Test-Path "$fc\Configurations\$f") { Copy-Item "$fc\Configurations\$f" $d -Force }
    }
    # Aktive Konfiguration laut CACHE mitnehmen (z.B. "Ben Flux Pro.json")
    $cache = Get-Content "$fc\Configurations\CACHE" -Raw | ConvertFrom-Json
    if ($cache.CurrentConfigFileName) {
        $folder = if ($cache.CustomConfigFolder) { $cache.CustomConfigFolder } else { "$fc\Configurations" }
        $active = Join-Path $folder $cache.CurrentConfigFileName
        if (Test-Path $active) { Copy-Item $active $d -Force; Say "FanControl aktiv: $($cache.CurrentConfigFileName)" }
        else { Warn "Aktive Konfiguration nicht gefunden: $active" }
    }
} else { Warn 'FanControl nicht gefunden' }

if ($zip) {
    Compress-Archive -Path "$out\*" -DestinationPath $zip -Force
    Say "Fertig: $zip"
} else {
    Say "Fertig: $out (jetzt committen und pushen)"
}

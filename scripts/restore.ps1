# =====================================================================
#  Teil 5: Einstellungen von MSI Afterburner und FanControl zurueckspielen
#  - Quelle: configs\afterburner und configs\fancontrol im Repo.
#  - Erwartet $Src (Repo-Ordner) aus install.ps1.
#  - Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
# =====================================================================

function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }
function Warn($m) { Write-Host "  ! $m" -ForegroundColor Yellow }

$cfg = Join-Path $Src 'configs'

# --- MSI Afterburner ----------------------------------------------------
$abDir = "${env:ProgramFiles(x86)}\MSI Afterburner"
if (Test-Path $abDir) {
    Get-Process MSIAfterburner -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2
    $dst = Join-Path $abDir 'Profiles'
    New-Item -ItemType Directory -Path $dst -Force | Out-Null
    Copy-Item -Path (Join-Path $cfg 'afterburner\*') -Destination $dst -Force
    Say 'Afterburner-Profile wiederhergestellt'
    Start-Process (Join-Path $abDir 'MSIAfterburner.exe')
} else {
    Warn 'MSI Afterburner nicht installiert - Profile uebersprungen'
}

# --- FanControl ---------------------------------------------------------
$fcExe = @(
    "${env:ProgramFiles(x86)}\FanControl\FanControl.exe",
    "$env:ProgramFiles\FanControl\FanControl.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($fcExe) {
    Get-Process FanControl -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2
    $fcDir  = Split-Path $fcExe
    $fcConf = Join-Path $fcDir 'Configurations'
    New-Item -ItemType Directory -Path $fcConf -Force | Out-Null

    # App-Einstellungen (CACHE) und Standardkonfiguration
    foreach ($f in 'CACHE', 'userConfig.json') {
        $p = Join-Path $cfg "fancontrol\$f"
        if (Test-Path $p) { Copy-Item $p $fcConf -Force }
    }

    # Eigene Konfigurationen (z.B. "Ben Flux Pro.json") in den Ordner,
    # den FanControl laut CACHE verwendet
    $cache = Get-Content (Join-Path $cfg 'fancontrol\CACHE') -Raw -ErrorAction SilentlyContinue | ConvertFrom-Json
    $target = if ($cache.CustomConfigFolder) { $cache.CustomConfigFolder } else { $fcConf }
    if ($target -like 'C:\Users\*\Documents*') {
        # Pfad auf den aktuellen Benutzer umbiegen und in CACHE eintragen,
        # damit FanControl die Konfiguration auch bei anderem Kontonamen findet
        $target = [Environment]::GetFolderPath('MyDocuments')
        $cache.CustomConfigFolder = $target
        $cache | ConvertTo-Json -Depth 10 | Set-Content -Path (Join-Path $fcConf 'CACHE') -Encoding UTF8
    }
    New-Item -ItemType Directory -Path $target -Force | Out-Null
    Get-ChildItem (Join-Path $cfg 'fancontrol') -Filter '*.json' |
        Where-Object Name -ne 'userConfig.json' |
        ForEach-Object { Copy-Item $_.FullName $target -Force; Say "FanControl-Konfiguration: $($_.Name)" }

    Say 'FanControl-Einstellungen wiederhergestellt'
    Start-Process $fcExe
} else {
    Warn 'FanControl nicht installiert - Konfiguration uebersprungen'
}

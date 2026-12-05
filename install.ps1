<#
  Windows Setup
  -------------
  Bringt einen frisch vom Stick installierten (oder laufenden) PC auf
  meinen Stand: Einstellungen, Software, Tool-Profile, Updates.
  Idempotent: kann beliebig oft laufen, z.B. nach jedem Neustart oder
  Funktionsupdate.

  Aufruf (PowerShell als Administrator, mit dem eigenen Konto):
    irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1 | iex

  Mit Optionen:
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1))) -SkipSoftware

  Optionen:
    -SkipSystem     keine systemweiten Einstellungen/Features
    -SkipApps       keine vorinstallierten Apps entfernen
    -SkipUser       keine Benutzereinstellungen
    -SkipSoftware   keine Standard-Software installieren
    -SkipRestore    Afterburner-/FanControl-Profile nicht zurueckspielen
    -SkipAutostart  Autostart von Discord, Steam & Co. nicht anfassen
    -SkipWallpaper  Wallpaper nicht setzen
    -SkipUpdates    keine Windows-/Treiber-/Programm-Updates
    -Only           nur bestimmte Teile, z.B. -Only wallpaper  oder  -Only software,updates
                    (system, apps, user, wallpaper, software, restore, autostart, updates)

  Protokoll: C:\ProgramData\windows-setup\setup.log
  Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
#>
param(
    [string]$Repo   = 'Netpunk-Git/windows-setup',
    [string]$Branch = 'main',
    [switch]$SkipSystem,
    [switch]$SkipApps,
    [switch]$SkipUser,
    [switch]$SkipSoftware,
    [switch]$SkipRestore,
    [switch]$SkipAutostart,
    [switch]$SkipWallpaper,
    [switch]$SkipUpdates,
    [string[]]$Only
)

$ErrorActionPreference = 'Stop'
$Version = '1.3.1'

function Step($m) { Write-Host ""; Write-Host "  [ $m ]" -ForegroundColor Green }
function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }

# --- Adminrechte ------------------------------------------------------
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "  Bitte PowerShell mit dem eigenen Konto 'Als Administrator' starten." -ForegroundColor Red
    return
}

$logDir = Join-Path $env:ProgramData 'windows-setup'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
Start-Transcript -Path (Join-Path $logDir 'setup.log') -Append | Out-Null

Write-Host ""
Write-Host "  WINDOWS SETUP v$Version" -ForegroundColor Green
Write-Host "  -----------------------" -ForegroundColor Green

try {
    # --- Quelldateien -------------------------------------------------
    Step 'Dateien'
    if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'scripts\user.ps1'))) {
        $Src = $PSScriptRoot
        Say "Nutze lokale Dateien aus $Src"
    } else {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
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
        try { & ([scriptblock]::Create($code)) }
        catch { Write-Host "  ! Fehler in $file - weiter mit dem naechsten Teil: $($_.Exception.Message)" -ForegroundColor Yellow }
    }

    # Soll ein Teil laufen? Mit -Only nur die genannten, sonst alle ausser -Skip...
    function Test-Part([string]$name, [bool]$skip) {
        if ($Only) { return ($Only -contains $name) }
        return (-not $skip)
    }

    # --- Teile --------------------------------------------------------
    if (Test-Part 'system' $SkipSystem) {
        Step 'System'
        Invoke-Part 'system.ps1'
        Say 'Widgets, KI, Drucker-Ballast, Altlasten, PowerShell 2.0, Treiber vom Stick'
    }
    if (Test-Part 'apps' $SkipApps) {
        Step 'Apps entfernen'
        Invoke-Part 'apps.ps1'
    }
    if (Test-Part 'user' $SkipUser) {
        Step 'Benutzer'
        Invoke-Part 'user.ps1'
        Say 'Explorer, Startmenue, Taskleiste, Kontextmenue, Werbung, Tastatur'
    }
    if (Test-Part 'wallpaper' $SkipWallpaper) {
        Step 'Wallpaper'
        Invoke-Part 'wallpaper.ps1'
    }
    if (Test-Part 'software' $SkipSoftware) {
        Step 'Software'
        Invoke-Part 'software.ps1'
    }
    if (Test-Part 'restore' $SkipRestore) {
        Step 'Profile'
        Invoke-Part 'restore.ps1'
    }
    if (Test-Part 'autostart' $SkipAutostart) {
        Step 'Autostart'
        Invoke-Part 'autostart.ps1'
        # Zusaetzlich bei jeder Anmeldung pruefen: Discord & Co. legen ihren
        # Autostart teils erst beim ersten Programmstart an.
        $local = Join-Path $logDir 'autostart.ps1'
        Copy-Item (Join-Path $Src 'scripts\autostart.ps1') $local -Force
        $act  = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$local`""
        $trg  = New-ScheduledTaskTrigger -AtLogOn -User $id.Name
        $prin = New-ScheduledTaskPrincipal -UserId $id.Name -LogonType Interactive -RunLevel Highest
        Register-ScheduledTask -TaskName 'windows-setup-autostart' -Action $act -Trigger $trg -Principal $prin -Force | Out-Null
        Say 'Discord, Steam, Battle.net, Spotify, Teams: kein Autostart (wird bei jeder Anmeldung geprueft)'
    }
    if (Test-Part 'updates' $SkipUpdates) {
        Step 'Updates'
        Invoke-Part 'updates.ps1'
    }

    Step 'Fertig'
    Say 'Neu starten und den Befehl danach nochmal ausfuehren, bis keine Updates mehr kommen.'
    Write-Host ""
    Write-Host "  Einmalig von Hand:" -ForegroundColor Green
    Write-Host "   - Snipping Tool -> ... -> Einstellungen -> 'Screenshots automatisch speichern' aus" -ForegroundColor Green
    Write-Host "   - Anmelden: Discord, Steam, Battle.net, Spotify, NVIDIA App, G HUB" -ForegroundColor Green
    Write-Host "   - Microsoft 365: Word oeffnen und mit dem Arbeitskonto anmelden" -ForegroundColor Green
    Write-Host "   - Afterburner und FanControl: 'Mit Windows starten' einmal pruefen" -ForegroundColor Green
    Write-Host ""
}
finally {
    Stop-Transcript | Out-Null
}

# =====================================================================
#  Teil 4: Standard-Software installieren
#  - Als Administrator ausfuehren. Bereits installierte Programme werden
#    uebersprungen (winget erkennt sie).
#  - Erwartet $Src (Repo-Ordner) aus install.ps1, fuer configs\office.
#  - Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
# =====================================================================

$Winget = [ordered]@{
    'Discord'                 = 'Discord.Discord'
    'Steam'                   = 'Valve.Steam'
    'Battle.net'              = 'Blizzard.BattleNet'
    'VLC'                     = 'VideoLAN.VLC'
    'MSI Center'              = 'MSI.MSICenter'
    'MSI Afterburner'         = 'Guru3D.Afterburner'
    'RivaTuner Statistics'    = 'Guru3D.RTSS'
    'FanControl'              = 'Rem0o.FanControl'
    'NVIDIA Broadcast'        = 'Nvidia.Broadcast'
    'Logitech G HUB (Maus)'   = 'Logitech.GHUB'
    'Logi Tune (Kamera)'      = 'Logitech.LogiTune'
    'Office Deployment Tool'  = 'Microsoft.OfficeDeploymentTool'
}

function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }
function Warn($m) { Write-Host "  ! $m" -ForegroundColor Yellow }

# --- winget bereit machen ----------------------------------------------
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Warn 'winget fehlt noch. Microsoft Store oeffnen, "App-Installer" aktualisieren und erneut starten.'
    return
}
winget source update | Out-Null

# --- Programme ueber winget ---------------------------------------------
foreach ($name in $Winget.Keys) {
    $id = $Winget[$name]
    $installed = winget list --id $id -e --accept-source-agreements 2>$null | Select-String -SimpleMatch $id
    if ($installed) { Say "$name ist schon da"; continue }
    Say "Installiere $name ..."
    winget install --id $id -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity | Out-Null
    if ($LASTEXITCODE -ne 0) { Warn "${name}: winget Code $LASTEXITCODE - bitte im Log pruefen" }
}

# --- Microsoft 365 ueber das Office Deployment Tool ---------------------
$odt = Join-Path $env:ProgramW6432 'OfficeDeploymentTool\setup.exe'
$officeInstalled = Test-Path 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration'
if ($officeInstalled) {
    Say 'Microsoft 365 ist schon da'
} elseif (Test-Path $odt) {
    Say 'Installiere Microsoft 365 (dauert einige Minuten) ...'
    $xml = Join-Path $Src 'configs\office\office.xml'
    Start-Process -FilePath $odt -ArgumentList "/configure `"$xml`"" -Wait
} else {
    Warn 'Office Deployment Tool nicht gefunden - Microsoft 365 uebersprungen.'
}

# --- NVIDIA App (nicht in winget) ---------------------------------------
# Direkter Download; die App aktualisiert sich danach selbst.
$nvAppUrl = 'https://us.download.nvidia.com/nvapp/client/11.0.6.383/NVIDIA_app_v11.0.6.383.exe'
$nvInstalled = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -like 'NVIDIA App*' -or $_.DisplayName -like 'NVIDIA app*' }
if ($nvInstalled) {
    Say 'NVIDIA App ist schon da'
} else {
    Say 'Installiere NVIDIA App ...'
    $exe = Join-Path $env:TEMP 'NVIDIA_app.exe'
    try {
        Invoke-WebRequest -Uri $nvAppUrl -OutFile $exe -UseBasicParsing
        Start-Process -FilePath $exe -ArgumentList '-s' -Wait
    } catch {
        Warn "NVIDIA App Download fehlgeschlagen. Manuell: https://www.nvidia.com/de-de/software/nvidia-app/"
    }
}

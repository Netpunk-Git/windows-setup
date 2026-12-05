# =====================================================================
#  Teil 2: Benutzereinstellungen (HKCU)
#  - Laeuft eigenstaendig: im Unattend-Generator als Skript beim ersten
#    Login des Benutzers, oder ueber install.ps1 (gleicher Benutzer).
#  - Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
# =====================================================================

function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'DWord')
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$exp = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'

# --- Desktop ------------------------------------------------------------
# Keine Desktopsymbole
Set-Reg $adv 'HideIcons' 1

# --- Startmenue ---------------------------------------------------------
# Keine zuletzt verwendeten Dateien, keine meistverwendeten Apps, keine Tipps
Set-Reg $adv 'Start_TrackDocs' 0
Set-Reg $adv 'Start_TrackProgs' 0
Set-Reg $adv 'Start_IrisRecommendations' 0
Set-Reg $adv 'Start_AccountNotifications' 0

# --- Explorer -----------------------------------------------------------
# Versteckte Dateien und Dateiendungen anzeigen, startet mit "Dieser PC"
Set-Reg $adv 'Hidden' 1
# Geschuetzte Systemdateien (desktop.ini, Thumbs.db) trotzdem ausblenden
Set-Reg $adv 'ShowSuperHidden' 0
Set-Reg $adv 'HideFileExt' 0
Set-Reg $adv 'LaunchTo' 1
Set-Reg $exp 'ShowRecent' 0
Set-Reg $exp 'ShowFrequent' 0

# Keine Gruppierung nach Datum im Downloads-Ordner, Detailansicht
$bag = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell\{885A186E-A440-4ADA-812B-DB871B942259}'
Set-Reg $bag 'FolderType' 'Downloads' 'String'
Set-Reg $bag 'GroupView' 0
Set-Reg $bag 'GroupByKey:FMTID' '{00000000-0000-0000-0000-000000000000}' 'String'
Set-Reg $bag 'GroupByKey:PID' 0
Set-Reg $bag 'Mode' 4

# Klassisches Rechtsklick-Menue (Windows 10 Stil)
New-Item -Path 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' -Value '' -Force | Out-Null

# --- Taskleiste ---------------------------------------------------------
# Links ausgerichtet, ohne Taskansicht und Copilot-Button, Suche als Symbol
Set-Reg $adv 'TaskbarAl' 0
Set-Reg $adv 'ShowTaskViewButton' 0
Set-Reg $adv 'ShowCopilotButton' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 1

# --- Suche und KI -------------------------------------------------------
# Keine Bing-Ergebnisse in der Startmenuesuche, Copilot aus
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
Get-AppxPackage -Name '*Microsoft.Copilot*' | Remove-AppxPackage -ErrorAction SilentlyContinue

# --- Werbung, Tipps, stille App-Installationen --------------------------
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
'SystemPaneSuggestionsEnabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled',
'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled', 'SilentInstalledAppsEnabled',
'SoftLandingEnabled' | ForEach-Object { Set-Reg $cdm $_ 0 }
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0

# --- Tastatur -----------------------------------------------------------
# NumLock an, Einrastfunktion (5x Shift) komplett aus
Set-Reg 'HKCU:\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String'
Set-Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String'

# --- Explorer neu starten, damit alles sofort greift --------------------
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue

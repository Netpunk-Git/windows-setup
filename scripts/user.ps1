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

# --- Akzentfarbe: Bernstein #FFB000 (passt zum Brave-Tab) ---------------
# Wird u.a. vom Windhawk-Theme "Matter" (Kalender/Benachrichtigungen) genutzt.
# Taskleiste/Start bleiben ungefaerbt (ColorPrevalence 0).
$accent = @{ R = 0xFF; G = 0xB0; B = 0x00 }
function Mix([int]$c, [int]$t, [double]$f) { [byte][math]::Round($c + ($t - $c) * $f) }
$shades = @(
    @(0.60, 255), @(0.40, 255), @(0.20, 255), @(0, 0),   # hell 3..1, Akzent
    @(0.20, 0), @(0.40, 0), @(0.60, 0), @(0.80, 0)         # dunkel 1..3, Reserve
)
$palette = New-Object byte[] 32
for ($i = 0; $i -lt 8; $i++) {
    $f = $shades[$i][0]; $t = $shades[$i][1]
    $palette[$i * 4]     = Mix $accent.R $t $f
    $palette[$i * 4 + 1] = Mix $accent.G $t $f
    $palette[$i * 4 + 2] = Mix $accent.B $t $f
    $palette[$i * 4 + 3] = 0
}
$abgr = [BitConverter]::ToInt32([byte[]]($accent.R, $accent.G, $accent.B, 0xFF), 0)
$argb = [BitConverter]::ToInt32([byte[]]($accent.B, $accent.G, $accent.R, 0xC4), 0)
$acc = "$exp\Accent"
Set-Reg $acc 'AccentPalette' $palette 'Binary'
Set-Reg $acc 'AccentColorMenu' $abgr
Set-Reg $acc 'StartColorMenu' $abgr
Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'AccentColor' $abgr
Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'ColorizationColor' $argb
Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'ColorizationAfterglow' $argb
Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'ColorPrevalence' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'ColorPrevalence' 0
Set-Reg 'HKCU:\Control Panel\Desktop' 'AutoColorization' 0

# --- Explorer neu starten, damit alles sofort greift --------------------
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue

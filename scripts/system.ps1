# =====================================================================
#  Teil 1: Systemweite Einstellungen (HKLM, Features, Treiber)
#  - Laeuft eigenstaendig: als SYSTEM im Unattend-Generator ("System"-Feld)
#    oder als Administrator ueber install.ps1.
#  - Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
# =====================================================================

function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'DWord')
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

# --- Startmenue / Taskleiste --------------------------------------------
# Widgets aus, "Zuletzt hinzugefuegte Apps" im Startmenue aus
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' 'HideRecentlyAddedApps' 1

# --- KI-Funktionen ------------------------------------------------------
# Recall, Click to Do und Copilot-App per Richtlinie
$ai = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'
Set-Reg $ai 'AllowRecallEnablement' 0
Set-Reg $ai 'DisableAIDataAnalysis' 1
Set-Reg $ai 'DisableClickToDo' 1
Set-Reg $ai 'RemoveMicrosoftCopilotApp' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1

# KI in Paint und Notepad
$paint = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Paint'
'DisableCocreator', 'DisableGenerativeFill', 'DisableImageCreator' | ForEach-Object { Set-Reg $paint $_ 1 }
Set-Reg 'HKLM:\SOFTWARE\Policies\WindowsNotepad' 'DisableAIFeatures' 1

# Copilot-Seitenleiste in Edge
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'HubsSidebarEnabled' 0

# Copilot gar nicht erst fuer Benutzer bereitstellen, Recall-Feature entfernen
Get-AppxProvisionedPackage -Online | Where-Object DisplayName -like '*Copilot*' |
    Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null
Disable-WindowsOptionalFeature -Online -FeatureName 'Recall' -NoRestart -ErrorAction SilentlyContinue | Out-Null

# --- Tastatur am Anmeldebildschirm --------------------------------------
# NumLock beim Anmelden an (PIN/Kennwort ueber den Ziffernblock)
Set-Reg 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String'

# --- Drucker-Ballast ----------------------------------------------------
# Fax und Scan, Druckverwaltung, XPS-Drucker und -Viewer, Internetdruck
'Print.Fax.Scan', 'Print.Management.Console', 'XPS.Viewer' | ForEach-Object {
    Get-WindowsCapability -Online -Name "$_*" | Where-Object State -eq 'Installed' |
        Remove-WindowsCapability -Online -ErrorAction SilentlyContinue | Out-Null
}
'Printing-XPSServices-Features', 'Printing-Foundation-InternetPrinting-Client' | ForEach-Object {
    Disable-WindowsOptionalFeature -Online -FeatureName $_ -NoRestart -ErrorAction SilentlyContinue | Out-Null
}

# Netzwerkgeraete wie Drucker nicht automatisch einrichten
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\NcdAutoSetup\Private' 'AutoSetup' 0

# Druckwarteschlange bleibt an (sonst geht "Als PDF drucken" nicht).
# Komplett abschalten: Raute entfernen. Rueckgaengig: Set-Service Spooler -StartupType Automatic; Start-Service Spooler
# Set-Service -Name 'Spooler' -StartupType Disabled

# --- Weitere ungenutzte Windows-Features --------------------------------
# Arbeitsordner, Remotedifferenzialkomprimierung, PowerShell 2.0 (Sicherheitsrisiko)
'WorkFolders-Client', 'MSRDC-Infrastructure', 'MicrosoftWindowsPowerShellV2Root', 'MicrosoftWindowsPowerShellV2' | ForEach-Object {
    Disable-WindowsOptionalFeature -Online -FeatureName $_ -NoRestart -ErrorAction SilentlyContinue | Out-Null
}

# Zusaetzliche Hintergrundbilder und Altlasten (fehlen sie schon, passiert nichts)
'Microsoft.Wallpapers.Extended', 'App.StepsRecorder', 'MathRecognizer', 'Microsoft.Windows.PowerShell.ISE',
'Microsoft.Windows.WordPad', 'Browser.InternetExplorer', 'Media.WindowsMediaPlayer' | ForEach-Object {
    Get-WindowsCapability -Online -Name "$_*" | Where-Object State -eq 'Installed' |
        Remove-WindowsCapability -Online -ErrorAction SilentlyContinue | Out-Null
}

# --- Treiber vom Installationsstick -------------------------------------
# Liegt ein Ordner C:\Drivers vor ($OEM$\$1\Drivers auf dem Stick), alles installieren
if (Test-Path 'C:\Drivers') {
    pnputil.exe /add-driver 'C:\Drivers\*.inf' /subdirs /install | Out-Null
}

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

# Windows-Features und -Capabilities nur anfassen, wenn es sie auf diesem
# Windows gibt. Neuere Versionen haben z.B. PowerShell 2.0 gar nicht mehr,
# und die DISM-Befehle brechen bei unbekannten Namen sonst hart ab.
$script:Features = @{}
try { Get-WindowsOptionalFeature -Online | ForEach-Object { $script:Features[$_.FeatureName] = [string]$_.State } } catch { }
function Disable-Feature([string]$name) {
    if ($script:Features[$name] -eq 'Enabled') {
        try { Disable-WindowsOptionalFeature -Online -FeatureName $name -NoRestart -ErrorAction Stop | Out-Null }
        catch { Write-Host "  ! Feature $name konnte nicht abgeschaltet werden" -ForegroundColor Yellow }
    }
}
$script:Caps = @()
try { $script:Caps = @(Get-WindowsCapability -Online | Where-Object State -eq 'Installed') } catch { }
function Remove-Cap([string]$prefix) {
    foreach ($c in ($script:Caps | Where-Object { $_.Name -like "$prefix*" })) {
        try { Remove-WindowsCapability -Online -Name $c.Name -ErrorAction Stop | Out-Null }
        catch { Write-Host "  ! Capability $($c.Name) konnte nicht entfernt werden" -ForegroundColor Yellow }
    }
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
Disable-Feature 'Recall'

# --- Tastatur am Anmeldebildschirm --------------------------------------
# NumLock beim Anmelden an (PIN/Kennwort ueber den Ziffernblock)
Set-Reg 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String'

# --- Drucker-Ballast ----------------------------------------------------
# Fax und Scan, Druckverwaltung, XPS-Drucker und -Viewer, Internetdruck
'Print.Fax.Scan', 'Print.Management.Console', 'XPS.Viewer' | ForEach-Object { Remove-Cap $_ }
'Printing-XPSServices-Features', 'Printing-Foundation-InternetPrinting-Client' | ForEach-Object { Disable-Feature $_ }

# Netzwerkgeraete wie Drucker nicht automatisch einrichten
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\NcdAutoSetup\Private' 'AutoSetup' 0

# Druckwarteschlange bleibt an (sonst geht "Als PDF drucken" nicht).
# Komplett abschalten: Raute entfernen. Rueckgaengig: Set-Service Spooler -StartupType Automatic; Start-Service Spooler
# Set-Service -Name 'Spooler' -StartupType Disabled

# --- Weitere ungenutzte Windows-Features --------------------------------
# Arbeitsordner, Remotedifferenzialkomprimierung, PowerShell 2.0 (Sicherheitsrisiko)
'WorkFolders-Client', 'MSRDC-Infrastructure', 'MicrosoftWindowsPowerShellV2Root', 'MicrosoftWindowsPowerShellV2' | ForEach-Object { Disable-Feature $_ }

# Zusaetzliche Hintergrundbilder und Altlasten (fehlen sie schon, passiert nichts)
'Microsoft.Wallpapers.Extended', 'App.StepsRecorder', 'MathRecognizer', 'Microsoft.Windows.PowerShell.ISE',
'Microsoft.Windows.WordPad', 'Browser.InternetExplorer', 'Media.WindowsMediaPlayer' | ForEach-Object { Remove-Cap $_ }

# --- Treiber vom Installationsstick -------------------------------------
# Liegt ein Ordner C:\Drivers vor ($OEM$\$1\Drivers auf dem Stick), alles installieren
if (Test-Path 'C:\Drivers') {
    pnputil.exe /add-driver 'C:\Drivers\*.inf' /subdirs /install | Out-Null
}

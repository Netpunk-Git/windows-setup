# =====================================================================
#  Teil 3: Vorinstallierte Apps entfernen (fuer ein bereits laufendes
#  Windows). Bei einer Neuinstallation erledigt das der Unattend-
#  Generator ueber seine Haekchen, dieses Skript wird dann nicht gebraucht.
#  - Als Administrator ausfuehren.
#  - Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
#
#  BEHALTEN (nicht in der Liste): Microsoft Store, Terminal, Rechner,
#  Notepad, Paint, Fotos, Snipping Tool, Xbox/Game Bar, Kamera, Uhr,
#  OneNote, To Do, Quick Assist.
# =====================================================================

$Remove = @(
    'Clipchamp.Clipchamp'                       # Clipchamp
    'Microsoft.BingNews'                        # News
    'Microsoft.BingWeather'                     # Wetter
    'Microsoft.BingSearch'                      # Bing Search
    'Microsoft.Copilot'                         # Copilot
    'Microsoft.549981C3F5F10'                   # Cortana
    'Microsoft.Windows.DevHome'                 # Dev Home
    'MicrosoftCorporationII.MicrosoftFamily'    # Family
    'Microsoft.WindowsFeedbackHub'              # Feedback Hub
    'Microsoft.GetHelp'                         # Hilfe anfordern
    'Microsoft.Getstarted'                      # Tipps
    'Microsoft.WindowsMaps'                     # Karten
    'Microsoft.MixedReality.Portal'             # Mixed Reality
    'Microsoft.Microsoft3DViewer'               # 3D Viewer
    'Microsoft.MSPaint'                         # Paint 3D (nicht das normale Paint)
    'Microsoft.ZuneVideo'                       # Filme & TV
    'Microsoft.MicrosoftOfficeHub'              # Office-Werbe-App
    'Microsoft.People'                          # Kontakte
    'Microsoft.PowerAutomateDesktop'            # Power Automate
    'Microsoft.SkypeApp'                        # Skype
    'Microsoft.MicrosoftSolitaireCollection'    # Solitaire
    'MicrosoftTeams'                            # Teams (privat)
    'Microsoft.WindowsSoundRecorder'            # Sprachrekorder
    'Microsoft.Wallet'                          # Wallet
    'microsoft.windowscommunicationsapps'       # Mail und Kalender (abgekuendigt)
    'Microsoft.YourPhone'                       # Smartphone-Link
    'Microsoft.OutlookForWindows'               # Outlook (neu) - wird nicht gebraucht
)

foreach ($name in $Remove) {
    $pkgs = Get-AppxPackage -AllUsers -Name $name -ErrorAction SilentlyContinue
    if ($pkgs) {
        $pkgs | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
        Write-Host "  > entfernt: $name" -ForegroundColor Green
    }
    Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $name |
        Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null
}

# OneDrive deinstallieren (keine Umleitung von Desktop/Dokumente in die Cloud)
if (Get-Command winget -ErrorAction SilentlyContinue) {
    winget uninstall --id Microsoft.OneDrive -e --silent --accept-source-agreements 2>$null | Out-Null
}

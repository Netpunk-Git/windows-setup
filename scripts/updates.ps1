# =====================================================================
#  Teil 6: Alles auf den neuesten Stand bringen
#  - Windows Update inkl. Treiber (ueber Microsoft Update)
#  - Store-Apps
#  - alle winget-Programme
#  Als Administrator ausfuehren. Nach einem Neustart einfach nochmal
#  laufen lassen, bis nichts mehr kommt.
#  Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
# =====================================================================

function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }
function Warn($m) { Write-Host "  ! $m" -ForegroundColor Yellow }

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# --- winget-Programme ---------------------------------------------------
if (Get-Command winget -ErrorAction SilentlyContinue) {
    Say 'Aktualisiere Programme (winget) ...'
    winget upgrade --all --silent --accept-package-agreements --accept-source-agreements --disable-interactivity | Out-Null
}

# --- Store-Apps ---------------------------------------------------------
try {
    Say 'Stosse Store-Updates an ...'
    Get-CimInstance -Namespace 'root\cimv2\mdm\dmmap' -ClassName 'MDM_EnterpriseModernAppManagement_AppManagement01' |
        Invoke-CimMethod -MethodName UpdateScanMethod | Out-Null
} catch { Warn 'Store-Updates konnten nicht angestossen werden' }

# --- Windows Update inkl. Treiber ---------------------------------------
try {
    if (-not (Get-Module -ListAvailable PSWindowsUpdate)) {
        Say 'Installiere Modul PSWindowsUpdate ...'
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
        Install-Module PSWindowsUpdate -Force -Scope AllUsers -AllowClobber | Out-Null
    }
    Import-Module PSWindowsUpdate
    Say 'Suche Windows- und Treiber-Updates (kann dauern) ...'
    Install-WindowsUpdate -MicrosoftUpdate -AcceptAll -IgnoreReboot -Verbose:$false |
        Select-Object KB, Size, Title | Format-Table -AutoSize | Out-String | Write-Host
    if (Get-WURebootStatus -Silent) { Warn 'Neustart noetig - danach install.ps1 nochmal ausfuehren.' }
} catch {
    Warn "Windows Update fehlgeschlagen: $($_.Exception.Message)"
    Warn 'Alternativ: Einstellungen > Windows Update > Nach Updates suchen'
}

# =====================================================================
#  Teil: Durchgehendes Wallpaper ueber alle Monitore
#  - Motiv: "Earth at Night" (Black Marble 2016), Stadtlichter der Erde
#    aus Satellitendaten, 13500 x 6750 px. Gemeinfrei, Credit: NASA Earth
#    Observatory / Joshua Stevens, Suomi NPP VIIRS, Miguel Roman (NASA GSFC).
#  - Gleicht unterschiedliche Pixeldichten aus: Das Bild wird nach der
#    echten (physischen) Breite der Monitore aufgeteilt und jede Haelfte
#    fuer ihren Monitor passend skaliert. So laeuft das Motiv ohne Sprung
#    ueber die Kante, auch wenn ein 5K- neben einem 1440p-Monitor steht.
#  - Liest die Monitoranordnung aus Windows (Einstellungen > Anzeige).
#    Nach Aenderung der Anordnung einfach erneut ausfuehren.
#  - Laeuft ueber install.ps1 als Administrator mit dem eigenen Konto.
#  - Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
# =====================================================================

# --- Einstellungen ------------------------------------------------------
$SourceUrl = 'https://assets.science.nasa.gov/content/dam/science/esd/eo/images/imagerecords/144000/144898/BlackMarble_2016_3km.jpg'

# Bildschirmdiagonale in Zoll je Aufloesung (fuer die physische Breite)
$MonitorInches = @{
    '5120x2880' = 27
    '2560x1440' = 27
}
$DefaultInches = 27

# Abstand zwischen den sichtbaren Bildflaechen (Rahmen beider Monitore) in mm.
# 0 = Bild laeuft rechnerisch direkt weiter. Bei dicken Rahmen z.B. 15.
$BezelGapMm = 0

# Vertikale Lage des Ausschnitts im Motiv: 0 = oben, 0.5 = Mitte, 1 = unten
# 0.25 = etwa 67 Grad Nord bis 34 Grad Sued (ohne Arktis und Antarktis)
$VerticalFocus = 0.25

# Weltkarte horizontal verschieben (0..1 der Bildbreite). Das Bild beginnt dann
# an dieser Stelle und laeuft am rechten Rand weiter. 0.9444 = Start bei 160 Grad
# Ost: links Amerika, rechts Europa, Afrika, Asien und Australien. Die Monitorkante
# liegt bei 20 Grad West im Atlantik statt mitten in Europa. 0 = keine Verschiebung.
$WrapStartFraction = 0.9444

# --- Pfade --------------------------------------------------------------
function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }
function Warn($m) { Write-Host "  ! $m" -ForegroundColor Yellow }

$cacheDir = Join-Path $env:ProgramData 'windows-setup\wallpaper'
$outDir   = Join-Path $env:LOCALAPPDATA 'windows-setup'
New-Item -ItemType Directory -Path $cacheDir, $outDir -Force | Out-Null
$source = Join-Path $cacheDir ([IO.Path]::GetFileName(([Uri]$SourceUrl).AbsolutePath))
$output = Join-Path $outDir 'wallpaper-span.png'

# --- Quellbild laden (einmalig, ca. 48 MB) ------------------------------
if (-not (Test-Path $source) -or (Get-Item $source).Length -lt 1MB) {
    Say 'Lade Motiv von der NASA ...'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $old = $ProgressPreference; $ProgressPreference = 'SilentlyContinue'
    try { Invoke-WebRequest -Uri $SourceUrl -OutFile $source -UseBasicParsing }
    finally { $ProgressPreference = $old }
}

# --- Monitore in echten Pixeln auslesen ----------------------------------
if (-not ('WsMon' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class WsMon {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct MONITORINFOEX {
        public int cbSize; public RECT rcMonitor; public RECT rcWork; public uint dwFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string szDevice;
    }
    public delegate bool MonitorEnumProc(IntPtr hMon, IntPtr hdc, ref RECT r, IntPtr data);
    [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr ctx);
    [DllImport("user32.dll")] public static extern bool EnumDisplayMonitors(IntPtr hdc, IntPtr clip, MonitorEnumProc proc, IntPtr data);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool GetMonitorInfo(IntPtr hMon, ref MONITORINFOEX mi);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool SystemParametersInfo(uint action, uint param, string value, uint flags);
    public static List<int[]> GetMonitors() {
        IntPtr old = SetThreadDpiAwarenessContext(new IntPtr(-4)); // Per-Monitor-V2: echte Pixel
        var list = new List<int[]>();
        EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, delegate(IntPtr h, IntPtr d, ref RECT r, IntPtr p) {
            var mi = new MONITORINFOEX();
            mi.cbSize = Marshal.SizeOf(typeof(MONITORINFOEX));
            GetMonitorInfo(h, ref mi);
            list.Add(new int[] { mi.rcMonitor.Left, mi.rcMonitor.Top,
                                 mi.rcMonitor.Right - mi.rcMonitor.Left, mi.rcMonitor.Bottom - mi.rcMonitor.Top });
            return true;
        }, IntPtr.Zero);
        SetThreadDpiAwarenessContext(old);
        return list;
    }
}
'@
}
Add-Type -AssemblyName System.Drawing

$mons = [WsMon]::GetMonitors() | ForEach-Object {
    $key = "$($_[2])x$($_[3])"
    $inch = if ($MonitorInches.ContainsKey($key)) { $MonitorInches[$key] } else { Warn "Unbekannte Aufloesung $key - nehme $DefaultInches Zoll an"; $DefaultInches }
    $diagPx = [Math]::Sqrt([double]$_[2] * $_[2] + [double]$_[3] * $_[3])
    [pscustomobject]@{
        Left = $_[0]; Top = $_[1]; W = $_[2]; H = $_[3]; Key = $key
        PhysW = $inch * $_[2] / $diagPx       # Breite in Zoll
        PhysH = $inch * $_[3] / $diagPx       # Hoehe in Zoll
    }
} | Sort-Object Left

foreach ($m in $mons) { Say ("Monitor {0} bei x={1}, {2:N1} x {3:N1} Zoll" -f $m.Key, $m.Left, $m.PhysW, $m.PhysH) }

# --- Physische Anordnung: nebeneinander, vertikal mittig -----------------
$gap = $BezelGapMm / 25.4
$x = 0.0
foreach ($m in $mons) { $m | Add-Member -NotePropertyName PhysX -NotePropertyValue $x; $x += $m.PhysW + $gap }
$physW = $x - $gap
$physH = ($mons | Measure-Object PhysH -Maximum).Maximum
foreach ($m in $mons) { $m | Add-Member -NotePropertyName PhysY -NotePropertyValue (($physH - $m.PhysH) / 2) }

# --- Ausschnitt im Quellbild ---------------------------------------------
$src = [System.Drawing.Image]::FromFile($source)
if ($WrapStartFraction -gt 0) {
    # Bild ringfoermig verschieben: [Start..Ende] + [0..Start]
    $x0 = [int]($src.Width * $WrapStartFraction)
    $shifted = New-Object System.Drawing.Bitmap $src.Width, $src.Height
    $gs = [System.Drawing.Graphics]::FromImage($shifted)
    $gs.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, ($src.Width - $x0), $src.Height), $x0, 0, ($src.Width - $x0), $src.Height, [System.Drawing.GraphicsUnit]::Pixel)
    $gs.DrawImage($src, (New-Object System.Drawing.Rectangle ($src.Width - $x0), 0, $x0, $src.Height), 0, 0, $x0, $src.Height, [System.Drawing.GraphicsUnit]::Pixel)
    $gs.Dispose(); $src.Dispose(); $src = $shifted
}
try {
    $aspect = $physW / $physH
    if ($src.Width / $src.Height -gt $aspect) {
        $cropH = $src.Height; $cropW = $cropH * $aspect
        $cropX = ($src.Width - $cropW) / 2; $cropY = 0
    } else {
        $cropW = $src.Width; $cropH = $cropW / $aspect
        $cropX = 0; $cropY = ($src.Height - $cropH) * $VerticalFocus
    }
    $scale = $cropW / $physW   # Quellpixel pro Zoll

    # Zielbild = umschliessendes Rechteck aller Monitore (Modus "Strecken ueber Bildschirme")
    $minL = ($mons | Measure-Object Left -Minimum).Minimum
    $minT = ($mons | Measure-Object Top  -Minimum).Minimum
    $maxR = ($mons | ForEach-Object { $_.Left + $_.W } | Measure-Object -Maximum).Maximum
    $maxB = ($mons | ForEach-Object { $_.Top  + $_.H } | Measure-Object -Maximum).Maximum
    $canvas = New-Object System.Drawing.Bitmap ([int]($maxR - $minL)), ([int]($maxB - $minT))
    $g = [System.Drawing.Graphics]::FromImage($canvas)
    try {
        $g.Clear([System.Drawing.Color]::Black)
        $g.InterpolationMode  = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.PixelOffsetMode    = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
        $attr = New-Object System.Drawing.Imaging.ImageAttributes
        $attr.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)   # keine hellen Raender

        foreach ($m in $mons) {
            $dest = New-Object System.Drawing.Rectangle ([int]($m.Left - $minL)), ([int]($m.Top - $minT)), $m.W, $m.H
            $sx = [float]($cropX + $m.PhysX * $scale)
            $sy = [float]($cropY + $m.PhysY * $scale)
            $sw = [float]($m.PhysW * $scale)
            $sh = [float]($m.PhysH * $scale)
            $g.DrawImage($src, $dest, $sx, $sy, $sw, $sh, [System.Drawing.GraphicsUnit]::Pixel, $attr)
            if ($sw -lt $m.W) { Warn ("{0}: Motiv wird leicht hochskaliert ({1:N0} statt {2} px breit)" -f $m.Key, $sw, $m.W) }
        }
    } finally { $g.Dispose() }
    $canvas.Save($output, [System.Drawing.Imaging.ImageFormat]::Png)
    $canvas.Dispose()
} finally { $src.Dispose() }

# --- Als Wallpaper setzen ("Strecken ueber Bildschirme") -----------------
$desk = 'HKCU:\Control Panel\Desktop'
Set-ItemProperty -Path $desk -Name WallpaperStyle -Value '22'
Set-ItemProperty -Path $desk -Name TileWallpaper -Value '0'
New-ItemProperty -Path $desk -Name JPEGImportQuality -Value 100 -PropertyType DWord -Force | Out-Null
[void][WsMon]::SystemParametersInfo(20, 0, $output, 3)   # SPI_SETDESKWALLPAPER, speichern + melden
Say "Wallpaper gesetzt: $output"

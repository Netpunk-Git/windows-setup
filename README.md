# windows-setup

Mein PC als Code: Windows-Einstellungen, Standard-Software, Profile für Afterburner und FanControl, Updates. Schlank, ohne KI-Ballast und Werbung, aber ohne an Systemkomponenten herumzuschrauben, die Updates kaputt machen.

## How-to: PC neu aufsetzen

Annahme: Hardware und Softwarekatalog sind unverändert. Genau diese Schritte, in dieser Reihenfolge. Die Einstellungen für Afterburner und FanControl kommen aus dem Repo (Stand: 1. Dezember 2026).

**Windows installieren**

1. Installationsstick einstecken, PC neu starten, mit **F11** ins Bootmenü und den **UEFI**-Eintrag des Sticks wählen.
2. Bei der Partitionierung nur die Partitionen der **WD SN8100 (8 TB)** löschen und Windows dort installieren. Die zweite Platte nicht anfassen.
3. Setup durchlaufen lassen und mit dem lokalen Konto anmelden.

**Einrichten**

4. LAN-Kabel einstecken (Internet muss da sein).
5. PowerShell mit dem eigenen Konto über **Als Administrator ausführen** öffnen:
   ```powershell
   irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1 | iex
   ```
6. Neu starten.
7. Schritt 5 wiederholen und danach neu starten, bis am Ende **keine** gelbe Meldung „Neustart noetig“ mehr erscheint.
8. PowerShell als Administrator öffnen und Brave einrichten:
    ```powershell
    irm https://raw.githubusercontent.com/Netpunk-Git/brave-setup/main/install.ps1 | iex
    ```
9. In Brave `brave://settings/braveSync/setup` öffnen, **Ich habe einen Sync-Code** wählen und den Code aus 1Password eingeben. Erst Sync, dann das Theme: Beim Anmelden setzt Brave die Darstellung zurück.
10. `brave://extensions` öffnen, **Entwicklermodus** einschalten, **Entpackte Erweiterung laden** und nacheinander wählen:
    - `%LOCALAPPDATA%\BraveSetup\extensions\theme-terminal`
    - `%LOCALAPPDATA%\BraveSetup\extensions\google-newtab`
11. `brave://settings/appearance` → **Abgerundete Ecken in Hauptelementen anzeigen** einschalten.

**Einmalig von Hand**

12. **MSI Afterburner** öffnen → Einstellungen → Haken bei **Mit Windows starten** einmal entfernen und wieder setzen → OK.
13. **FanControl** öffnen → PawnIO-Abfrage bestätigen → Einstellungen → **Start with Windows** einschalten.
14. **Snipping Tool** öffnen → ⋯ → Einstellungen → **Screenshots automatisch speichern** aus.
15. **Windhawk** öffnen → **Explore** → nach **Taskbar Split** suchen → **Install**. Danach liegen laufende Apps links und angeheftete rechts in der Taskleiste.
16. Einstellungen → Apps → **Standard-Apps**: Brave als Browser und für PDF festlegen.
17. Anmelden: **Word** und **Teams** mit dem Arbeitskonto, dazu Discord, Steam, Battle.net, Spotify, NVIDIA App und G HUB.
18. Das Übergangskennwort aus dem Stick ändern (Einstellungen → Konten → Anmeldeoptionen) und die Kopien der Antwortdatei löschen: in PowerShell als Administrator `Remove-Item C:\Windows\Panther\unattend*.xml -Force`.

**Abschluss**

19. Neu starten und prüfen: Afterburner und FanControl laufen unten rechts im Infobereich, Discord, Steam, Battle.net, Spotify und Teams starten **nicht** mit.

## Neuinstallation: Stick + ein Befehl (Details)

1. Windows vom Stick installieren (offizielle ISO + `autounattend.xml` vom Oktober). Der Stick kümmert sich um Konto, App-Auswahl und Treiber.
2. Nach dem ersten Login: Internet verbinden, PowerShell mit dem **eigenen Konto** über **Als Administrator ausführen** öffnen und starten:

   ```powershell
   irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1 | iex
   ```

3. Neu starten und den Befehl **nochmal** ausführen. Windows Update liefert nach einem Neustart oft weitere Updates nach. Wiederholen, bis nichts mehr kommt.
4. Danach Brave: `irm https://raw.githubusercontent.com/Netpunk-Git/brave-setup/main/install.ps1 | iex`

Der Stick muss nie neu gebaut werden: Alles, was sich seit Oktober geändert hat, kommt aus dem Repo.

### Was der Befehl in welcher Reihenfolge macht

| Teil | Skript | Was |
|---|---|---|
| System | `scripts/system.ps1` | Richtlinien, KI aus, Drucker-Ballast und Altlasten weg, Treiber vom Stick |
| Apps | `scripts/apps.ps1` | Vorinstallierte Apps und OneDrive entfernen |
| Benutzer | `scripts/user.ps1` | Explorer, Startmenü, Taskleiste, Kontextmenü, Tastatur |
| Wallpaper | `scripts/wallpaper.ps1` | Durchgehendes Wallpaper über beide Monitore |
| Software | `scripts/software.ps1` | Standard-Software installieren (siehe unten) |
| Profile | `scripts/restore.ps1` | Afterburner- und FanControl-Einstellungen zurückspielen |
| Autostart | `scripts/autostart.ps1` | Discord, Steam, Battle.net, Spotify, Teams aus dem Autostart |
| Updates | `scripts/updates.ps1` | Windows Update inkl. Treiber, Store-Apps, alle Programme |

Einzelne Teile überspringen, z.B. nur Updates ohne Software:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1))) -SkipSoftware -SkipRestore
```

Optionen: `-SkipSystem`, `-SkipApps`, `-SkipUser`, `-SkipWallpaper`, `-SkipSoftware`, `-SkipRestore`, `-SkipAutostart`, `-SkipUpdates`. Mit `-Only` laufen nur die genannten Teile, z.B. `-Only wallpaper`. Protokoll: `C:\ProgramData\windows-setup\setup.log`.

## Standard-Software

| Programm | Quelle |
|---|---|
| Discord, Steam, Battle.net, VLC, 7-Zip, JDownloader 2 | winget |
| Windhawk (Mods für Windows, z.B. geteilte Taskleiste) | winget `RamenSoftware.Windhawk` |
| Spotify | winget, als normaler Benutzer (der Installer verweigert Adminrechte) |
| MSI Center (Monitoring) | winget `MSI.MSICenter` |
| MSI Afterburner + RivaTuner Statistics Server | winget |
| FanControl | winget `Rem0o.FanControl` |
| NVIDIA Broadcast | winget |
| NVIDIA App | Direktdownload von NVIDIA (nicht in winget), aktualisiert sich danach selbst |
| Logitech G HUB (Maus) | winget |
| Logi Tune (Kamera) | winget |
| Microsoft 365: nur Word und Excel | Office Deployment Tool mit `configs/office/office.xml` |
| Microsoft Teams (Arbeit) | winget `Microsoft.Teams` |

Liste anpassen: `$Winget` in `scripts/software.ps1`.

**Microsoft 365:** `office.xml` installiert die Variante für die Arbeitslizenz (E3/E5, `O365ProPlusRetail`), 64 Bit, Deutsch, **nur Word und Excel**. Ausgeschlossen: Outlook (klassisch und neu), PowerPoint, Access, Publisher, OneNote, OneDrive, Skype. Eine App zurückholen: die passende `ExcludeApp`-Zeile in `office.xml` löschen und den Befehl erneut ausführen. Anmelden mit dem Arbeitskonto. Bei einem Lizenzwechsel die Product ID in der Datei anpassen, sonst lässt sich Office nicht aktivieren.

## Kein Autostart

Discord, Steam, Battle.net, Spotify und Teams starten nicht mit Windows, sondern nur, wenn du sie aufrufst. `scripts/autostart.ps1` deaktiviert ihre Autostart-Einträge so wie der Task-Manager. Weil manche Programme den Eintrag erst beim ersten Start anlegen, läuft das Skript zusätzlich bei jeder Anmeldung (geplante Aufgabe `windows-setup-autostart`). Liste anpassen: `$Patterns` in `scripts/autostart.ps1`. Afterburner und FanControl bleiben im Autostart.

## Wallpaper

Ein Motiv durchgehend über beide Monitore: „Earth at Night“ (Black Marble 2016), die Stadtlichter der Erde aus Satellitendaten, 13500 × 6750 px. Gemeinfrei, Credit: NASA Earth Observatory. Links Amerika, rechts Europa, Afrika, Asien und Australien, die Monitorkante liegt im Atlantik. Das Skript lädt das Original einmalig von der NASA (ca. 8 MB).

Der 5K- und der 1440p-Monitor sind beide 27 Zoll groß, haben aber unterschiedlich viele Pixel. Damit das Motiv ohne Sprung über die Kante läuft, teilt `scripts/wallpaper.ps1` das Bild nach der echten Breite der Monitore auf und skaliert jede Hälfte für ihren Monitor. Die Anordnung liest es aus den Windows-Anzeigeeinstellungen.

Nur das Wallpaper neu setzen (z.B. nach Änderung der Monitoranordnung), PowerShell mit dem eigenen Konto als Administrator:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1))) -Only wallpaper
```

Anpassen in `scripts/wallpaper.ps1`: Diagonalen je Auflösung (`$MonitorInches`), Rahmenabstand (`$BezelGapMm`), Bildausschnitt oben/unten (`$VerticalFocus`), Verschiebung der Weltkarte (`$WrapStartFraction`).

## Profile von Afterburner und FanControl

Die Einstellungen liegen in `configs/`:

- `configs/afterburner/`: komplette `Profiles`-Ordner (Kurven, Übertaktung, OSD). Afterburner ordnet die Datei über die Geräte-ID der Grafikkarte zu. Gilt also für genau diese RTX 5090.
- `configs/fancontrol/`: `CACHE` (App-Einstellungen), `userConfig.json` und die aktive Konfiguration (z.B. `Ben Flux Pro.json`). Die aktive Konfiguration wird in den Dokumente-Ordner gelegt, weil FanControl sie dort sucht.

**Neu sichern**, aber nur wenn du in Afterburner oder FanControl etwas an Kurven oder Profilen geändert hast, und zwar direkt danach, nicht erst vor dem Neuaufsetzen (PowerShell als Administrator):

```powershell
irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/backup.ps1 | iex
```

Das legt `pc-configs.zip` auf den Desktop. Die Datei an Claude schicken, dann kommt sie ins Repo.

**Achtung beim Mainboard- oder GPU-Tausch:** Die FanControl-Sensoren und die Afterburner-Datei hängen an der Hardware. Nach einem Tausch neu einrichten und neu sichern.

## Auf einem laufenden Windows

Derselbe Befehl, er ist idempotent. Bereits installierte Programme werden übersprungen, Einstellungen einfach erneut gesetzt.

### Optional: Skripte direkt in den Stick einbauen

Im [Unattend-Generator von schneegans.de](https://schneegans.de/windows/unattend-generator/) ganz unten bei den eigenen Skripten:

| Feld im Generator | Inhalt |
|---|---|
| Skripte im Systemkontext (während der Installation) | `scripts/system.ps1` |
| Skripte beim ersten Login des Benutzers (UserOnce) | `scripts/user.ps1` |

Die Apps entfernt der Generator über seine eigenen Häkchen, `scripts/apps.ps1` wird dort nicht gebraucht. Treiber für den Stick kommen nach `$OEM$\$1\Drivers`, dann „Use a distribution share / configuration set“ anhaken. `system.ps1` installiert sie per `pnputil`, wenn `C:\Drivers` existiert.

## Was eingestellt wird

**System (`scripts/system.ps1`)**
- Widgets aus, „Zuletzt hinzugefügte Apps“ im Startmenü aus
- KI aus: Recall, Click to Do, Copilot (Richtlinie und App), KI in Paint und Notepad, Copilot-Seitenleiste in Edge
- NumLock am Anmeldebildschirm an
- Drucker-Ballast weg: Fax und Scan, Druckverwaltung, XPS, Internetdruck, keine automatische Einrichtung von Netzwerkdruckern. Die Druckwarteschlange bleibt an (für „Als PDF drucken“).
- Ungenutzte Features weg: Arbeitsordner, Remotedifferenzialkomprimierung, PowerShell 2.0, zusätzliche Hintergrundbilder, Schrittaufzeichnung, Math Input Panel, PowerShell ISE, WordPad, Internet Explorer, klassischer Media Player
- Treiber aus `C:\Drivers` installieren, falls vorhanden

**Apps (`scripts/apps.ps1`)**
- Entfernt: Clipchamp, News, Wetter, Bing Search, Copilot, Outlook (neu), Cortana, Dev Home, Family, Feedback Hub, Hilfe, Tipps, Karten, Mixed Reality, 3D Viewer, Paint 3D, Filme & TV, Office-Hub, Kontakte, Power Automate, Skype, Solitaire, Teams (privat), Sprachrekorder, Wallet, Mail und Kalender, Smartphone-Link, OneDrive
- Behalten: Store, Terminal, Rechner, Notepad, Paint, Fotos, Snipping Tool, Xbox und Game Bar, Kamera, Uhr, OneNote, To Do, Quick Assist

**Benutzer (`scripts/user.ps1`)**
- Keine Desktopsymbole
- Startmenü ohne zuletzt verwendete Dateien und Apps, ohne Tipps und Kontohinweise
- Explorer: versteckte Dateien und Dateiendungen sichtbar, startet mit „Dieser PC“, kein Schnellzugriff-Verlauf, keine Datumsgruppierung im Downloads-Ordner
- Klassisches Rechtsklick-Menü
- Taskleiste links, ohne Taskansicht und Copilot-Button, Suche als Symbol
- Keine Bing-Vorschläge in der Suche
- Keine Werbung, Tipps und still nachinstallierten Apps
- NumLock an, Einrastfunktion (5× Shift) aus

## Einmalig von Hand

- **Anmelden:** Discord, Steam, Battle.net, Spotify, NVIDIA App, G HUB, Microsoft 365 mit dem Arbeitskonto.
- **Autostart prüfen:** Afterburner und FanControl legen ihren Autostart erst an, wenn man ihn in der App einmal einschaltet. Nach dem ersten Start kurz prüfen.
- **Screenshots nicht automatisch speichern:** Snipping Tool öffnen → ⋯ → Einstellungen → „Screenshots automatisch speichern“ aus. Dafür gibt es keine Richtlinie und keinen dokumentierten Registry-Wert, die Einstellung liegt in der App selbst. Danach landen Screenshots mit Druck oder Win+Shift+S nur noch in der Zwischenablage. Ausnahme: Win+Druck speichert immer, das ist fest in Windows eingebaut.

## Bewusst nicht drin

- **Standard-Apps** (Browser, PDF): Windows schützt die Zuordnung mit einem Hash, das muss man einmal von Hand klicken.
- **Dienste abschalten, geplante Aufgaben löschen, Defender anfassen:** bringt auf aktueller Hardware keinen messbaren Gewinn, macht aber Updates kaputt.

## Rückgängig machen

- Klassisches Kontextmenü: Schlüssel `HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}` löschen und den Explorer neu starten.
- Richtlinien: die jeweiligen Werte unter `HKLM\SOFTWARE\Policies\...` löschen.

Die `.ps1`-Dateien bleiben bewusst ohne Umlaute, damit Windows PowerShell 5.1 sie korrekt liest.

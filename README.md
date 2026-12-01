# windows-setup

Meine Windows-11-Einstellungen als Code: schlank, ohne KI-Ballast, ohne Werbung, aber ohne an Systemkomponenten herumzuschrauben, die Updates kaputt machen.

## Auf einem laufenden Windows

PowerShell mit dem **eigenen Konto** über **Als Administrator ausführen** öffnen:

```powershell
irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1 | iex
```

Nach großen Funktionsupdates einfach erneut ausführen, das Skript ist idempotent. Einzelne Teile lassen sich überspringen:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Netpunk-Git/windows-setup/main/install.ps1))) -SkipApps
```

Optionen: `-SkipSystem`, `-SkipApps`, `-SkipUser`.

## Bei einer Neuinstallation

Empfohlener Ablauf:

1. Mit dem Stick (offizielle ISO + `autounattend.xml`) Windows installieren. Der Stick kümmert sich um Konto, App-Auswahl und Treiber.
2. Nach dem ersten Login PowerShell als Administrator öffnen und den Einzeiler von oben ausführen.
3. Neu starten.

So kommt die Konfiguration immer aus der aktuellen Version im Repo, und der Stick muss nicht neu gebaut werden, wenn sich hier etwas ändert.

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
- Entfernt: Clipchamp, News, Wetter, Bing Search, Copilot, Cortana, Dev Home, Family, Feedback Hub, Hilfe, Tipps, Karten, Mixed Reality, 3D Viewer, Paint 3D, Filme & TV, Office-Hub, Kontakte, Power Automate, Skype, Solitaire, Teams (privat), Sprachrekorder, Wallet, Mail und Kalender, Smartphone-Link, OneDrive
- Behalten: Store, Terminal, Rechner, Notepad, Paint, Fotos, Snipping Tool, Xbox und Game Bar, Kamera, Uhr, Outlook (neu), OneNote, To Do, Quick Assist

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

- **Screenshots nicht automatisch speichern:** Snipping Tool öffnen → ⋯ → Einstellungen → „Screenshots automatisch speichern“ aus. Dafür gibt es keine Richtlinie und keinen dokumentierten Registry-Wert, die Einstellung liegt in der App selbst. Danach landen Screenshots mit Druck oder Win+Shift+S nur noch in der Zwischenablage. Ausnahme: Win+Druck speichert immer, das ist fest in Windows eingebaut.

## Bewusst nicht drin

- **Standard-Apps** (Browser, PDF): Windows schützt die Zuordnung mit einem Hash, das muss man einmal von Hand klicken.
- **Dienste abschalten, geplante Aufgaben löschen, Defender anfassen:** bringt auf aktueller Hardware keinen messbaren Gewinn, macht aber Updates kaputt.

## Rückgängig machen

- Klassisches Kontextmenü: Schlüssel `HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}` löschen und den Explorer neu starten.
- Richtlinien: die jeweiligen Werte unter `HKLM\SOFTWARE\Policies\...` löschen.

Die `.ps1`-Dateien bleiben bewusst ohne Umlaute, damit Windows PowerShell 5.1 sie korrekt liest.

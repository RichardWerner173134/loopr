# Tooling

Stand: 23.12.2026, Windows 11.

## Beim Aufsetzen installiert

| Was | Wo | Größe |
|---|---|---|
| Flutter 3.50.4 mit Dart 3.14.4 | `%USERPROFILE%\develop\flutter` | 3,1 GB |
| Android NDK 28.2.13676358 | `%LOCALAPPDATA%\Android\Sdk\ndk` | 2,2 GB |
| Android-Plattformen 35 und 36 | `%LOCALAPPDATA%\Android\Sdk\platforms` | 0,3 GB |
| CMake 3.22.1 | `%LOCALAPPDATA%\Android\Sdk\cmake` | 44 MB |
| Maestro 2.14.0 (UI-Tests) | `%USERPROFILE%\develop\maestro` | 0,4 GB |
| Dart-Pakete | `%LOCALAPPDATA%\Pub\Cache` | 0,8 GB |
| Gradle-Cache, evtl. teils schon vorher da | `%USERPROFILE%\.gradle` | 6,7 GB |
| Build-Dateien, nicht in Git | `build`, `.dart_tool` im Projekt | 2,5 GB |

NDK, Plattformen und CMake hat der erste Android-Build selbst nachinstalliert.

## Schon vorher vorhanden

- Android Studio, Android SDK mit Plattform 37, Emulator `Medium_Phone_API_37.0`
- ADB (Platform-Tools 37.0.1). Der Emulator meldet diese Version als veraltet; Update in Android Studio unter SDK Manager, SDK Tools.
- JDK 21, von Flutter für Android-Builds benutzt

## Einstellungen

- Flutter: JDK 21 und Android-SDK-Pfad fest eingestellt, Nutzungsstatistik aus (`flutter config`)
- Flutter steht nicht im `PATH`, `dev.ps1` findet es selbst
- Git, nur in diesem Repo: Name, E-Mail, Signieren aus, Remote `origin`

## MCP-Server für Claude Code

Ein MCP-Server gibt Claude zusätzliche Werkzeuge. Claude Code startet ihn beim Öffnen des Projekts als eigenen Prozess auf diesem PC und beendet ihn mit der Sitzung. Ein neu eingetragener Server steht erst nach einem Neustart von Claude Code bereit.

| | `flutter` | `maestro` |
|---|---|---|
| Programm | `dart.exe mcp-server`, Teil von Flutter | `maestro.bat mcp` |
| Liegt in | `%USERPROFILE%\develop\flutter` | `%USERPROFILE%\develop\maestro` |
| Sieht | das Innere der laufenden App | den Bildschirm, auch andere Apps |
| Wichtigste Werkzeuge | `hot_reload`, `hot_restart`, `widget_inspector`, `get_runtime_errors`, `analyze_files`, `lsp`, `pub` | `run`, `inspect_screen`, `take_screenshot`, `list_devices`, `open_maestro_viewer` |
| Braucht | eine im Debug-Modus laufende App | Emulator oder Handy |

- Eingetragen in `%USERPROFILE%\.claude.json`, nur für dieses Projekt und nicht im Repo
- Anzeigen: `claude mcp list`, in der Sitzung `/mcp`
- Entfernen: `claude mcp remove <name> -s local`
- Die `cloud`-Werkzeuge von Maestro laden die App zu einem fremden Dienst hoch. Sie werden hier nicht benutzt.

Maestro geht auch ohne MCP: `.\dev.ps1 ui` startet die Abläufe aus `.maestro/`. Sie legen ein YouTube-Testvideo in der Bibliothek an, deshalb laufen sie nur im Emulator.

## Hintergrundprozesse

Nichts startet mit Windows. Nach einem Build laufen weiter:

| Prozess | Wofür | RAM, einmal gemessen |
|---|---|---|
| `java.exe` (Gradle) | baut die Android-App | 2,7 GB |
| `java.exe` (Kotlin) | übersetzt Kotlin-Code | 0,8 GB |
| `adb.exe` | Verbindung zu Handy und Emulator | 17 MB |

## Optional

VS-Code-Erweiterung „Flutter“ (`Dart-Code.flutter`), noch nicht installiert: Geräteauswahl, Start mit `F5`, Haltepunkte, einzelne Tests.

## Wichtigste Pakete der App

| Paket | Wofür |
|---|---|
| `media_kit` | lokale Audio- und Videodateien |
| `webview_flutter` | YouTube-Player |
| `drift` | Datenbank (SQLite) |
| `flutter_riverpod` | Zustand und Abhängigkeiten |
| `material_ui` | Oberfläche |

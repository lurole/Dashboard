# RunCoach — KI-Laufcoach App

Eine iOS App die deine Strava-Laufdaten mit Claude AI kombiniert um dir ein persönliches Coaching-Erlebnis zu bieten.

## Features

- **Dashboard** — Sync deiner Strava-Läufe, Wochenstatistiken
- **KI-Analyse** — Claude analysiert jeden Lauf und gibt personalisiertes Feedback
- **Trainingsplan** — Personalisierter Wochenplan basierend auf deinen Läufen und Zielen
- **Coach-Chat** — Freies Gespräch mit deinem KI-Coach (Training, Ernährung, Regeneration)

---

## Setup (einmalig)

### Schritt 1 — Xcode Project generieren

Du brauchst **xcodegen** (einmalige Installation):

```bash
# Homebrew installieren falls noch nicht vorhanden
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# xcodegen installieren
brew install xcodegen

# Im Repo-Ordner: Xcode-Projekt generieren
cd /pfad/zum/RunCoach-Repo
xcodegen generate
```

Danach öffnest du **RunCoach.xcodeproj** in Xcode.

---

### Schritt 2 — Strava App einrichten

1. Gehe zu [strava.com/settings/api](https://www.strava.com/settings/api)
2. Erstelle eine neue App (falls noch keine vorhanden)
3. Wichtige Felder:
   - **Application Name**: RunCoach (oder beliebig)
   - **Authorization Callback Domain**: `localhost`
4. Notiere dir **Client ID** und **Client Secret**

5. Öffne `RunCoach/Config.swift` und trage deine Client ID ein:
```swift
static let stravaClientID = "12345"  // <-- deine Client ID
```

---

### Schritt 3 — Claude API Key holen

1. Gehe zu [console.anthropic.com](https://console.anthropic.com)
2. Erstelle einen Account (kostenlose Credits inklusive)
3. Unter **API Keys**: neuen Key erstellen
4. Den Key gibst du beim **ersten App-Start** ein — er wird sicher im Keychain gespeichert

---

### Schritt 4 — App starten

1. In Xcode: **RunCoach.xcodeproj** öffnen
2. Simulator oder eigenes iPhone auswählen (iPhone 15 Simulator empfohlen)
3. ▶ Play drücken
4. Beim ersten Start: Strava verbinden + Claude API Key eingeben

---

## Projektstruktur

```
RunCoach/
├── RunCoachApp.swift          # App-Einstiegspunkt
├── Config.swift               # Strava Client ID eintragen
│
├── Models/                    # Datenmodelle (SwiftData)
│   ├── Activity.swift         # Laufaktivität
│   ├── TrainingPlan.swift     # Wochenplan
│   ├── ChatMessage.swift      # Chat-Nachrichten
│   └── UserProfile.swift      # Nutzerprofil & Ziele
│
├── Services/                  # API-Kommunikation
│   ├── KeychainService.swift  # Sichere Token-Speicherung
│   ├── StravaAuthService.swift # Strava OAuth 2.0
│   ├── StravaAPIService.swift  # Strava REST API
│   └── ClaudeService.swift    # Claude AI API
│
├── ViewModels/                # Logik (MVVM)
│   ├── AppViewModel.swift     # Globaler Zustand
│   ├── DashboardViewModel.swift
│   ├── AnalysisViewModel.swift
│   ├── PlanViewModel.swift
│   └── ChatViewModel.swift
│
└── Views/                     # UI (SwiftUI)
    ├── ContentView.swift
    ├── OnboardingView.swift
    ├── Dashboard/
    ├── Analysis/
    ├── Plan/
    ├── Chat/
    └── Settings/
```

---

## Tech Stack

| Technologie | Verwendung |
|-------------|-----------|
| SwiftUI     | UI Framework |
| SwiftData   | Lokale Datenbank |
| iOS 17+     | Minimum iOS Version |
| Strava API v3 | Laufdaten |
| Claude API  | KI-Coach (claude-sonnet-4-6) |
| ASWebAuthenticationSession | Strava OAuth |
| Keychain    | Sichere Datenspeicherung |

---

## Häufige Fragen

**Q: Die App zeigt "Kein Claude API Key" an**
A: Einstellungen öffnen (Zahnrad-Icon im Dashboard) → Claude API Key eintragen

**Q: Strava-Verbindung schlägt fehl**
A: Stelle sicher dass in `Config.swift` die richtige Client ID steht und bei Strava `localhost` als Callback Domain eingetragen ist

**Q: Wie viel kostet die Claude API?**
A: Anthropic bietet kostenlose Credits für neue Accounts. claude-sonnet-4-6 kostet ca. $0.003 pro Anfrage — bei normaler Nutzung entstehen minimale Kosten.

---

## Sicherheit

- API Keys und Tokens werden **ausschließlich im iOS Keychain** gespeichert
- Kein Backend-Server — alle Daten bleiben auf deinem Gerät
- Strava-Daten werden nur lokal gespeichert
- Der `.gitignore` verhindert das versehentliche Committen von Secrets

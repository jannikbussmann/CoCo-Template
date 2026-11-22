# CoCo AI – Start-Template für Studierende

Dieser Ordner ist das Template für den **CoCo AI Coding Assistant des GWDG**.
Ein Setup, drei Clients:

| Client | Was du bekommst | Setup-Aufwand |
|---|---|---|
| **Terminal** (OpenCode) | Agentischer Coding-Assistent, läuft mit SAIA-Modellen | automatisch via `setup.sh` / `setup.ps1` |
| **VS Code** | OpenCode-Extension **und** SAIA-Modelle im Copilot-Chat | 0 – 2 Minuten |
| **Cursor** | OpenCode-Extension (wie VS Code) | 0 – 2 Minuten |

Alle Aufrufe laufen über den **SAIA**-Service – die Modelle laufen auf dem
HPC-Cluster des GWDG, deine Code-Snippets und Prompts bleiben somit auf dem Campus.

> **Freiwillig, auf eigene Verantwortung.** Dieses Setup ist ein optionales Angebot,
> keine Pflicht für den Kurs — wer nicht installieren möchte, nutzt KI weiterhin ganz
> normal im Browser-Chat, das bleibt jederzeit möglich. Die Software wird wie jede
> Open-Source-Software ohne Gewährleistung bereitgestellt, siehe [LICENSE](LICENSE).
> Quellcode ist komplett einsehbar — bei Unsicherheit gern vorher selbst durchlesen
> oder in der Praktikumssitzung fragen.

## Voraussetzungen

1. Ein Computer mit **macOS** oder **Windows**
2. **Homebrew** (macOS) – unter Windows kümmert sich `setup.ps1` selbst um einen Paketmanager
3. Einen **SAIA API Key**

### Schritt 1: SAIA API Key beantragen

1. Gehe auf die [KISSKI LLM Service Seite](https://kisski.gwdg.de/en/leistungen/2-02-llm-service)
2. Klicke auf **„Book"** und fülle das Formular aus
3. Verwende **dieselbe E-Mail-Adresse** wie bei deinem Academic-Cloud-Konto
4. Du bekommst den Key per E-Mail – **teile ihn niemals mit anderen!**

### Schritt 2: Paketmanager installieren (falls noch nicht vorhanden)

**macOS:**

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Danach die angezeigten „Next steps" von Homebrew ausführen (PATH), **neues Terminal** öffnen.

**Windows:**

Nichts zu tun – **winget** ist auf Windows 10 (ab Version 2004) und Windows 11 bereits
vorinstalliert. `setup.ps1` installiert Node.js darüber automatisch (Fallback auf
Chocolatey bzw. Scoop, falls winget fehlt oder scheitert – z. B. auf gesperrten
Uni-Rechnern ohne Adminrechte, wo Scoop ohne Admin funktioniert).

Falls winget wirklich fehlt (sehr altes Windows 10): [App Installer im Microsoft
Store](https://apps.microsoft.com/detail/9nblggh4nns1) nachinstallieren.

### Schritt 3: Setup ausführen

**macOS:**

```bash
chmod +x setup.sh   # nur nötig, falls das x-Bit beim Kopieren/Entpacken verloren ging
./setup.sh
```

**Windows (PowerShell):**

```powershell
.\setup.ps1
```

Falls PowerShell das Skript blockiert ("Ausführen von Skripten deaktiviert"), siehe
Troubleshooting unten – **nicht** die ExecutionPolicy dauerhaft auf `Unrestricted` setzen.

> **Hinweis:** `setup.ps1`/`uninstall.ps1` wurden bisher nur per Code-Review geprüft,
> nicht auf einem echten Windows-Rechner getestet. Falls etwas nicht wie beschrieben
> funktioniert: bitte melden, damit es gefixt werden kann.

Das Skript macht alles Weitere für dich:

1. installiert **Node.js** und **OpenCode**, falls fehlen
2. fragt deinen **SAIA API Key einmalig** ab und speichert ihn **nur als Umgebungsvariable**
   (Shell-Profil bzw. Windows-User-Umgebungsvariable) – keine Datei im Projektordner, die
   du versehentlich mit committen könntest
3. **validiert den Key** gegen die SAIA-API
4. legt eine globale OpenCode-Konfiguration an, damit SAIA in **jeden Projekt** funktioniert

Am Ende sagt dir das Skript, dass du OpenCode jetzt selbst mit `opencode` starten kannst.

> **Bevor du loslegst:** OpenCode kann im **Build-Modus** Dateien ändern und Befehle in
> deinem Terminal ausführen. Der **Plan-Modus** liest nur und schlägt vor, ändert aber
> nichts. Starte im Zweifel im Plan-Modus (`Tab` wechselt) und lies dir an, was der Agent
> vorschlägt, bevor du in den Build-Modus wechselst. In diesem Template ist zusätzlich
> fest eingestellt (`opencode.json`, `"permission"`), dass OpenCode auch im Build-Modus
> vor jeder einzelnen Datei-Änderung und jedem Terminal-Befehl noch einmal nachfragt —
> keine Überraschungen, auch nicht im "darf"-Modus.

> Linux ohne Homebrew? Dort Node.js + `npm install -g opencode-ai` manuell
> installieren, den Key als Umgebungsvariable setzen
> (`export SAIA_API_KEY=...` in `~/.bashrc`) und `opencode` im Projektordner starten.

## OpenCode im Terminal nutzen

Wenn du `opencode` gestartet hast, gutes zu wissen:

| Eingabe | Wirkung |
|---|---|
| `Tab` / `Shift+Tab` | Wechsel zwischen **Plan**-Modus (liest nur) und **Build**-Modus (darf Änderungen machen) |
| `/models` | Zwischen den SAIA-Modellen wechseln |
| `@dateiname` | Datei als Kontext zur Frage hinzufügen |
| `/help` | Liste aller Befehle |

**Erste Aufgaben zum Ausprobieren:**

1. Projekt erklären lassen: *„Erkläre mir, was dieses Projekt macht"*
2. Kleine Aufgabe: *„Erstelle eine README.md für dieses Projekt"*
3. Bei größeren Aufgaben: erst im **Plan-Modus** einen Plan anfertigen lassen,
   dann in den Build-Modus wechseln und abnicken

## In VS Code nutzen

Öffne den Ordner (oder ein beliebiges Projekt) in VS Code – dann stehen dir
**drei** KI-Optionen zur Verfügung, kombinierbar über den Modell-Picker im Chat.

### Option A: OpenCode-Extension (empfohlen, SAIA)

Führe `opencode` einmal im **integrierten Terminal** von VS Code aus
(`Strg+` `). Die OpenCode-Extension **installiert sich von selbst** –
gleiche `opencode.json`, gleicher Key, kein Extra-Setup.

Manuell: Erweiterungen (`Strg+Shift+X`) → **„OpenCode"** suchen → installieren → Fenster neu laden.

Nützlich: `Strg+Esc` öffnet OpenCode in der Split-View, `Strg+Shift+Esc` startet eine neue Session.

### Option B: SAIA-Modelle im Copilot-Chat (ohne Abo, ohne GitHub-Konto)

VS Code kann jeden OpenAI-kompatiblen Endpoint als BYOK-Modell verbinden
(„Custom Endpoint") – SAIA eingeschlossen.

1. Im Chat-Feld: Modell-Picker (Zahnrad) → **Manage Language Models**
   (oder Command Palette: `Chat: Manage Language Models`)
2. **Add Models** → **Custom Endpoint**
3. Gruppenname: `SAIA`
4. Display Name + API Key: dein SAIA Key
5. API Type: **Chat Completions**
6. VS Code öffnet die Datei `chatLanguageModels.json` – dort die Modelle eintragen:

```json
[
  {
    "name": "SAIA",
    "vendor": "customendpoint",
    "apiKey": "<DEIN_SAIA_API_KEY>",
    "apiType": "chat-completions",
    "models": [
      {
        "id": "qwen3-coder-next",
        "name": "Qwen3 Coder Next (SAIA)",
        "url": "https://chat-ai.academiccloud.de/v1/chat/completions",
        "toolCalling": true,
        "maxInputTokens": 245760,
        "maxOutputTokens": 16384
      },
      {
        "id": "devstral-2-123b-instruct-2512",
        "name": "Devstral 2 123B (SAIA)",
        "url": "https://chat-ai.academiccloud.de/v1/chat/completions",
        "toolCalling": true,
        "maxInputTokens": 245760,
        "maxOutputTokens": 16384
      }
    ]
  }
]
```

7. Speichern, VS Code neu starten → im Chat-Modell-Picker die **SAIA**-Modelle auswählen

> **Achtung:** Dein Key steht in `chatLanguageModels.json` im Klartext. Falls du bei
> VS Code mit Settings Sync angemeldet bist, prüfe, dass diese Datei nicht mit
> synchronisiert wird – sonst nutze lieber Option A (OpenCode-Extension).

### Option C: GitHub Copilot via Education (kostenlos)

Studierende mit Uni-E-Mail-Adresse erhalten **GitHub Copilot Pro kostenlos**:

1. GitHub-Konto mit deiner **Uni-E-Mail-Adresse** (falls nicht vorhanden)
2. Verifizierung als Studierende:r über [GitHub Education](https://education.github.com)
3. Copilot Pro ist dann kostenlos verfügbar – aktivieren unter `github.com/copilot`
4. In VS Code bei GitHub anmelden → Copilot verfügbar (Chat, Agent, Inline-Vervollständigung)
   mit kommerziellen Modellen (Claude, GPT, Gemini, …)

> **Wichtig (Datenschutz):** Bei Individual-Plänen (Free/Pro) darf GitHub
> Prompts und Code-Snippets **zum Training verwenden, sofern du nicht
> optierst**: [github.com/settings/copilot/features](https://github.com/settings/copilot/features).
> Bei SAIA (Option A/B) bleiben die Daten auf der GWDG-Infrastruktur.

## In Cursor nutzen

1. [Cursor](https://cursor.com/download) herunterladen und dein Projekt öffnen
2. `opencode` im integrierten Terminal starten → die OpenCode-Extension
   installiert sich (wie in VS Code)
3. Gleiche `opencode.json`, gleicher SAIA-Key – kein Extra-Setup

Hinweise:

- Der **eigene Chat von Cursor** kann keine Custom-Endpoints verbinden
  (BYOK dort nur für OpenAI/Anthropic/Google/Azure/Bedrock) – für SAIA
  nutze die OpenCode-Extension.
- Studententarif: Der klassische Student-Rabatt wurde **im Juni 2026
  eingestellt**. Credits gibt es über On-Campus-/Online-Events oder per
  [Formular](https://anysphere.typeform.com/to/bgTJGDeA)
  (Master, PhD, Forschung, Lehre).

## Optional: Code Completion (autocompletieren beim Tippen)

Wenn du zusätzlich **Inline-Vervollständigungen** wie in Copilot willst,
dokumentiert das GWDG die [Continue-Extension](https://docs.hpc.gwdg.de/services/ai-services/coco-ai/code_completion/index.html)
für VS Code/JetBrains/Zed/Emacs – anbindbar an SAIA mit deinem Key.

## Verfügbare Modelle

Alle Modelle sind bereits in `opencode.json` hinterlegt:

| Modell | Stärken |
|---|---|
| `qwen3-coder-next` | **Standard für Coding** – schnelles Coding-Modell |
| `devstral-2-123b-instruct-2512` | Komplexe agentische Aufgaben, Multi-File-Refactoring |
| `qwen3.8-27b` | Vision + Allround |
| `glm-5.3-flash` | Multimodal, sehr schnelles Coding-/Agenten-Modell (1M Kontext) |
| `gemma-4-31b-it` | Vision + Allround |

Wechseln in OpenCode per `/models`. Aktuelle, vollständige Modellliste:
[SAIA Model Names](https://docs.hpc.gwdg.de/services/ai-services/saia/index.html#api-model-names).

## Troubleshooting

**`opencode: command not found`**

- Neues Terminal öffnen (PATH wird dort neu geladen)
- Windows: `%APPDATA%\npm` muss im PATH stehen – das Setup-Skript übernimmt das;
  sonst manuell in den User-PATH aufnehmen

**Modelle tauchen nicht auf / Fehler 401**

- Neues Terminal – `SAIA_API_KEY` wird erst dort geladen
  (Test: `echo $SAIA_API_KEY` bzw. `echo $env:SAIA_API_KEY` sollte den Key zeigen)
- VS Code: Fenster neu laden / VS Code neu starten
- Key geändert oder neu beantragt? `./setup.sh` bzw. `.\setup.ps1` erneut ausführen –
  fragt automatisch nach einem neuen Key, wenn der alte abgelehnt wird

**Fehler 429 (Too Many Requests)**

SAIA-Ratenlimits: **10 Anfragen/Minute, 200/Stunde, 400/Tag, 3000/Monat**.
Kurz warten und weitermachen – oder auf ein kleineres Modell umsteigen.

**Windows: „Das Ausführen von Skripten wurde auf diesem System deaktiviert"**

Einmalig nur für diesen Aufruf ausführen (keine dauerhafte Änderung nötig):

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

> Setze die ExecutionPolicy **nicht** dauerhaft auf `Unrestricted` – das schwächt den
> Schutz deines Rechners weit über dieses Setup hinaus. Von Moodle/StudIP heruntergeladene
> Dateien tragen oft ein "Mark of the Web", das auch `RemoteSigned` noch blockiert; hilft
> das nicht, zusätzlich `Unblock-File .\setup.ps1` versuchen.

**Windows-Alternative: WSL**

Für die beste Windows-Erfahrung empfiehlt OpenCode WSL:
[opencode.ai/docs/windows-wsl](https://opencode.ai/docs/windows-wsl)

**Key vergessen / verloren?**

Einfach neu beantragen über die [KISSKI-Seite](https://kisski.gwdg.de/en/leistungen/2-02-llm-service)
und `./setup.sh` / `.\setup.ps1` erneut ausführen.

**Key versehentlich veröffentlicht (z. B. auf GitHub gepusht)?**

Sofort einen neuen Key über die [KISSKI-Seite](https://kisski.gwdg.de/en/leistungen/2-02-llm-service)
beantragen und den alten bei [support@gwdg.de](mailto:support@gwdg.de) sperren lassen.
Nur den Commit zu löschen reicht **nicht** – der Key bleibt in der Git-Historie sichtbar.

**Setup auf einem geteilten/geliehenen Rechner (z. B. Uni-Pool-PC) genutzt?**

Der Key liegt danach dauerhaft im Klartext im Shell-Profil bzw. als Windows-User-
Umgebungsvariable – für den nächsten Nutzer mit demselben Account sichtbar. Vor der
Rückgabe des Rechners: Deinstallation ausführen (siehe unten).

## Deinstallation

**macOS:**

```bash
./uninstall.sh
```

**Windows (PowerShell):**

```powershell
.\uninstall.ps1
```

Entfernt den SAIA-Key aus dem Shell-Profil bzw. der Windows-Umgebungsvariable und
fragt, ob die globale OpenCode-Konfiguration mit gelöscht werden soll. Node.js,
Homebrew und OpenCode selbst bleiben unangetastet (werden evtl. von anderen
Projekten gebraucht).

## Fortgeschritten (optional, nicht Teil des Kurses): Docker-Sandbox „coco-code"

Für alle, die opencode zusätzlich in einem isolierten Docker-Container laufen
lassen wollen (Agent kann dann nur den jeweils gemounteten Projektordner
anfassen, nicht den Rest des Rechners):

```bash
./coco-code-setup.sh     # einrichten
./coco-code-uninstall.sh # rückgängig machen
```

Voraussetzung: Docker ist installiert und ein Image namens `opencode-sandbox`
existiert bereits lokal – das Skript baut es **nicht** selbst (kein Dockerfile
im Template enthalten). Der Key wird für die Sandbox separat in
`~/.config/coco-code/key` (chmod 600) gespeichert, unabhängig vom normalen
Setup, damit ein Programm außerhalb der Sandbox ihn nicht einfach mitlesen kann.

**Bekannte Einschränkungen:** Der Container hat vollen Internetzugang (kein
Egress-Filter) – ein kompromittierter Agent könnte Daten nach außen senden.
Da kein Dockerfile mehr existiert, kann das Image nicht neu gebaut oder auf
seinen genauen Inhalt geprüft werden. Für den aktuellen Zweck (eigene
Experimente) ein akzeptiertes Restrisiko, für eine Verteilung an Studierende
müsste das vorher geschlossen werden.

## Links

- [CoCo AI – GWDG-Doku](https://docs.hpc.gwdg.de/services/ai-services/coco-ai/index.html)
- [SAIA – API-Key & Modellliste](https://docs.hpc.gwdg.de/services/ai-services/saia/index.html)
- [OpenCode-Doku](https://opencode.ai/docs)
- [GWDG Support](mailto:support@gwdg.de)

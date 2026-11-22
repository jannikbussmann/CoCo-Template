# CoCo AI Setup – Windows
# Prüft Abhängigkeiten (Node.js via winget/Chocolatey/Scoop, OpenCode) und
# legt den SAIA API Key an.
#
# Aufruf:  .\setup.ps1
#
# Falls PowerShell Skripte blockiert (nur für DIESEN Aufruf, keine dauerhafte
# Policy-Änderung nötig):
#   powershell -ExecutionPolicy Bypass -File .\setup.ps1

$ErrorActionPreference = "Stop"

$SaiaUrl          = "https://chat-ai.academiccloud.de/v1/models"
$KeyBookingUrl    = "https://kisski.gwdg.de/en/leistungen/2-02-llm-service"
$OpenCodeVersion  = "1.18.32"

foreach ($arg in $args) {
    switch ($arg) {
        "-h" { Write-Host "Aufruf: .\setup.ps1"; exit 0 }
        "--help" { Write-Host "Aufruf: .\setup.ps1"; exit 0 }
        default { Write-Host "Unbekannte Option: $arg" -ForegroundColor Red; exit 1 }
    }
}

function Write-Step([string]$msg)    { Write-Host "==> $msg" -ForegroundColor Blue }
function Write-Ok([string]$msg)      { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn([string]$msg)    { Write-Host "  [!] $msg" -ForegroundColor Yellow }
function Write-Err([string]$msg)     { Write-Host "  [x] $msg" -ForegroundColor Red }
function Write-Explain([string]$msg) { Write-Host "      $msg" -ForegroundColor DarkGray }  # WARUM, nicht nur WAS

Set-Location -Path $PSScriptRoot

Write-Step "CoCo AI Setup (GWDG SAIA + OpenCode)"
Write-Host ""
Write-Explain "Dieses Skript macht drei Dinge, der Reihe nach:"
Write-Explain "  1. Node.js installieren, falls es fehlt (Laufzeitumgebung, die OpenCode braucht --"
Write-Explain "     dieselbe Rolle wie Java im Hintergrund von Processing, nur siehst du's hier einmal direkt)."
Write-Explain "  2. OpenCode installieren -- das eigentliche Programm, das du gleich im Terminal startest."
Write-Explain "  3. Deinen SAIA-Key abfragen und sicher speichern, damit er in jedem Terminal verfuegbar ist."
Write-Explain "Nichts davon ist destruktiv: .\uninstall.ps1 macht alles wieder rueckgaengig."
Write-Host ""
Read-Host "  Weiter mit Enter, abbrechen mit Strg+C" | Out-Null
Write-Host ""

# --- 1. Node.js >= 20 (winget -> Chocolatey -> Scoop, falls nicht schon vorhanden) ---
function Test-NodeOk {
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) { return $false }
    $raw = (node -v).Trim() -replace '^v', ''
    $major = [int]($raw.Split('.')[0])
    return $major -ge 20
}

# winget/Chocolatey installieren i.d.R. maschinenweit (PATH-Änderung in Machine/User-Scope,
# UAC-Prompt möglich) – nach jedem Versuch PATH der aktuellen Session neu einlesen.
function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $user = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machine;$user"
}

Write-Step "Schritt 1 von 3: Node.js"
Write-Explain "Node.js ist die Laufzeitumgebung, auf der OpenCode laeuft -- du benutzt es nicht direkt,"
Write-Explain "genau wie du beim Processing-Sketch auch nie direkt mit Java redest."
if (Test-NodeOk) {
    Write-Ok "Node.js $(node -v)"
} else {
    $installed = $false

    # Versuch 1: winget (vorinstalliert seit Win10 2004 / Win11, aber Node-MSI kann UAC auslösen)
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Step "Installiere Node.js über winget ..."
        try {
            winget install --id OpenJS.NodeJS.LTS -e --source winget `
                --accept-package-agreements --accept-source-agreements | Out-Null
            Update-SessionPath
            if (Test-NodeOk) { $installed = $true }
        } catch {
            Write-Warn "winget-Installation fehlgeschlagen (evtl. fehlende Adminrechte), versuche Chocolatey ..."
        }
    }

    # Versuch 2: Chocolatey (falls vorhanden, sonst wird's übersprungen – Installation braucht selbst Admin)
    if (-not $installed -and (Get-Command choco -ErrorAction SilentlyContinue)) {
        Write-Step "Installiere Node.js über Chocolatey ..."
        try {
            choco install nodejs-lts -y | Out-Null
            Update-SessionPath
            if (Test-NodeOk) { $installed = $true }
        } catch {
            Write-Warn "Chocolatey-Installation fehlgeschlagen, versuche Scoop ..."
        }
    }

    # Versuch 3: Scoop (kein Admin nötig – Fallback für gesperrte Rechner ohne Adminrechte).
    # Lädt und führt ein Fremd-Skript von get.scoop.sh aus – dafür explizit nachfragen,
    # statt das automatisch im Hintergrund zu tun.
    if (-not $installed) {
        if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
            Write-Warn "Scoop wird von https://get.scoop.sh installiert (Paketmanager ohne Adminrechte)."
            $confirm = Read-Host "  Installieren? [j/N]"
            if ($confirm -match '^[jJyY]') {
                Write-Step "Installiere Scoop ..."
                try {
                    Invoke-RestMethod https://get.scoop.sh | Invoke-Expression
                } catch {
                    Write-Warn "Scoop-Installation fehlgeschlagen."
                }
            }
        }
        $shimsDir = Join-Path $env:USERPROFILE "scoop\shims"
        if (($env:Path -split ';') -notcontains $shimsDir) {
            $env:Path = "$shimsDir;$env:Path"
        }
        if (Get-Command scoop -ErrorAction SilentlyContinue) {
            Write-Step "Installiere Node.js über Scoop ..."
            scoop install nodejs
            if (Test-NodeOk) { $installed = $true }
        }
    }

    if (-not $installed) {
        Write-Err "Node.js >= 20 konnte nicht automatisch installiert werden."
        Write-Host @"

Keiner der Paketmanager (winget, Chocolatey, Scoop) konnte Node.js installieren
(evtl. fehlende Adminrechte und keine Internetverbindung zu get.scoop.sh).

Bitte Node.js >= 20 manuell installieren: https://nodejs.org
Danach .\setup.ps1 erneut ausführen.
"@
        exit 1
    }
    Write-Ok "Node.js $(node -v)"
}

# --- 2. OpenCode (Version gepinnt, damit nicht jeder Lauf "latest" von npm holt) ---
Write-Host ""
Write-Step "Schritt 2 von 3: OpenCode"
Write-Explain "Das ist das eigentliche Programm: ein KI-Assistent, der im Terminal laeuft, Code lesen,"
Write-Explain "erklaeren und (im Build-Modus) auch selbst aendern kann. Mehr dazu gleich am Ende."
if (Get-Command opencode -ErrorAction SilentlyContinue) {
    Write-Ok "OpenCode installiert"
} else {
    Write-Step "Installiere OpenCode@$OpenCodeVersion über npm ..."
    npm install -g "opencode-ai@$OpenCodeVersion"

    # npm-Global-Ordner (%APPDATA%\npm) sicher in den User-PATH aufnehmen
    $npmDir = Join-Path $env:APPDATA "npm"
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($null -eq $userPath) { $userPath = "" }
    if (($userPath -split ';') -notcontains $npmDir) {
        # Kein fuehrendes ";" bei leerem User-PATH - das waere sonst ein leerer PATH-Eintrag
        # (= aktuelles Verzeichnis durchsuchen, Sicherheitsrisiko).
        $newPath = if ($userPath) { "$($userPath.TrimEnd(';'));$npmDir" } else { $npmDir }
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User") | Out-Null
        Write-Warn "$npmDir wurde zum User-PATH hinzugefügt (gilt ab neuen Terminals)."
    }
    if (($env:Path -split ';') -notcontains $npmDir) {
        $env:Path = "$env:Path;$npmDir"
    }

    if (-not (Get-Command opencode -ErrorAction SilentlyContinue)) {
        Write-Err "OpenCode konnte nicht installiert werden. Neues Terminal öffnen und erneut ausführen."
        exit 1
    }
    Write-Ok "OpenCode installiert"
}

# --- 3. SAIA API Key --------------------------------------------------------------------
# Der Key wird NICHT in einer Projektdatei gespeichert (Gefahr: landet später aus Versehen
# in einem Git-Repo), sondern nur als User-Umgebungsvariable – dort steht er danach in
# jedem Projektordner zur Verfügung.

# Entfernt Whitespace (Copy-Paste-Reste) und lehnt Zeichen ab, die an anderer Stelle
# (Batch/cmd, andere Tools) falsch expandiert werden könnten (z. B. %, ", `).
function ConvertTo-SafeKey([string]$Raw) {
    $k = $Raw.Trim()
    if ($k -notmatch '^[A-Za-z0-9._-]+$') { return $null }
    return $k
}

function Read-SaiaKeyPrompt {
    Write-Host ""
    Write-Step "SAIA API Key wird benötigt."
    Write-Host "  Key beantragen unter: $KeyBookingUrl"
    Write-Host "  (gleiche E-Mail-Adresse wie dein Academic-Cloud-Konto verwenden)"
    $secure = Read-Host -Prompt "  Key hier einfügen" -AsSecureString
    return [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [System.Runtime.InteropServices.Marshal]::SecureStringToGlobalAllocUnicode($secure))
}

Write-Host ""
Write-Step "Schritt 3 von 3: dein SAIA-Key"
Write-Explain "Der Key meldet dich beim KI-Dienst der GWDG an (SAIA, laeuft auf dem HPC-Cluster"
Write-Explain "des GWDG -- deine Prompts/Code-Schnipsel bleiben damit auf dem Campus, nicht bei einem"
Write-Explain "fremden US-Anbieter). Er wird gleich als Umgebungsvariable gespeichert: so etwas wie eine"
Write-Explain "Variable in Processing, nur nicht nur in deinem Sketch gueltig, sondern in jedem Programm,"
Write-Explain "das du ab jetzt aus dem Terminal startest."
$key = $env:SAIA_API_KEY
if ([string]::IsNullOrWhiteSpace($key)) {
    $key = [Environment]::GetEnvironmentVariable("SAIA_API_KEY", "User")
}
if ([string]::IsNullOrWhiteSpace($key)) {
    $raw = Read-SaiaKeyPrompt
    if ([string]::IsNullOrWhiteSpace($raw)) {
        Write-Err "Kein Key eingegeben. Bitte .\setup.ps1 erneut ausführen."
        exit 1
    }
    $key = ConvertTo-SafeKey $raw
    if ($null -eq $key) {
        Write-Err "Der Key enthält unerwartete Zeichen – bitte sauber (ohne Leerzeichen/Sonderzeichen) einfügen und .\setup.ps1 erneut ausführen."
        exit 1
    }
}

# --- 4. Key validieren ------------------------------------------------------------------
function Test-SaiaKey([string]$Key) {
    try {
        $req = [System.Net.HttpWebRequest]::Create($SaiaUrl)
        $req.Method = "GET"
        $req.Headers.Add("Authorization", "Bearer $Key")
        $req.Timeout = 30000
        $resp = $req.GetResponse()
        $code = [int]$resp.StatusCode
        $resp.Close()
        return $code
    }
    catch [System.Net.WebException] {
        $r = $_.Exception.Response
        if ($null -ne $r) {
            $code = [int]$r.StatusCode
            $r.Close()
            return $code
        }
        return 0
    }
    catch {
        return 0
    }
}

Write-Step "Prüfe Key gegen die SAIA-API ..."
$code = Test-SaiaKey -Key $key
while ($code -eq 401 -or $code -eq 403) {
    Write-Err "Key wurde von SAIA abgelehnt (401/403)."
    $retry = Read-Host "  Neu versuchen? [j/N]"
    if ($retry -notmatch '^[jJyY]') { exit 1 }
    $raw = Read-SaiaKeyPrompt
    if ([string]::IsNullOrWhiteSpace($raw)) {
        Write-Err "Kein Key eingegeben."
        exit 1
    }
    $key = ConvertTo-SafeKey $raw
    if ($null -eq $key) {
        Write-Err "Der Key enthält unerwartete Zeichen."
        exit 1
    }
    $code = Test-SaiaKey -Key $key
}
if ($code -eq 200) {
    Write-Ok "Key ist gültig"
} else {
    Write-Warn "Key konnte nicht geprüft werden (HTTP $code – kein Netzwerk?). Gehe weiter."
}

# --- 5. Globale OpenCode-Konfiguration (für alle Projekte) -------------------------------
# Opencode liest je nach Installation entweder ~/.config/opencode oder %APPDATA%\opencode –
# beide Orte werden befüllt, wenn dort noch nichts vorhanden ist (nie überschrieben).
$globalCandidates = @(
    (Join-Path $HOME ".config\opencode"),
    (Join-Path $env:APPDATA "opencode")
)
$created = 0
foreach ($dir in $globalCandidates) {
    $cfg = Join-Path $dir "opencode.json"
    if (-not (Test-Path $cfg)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Copy-Item (Join-Path $PSScriptRoot "opencode.json") $cfg
        $created++
    }
}
if ($created -gt 0) {
    Write-Ok "Globale Konfiguration angelegt (SAIA in jedem Projekt)"
}
else {
    Write-Ok "Globale Konfiguration vorhanden (bleibt unverändert)"
    foreach ($dir in $globalCandidates) {
        $cfg = Join-Path $dir "opencode.json"
        if ((Test-Path $cfg) -and -not (Select-String -Path $cfg -Pattern '"saia"' -Quiet)) {
            Write-Warn "$cfg enthält keinen SAIA-Provider - opencode findet die SAIA-Modelle sonst nicht. Bitte Inhalt von opencode.json manuell in diese Datei übernehmen."
        }
    }
}

# --- 6. Umgebungsvariable persistieren -----------------------------------------------------
$userKey = [Environment]::GetEnvironmentVariable("SAIA_API_KEY", "User")
if ($userKey -eq $key) {
    Write-Ok "Key ist bereits als Umgebungsvariable gesetzt"
}
else {
    [Environment]::SetEnvironmentVariable("SAIA_API_KEY", $key, "User") | Out-Null
    Write-Ok "Key gespeichert als User-Umgebungsvariable (gilt ab neuen Programmen)"
}
$env:SAIA_API_KEY = $key

# --- 7. Zusammenfassung -----------------------------------------------------------------
Write-Host ""
Write-Step "Setup fertig!"
Write-Host "  Node.js:   $(node -v)"
Write-Host "  OpenCode:  installiert"
Write-Host "  Key:       gesetzt als User-Umgebungsvariable (gilt ab neuen Terminals, oder direkt in diesem)"
Write-Host ""
Write-Host "OpenCode darf im Build-Modus Dateien ändern und Befehle in deinem Terminal"
Write-Host "ausführen - Plan-Modus liest nur. Starte im Zweifel im Plan-Modus (Tab wechselt)."
Write-Host ""
Write-Host "Zum Ausprobieren: opencode starten, dann z. B. `"Erklaere mir, was dieses Projekt macht`" eintippen."
Write-Host "Alles rueckgaengig machen: .\uninstall.ps1 (entfernt nur Key/Konfiguration, nicht Node.js selbst)."
Write-Host "Irgendwas unklar oder kaputt? Frag in der Praktikumssitzung -- das hier ist neu fuer alle."
Write-Host ""
Write-Host "Starte jetzt mit: opencode"
Write-Host ""

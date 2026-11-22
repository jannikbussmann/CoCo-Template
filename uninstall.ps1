# CoCo AI Uninstall - Windows
# Macht setup.ps1 rueckgaengig: entfernt die SAIA-Umgebungsvariable und
# (optional) die globale OpenCode-Konfiguration. Ruehrt Node.js und OpenCode
# selbst NICHT an - die werden moeglicherweise von anderen Projekten gebraucht.
#
# Fuer die optionale Docker-Sandbox (coco-code) gibt es aktuell kein Windows-
# Aequivalent (coco-code ist macOS-only, nicht Teil des Kurses).
#
# Aufruf: .\uninstall.ps1

function Write-Step([string]$msg) { Write-Host "==> $msg" -ForegroundColor Blue }
function Write-Ok([string]$msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn([string]$msg) { Write-Host "  [!] $msg" -ForegroundColor Yellow }

Write-Step "CoCo AI Uninstall"

$existingKey = [Environment]::GetEnvironmentVariable("SAIA_API_KEY", "User")
if ($null -ne $existingKey) {
    [Environment]::SetEnvironmentVariable("SAIA_API_KEY", $null, "User")
    $env:SAIA_API_KEY = $null
    Write-Ok "SAIA-Umgebungsvariable entfernt"
} else {
    Write-Ok "Keine SAIA-Umgebungsvariable gefunden"
}

$globalCandidates = @(
    (Join-Path $HOME ".config\opencode\opencode.json"),
    (Join-Path $env:APPDATA "opencode\opencode.json")
)
foreach ($cfg in $globalCandidates) {
    if (Test-Path $cfg) {
        $confirm = Read-Host "  Globale OpenCode-Konfiguration ($cfg) auch loeschen? [j/N]"
        if ($confirm -match '^[jJyY]') {
            Remove-Item $cfg -Force
            Write-Ok "Entfernt: $cfg"
        } else {
            Write-Ok "Globale Konfiguration bleibt erhalten (opencode nutzt sonst wieder eigene Standardmodelle statt SAIA)"
        }
    }
}

Write-Host ""
Write-Step "Fertig."
Write-Host "Node.js und OpenCode selbst wurden NICHT entfernt."
Write-Host "Neues Terminal oeffnen, damit die Aenderung wirkt."

#!/usr/bin/env pwsh
# -------------------------------------------------------
# Git Rebase With Backup (grwb)
# - Crea una rama de backup antes del rebase
# - Hace rebase de la rama actual sobre 'develop'
# - Resuelve automáticamente ciertos conflictos con --theirs
# - Pregunta qué hacer con los demás conflictos
# - Si no hay conflictos, borra la rama backup
# - Registra alias persistente 'grwb'
# -------------------------------------------------------

$ErrorActionPreference = "Stop"

# ---------- CONFIGURACIÓN ----------
$BaseBranch = "develop"

# Archivos que deben resolverse automáticamente con --theirs
$AutoTheirsPatterns = @(
    "Flow.md"
)

# -----------------------------------

# 🧠 Ruta completa del script
$scriptPath = $MyInvocation.MyCommand.Definition

# 🚀 Registrar alias persistente si no existe
$profilePath = $PROFILE
$aliasLine = "Set-Alias -Name grwb -Value `"$scriptPath`""

if (-not (Test-Path $profilePath)) {
    New-Item -ItemType File -Path $profilePath -Force | Out-Null
}

if (-not (Select-String -Path $profilePath -Pattern "Set-Alias -Name grwb" -Quiet)) {
    Add-Content -Path $profilePath -Value "`n# Alias añadido automáticamente por git-rebase-with-backup.ps1"
    Add-Content -Path $profilePath -Value $aliasLine
    Write-Host "✅ Alias persistente 'grwb' creado en $profilePath"
    Write-Host "   Reinicia PowerShell para poder usar 'grwb' directamente."
}
elseif (-not (Get-Alias -Name grwb -ErrorAction SilentlyContinue)) {
    Set-Alias -Name grwb -Value $scriptPath
}

# ---------- FUNCIONES ----------

function Matches-AutoTheirs($file) {
    foreach ($pattern in $AutoTheirsPatterns) {
        if ($file -like $pattern) {
            return $true
        }
    }
    return $false
}

# ---------- LÓGICA PRINCIPAL ----------

$currentBranch = git rev-parse --abbrev-ref HEAD

if ($currentBranch -eq $BaseBranch) {
    Write-Host "❌ Estás en '$BaseBranch'. No se puede hacer rebase sobre sí misma."
    exit 1
}

$backupBranch = "${currentBranch}-backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Write-Host "💾 Creando rama de backup: $backupBranch"
git branch $backupBranch

Write-Host "🔄 Haciendo rebase de '$currentBranch' sobre '$BaseBranch'..."
try {
    git fetch origin $BaseBranch | Out-Null
    git rebase origin/$BaseBranch
    $rebaseExitCode = $LASTEXITCODE
} catch {
    $rebaseExitCode = 1
}

if ($rebaseExitCode -eq 0) {
    Write-Host "✅ Rebase completado sin conflictos."
    Write-Host "🧹 Borrando rama de backup..."
    git branch -D $backupBranch
    exit 0
}

# Si hay conflictos, entramos en modo resolución manual
Write-Host "⚠️ Rebase con conflictos detectados."

$ConflictFiles = git diff --name-only --diff-filter=U | Where-Object { $_ -ne "" }

foreach ($file in $ConflictFiles) {
    if (Matches-AutoTheirs $file) {
        Write-Host "⚙️  Resolviendo automáticamente $file con --theirs"
        git checkout --theirs -- "$file" | Out-Null
        git add "$file"
    }
    else {
        Write-Host ""
        Write-Host "❓ Conflicto en $file"
        Write-Host "   [T] Aceptar theirs (remoto)"
        Write-Host "   [O] Aceptar ours (local)"
        Write-Host "   [M] Editar manualmente"
        Write-Host "   [S] Saltar (dejar sin resolver)"
        $action = Read-Host "   Qué hacer?"

        switch -Regex ($action.ToLower()) {
            "^t" {
                git checkout --theirs -- "$file" | Out-Null
                git add "$file"
                Write-Host "   → Se aceptó versión theirs"
            }
            "^o" {
                git checkout --ours -- "$file" | Out-Null
                git add "$file"
                Write-Host "   → Se aceptó versión ours"
            }
            "^m" {
                $editor = $env:EDITOR
                if (-not $editor) { $editor = "notepad.exe" }
                & $editor "$file"
                git add "$file"
            }
            "^s" {
                Write-Host "   → Se deja pendiente"
            }
            default {
                Write-Host "   Opción no válida, se deja pendiente."
            }
        }
    }
}

Write-Host ""
git status
Write-Host ""
Write-Host "👉 Revisa los conflictos restantes y ejecuta:"
Write-Host "   git rebase --continue"
Write-Host ""
Write-Host "⚠️ La rama de backup '$backupBranch' se mantiene por seguridad."
Write-Host "   Cuando verifiques que todo está correcto, puedes borrarla manualmente con:"
Write-Host "   git branch -D $backupBranch"

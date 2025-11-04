# ================================================================
# git-stash-menu.ps1 — Modo interactivo con fzf
# Permite seleccionar stash y acción desde menús navegables
# ================================================================

function Show-GitStashMenu {
    Clear-Host
    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║           GIT STASH MANAGER (INTERACTIVO)      ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

    $stashes = git stash list

    if (-not $stashes) {
        Write-Host "⚠️  No hay stashes disponibles." -ForegroundColor Yellow
        return
    }

    # Selección de stash con fzf
    $selectedStashLine = $stashes | fzf --ansi --prompt "Selecciona un stash > " --border --height=80%
    if (-not $selectedStashLine) {
        Write-Host "`n❌ No se seleccionó ningún stash." -ForegroundColor Red
        return
    }

    # Extrae el índice del stash seleccionado
    if ($selectedStashLine -match "stash@\{(\d+)\}") {
        $index = $matches[1]
        $selected = "stash@{$index}"
    } else {
        Write-Host "`n❌ No se pudo identificar el stash." -ForegroundColor Red
        return
    }

    Write-Host "`n🟦 Has seleccionado: $selected" -ForegroundColor Cyan
    Write-Host ""

    # Menú de acciones con fzf
    $options = @(
        "🟢 Aplicar sin borrar",
        "🟡 Aplicar y borrar (pop)",
        "🔴 Borrar sin aplicar"
    )

    $selectedAction = $options | fzf --prompt "Selecciona una acción > " --border --height=40%

    switch -Wildcard ($selectedAction) {
        "*Aplicar sin borrar*" {
            Write-Host "`n🟢 Aplicando stash sin borrar..." -ForegroundColor Green
            git stash apply $selected
        }
        "*Aplicar y borrar*" {
            Write-Host "`n🟡 Aplicando y borrando stash..." -ForegroundColor DarkYellow
            git stash pop $selected
        }
        "*Borrar sin aplicar*" {
            Write-Host "`n🔴 Borrando stash..." -ForegroundColor Red
            git stash drop $selected
        }
        default {
            Write-Host "`n❌ Opción no válida o cancelada." -ForegroundColor Red
        }
    }

    Write-Host ""
}
# ==========================================================
# git-stash-menu.ps1
# Menú interactivo mejorado para manejar stashes de Git
# Alias sugerido: gsm
# ==========================================================

function Show-GitStashMenu {
    Clear-Host
    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║              GIT STASH MANAGER (GSM)           ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

    $stashes = git stash list

    if (-not $stashes) {
        Write-Host "⚠️  No hay stashes disponibles." -ForegroundColor Yellow
        return
    }

    $stashesArray = $stashes -split "`n"
    Write-Host "📦 Stashes disponibles:`n" -ForegroundColor White

    for ($i = 0; $i -lt $stashesArray.Length; $i++) {
        Write-Host ("[{0}] {1}" -f $i, $stashesArray[$i]) -ForegroundColor Gray
    }

    Write-Host ""
    $index = Read-Host "👉 Elige el número del stash que quieres usar"

    if ($index -match '^\d+$' -and $index -lt $stashesArray.Length) {
        $selected = "stash@{$index}"
        Write-Host "`nHas seleccionado: " -NoNewline
        Write-Host "$selected" -ForegroundColor Cyan
        Write-Host ""

        # Opciones con colores personalizados
        Write-Host "Selecciona una acción:`n"
        Write-Host " [1] Aplicar sin borrar" -ForegroundColor Green
        Write-Host " [2] Aplicar y borrar (pop)" -ForegroundColor DarkYellow
        Write-Host " [3] Borrar sin aplicar" -ForegroundColor Red
        Write-Host ""

        $action = Read-Host "⚙️  Elige una acción (1/2/3)"

        switch ($action) {
            1 {
                Write-Host "`n🟢 Aplicando stash sin borrar..." -ForegroundColor Green
                git stash apply $selected
            }
            2 {
                Write-Host "`n🟡 Aplicando y borrando stash..." -ForegroundColor DarkYellow
                git stash pop $selected
            }
            3 {
                Write-Host "`n🔴 Borrando stash..." -ForegroundColor Red
                git stash drop $selected
            }
            Default {
                Write-Host "`n❌ Opción no válida." -ForegroundColor Red
            }
        }
    } else {
        Write-Host "`n❌ Índice no válido." -ForegroundColor Red
    }

    Write-Host ""
}
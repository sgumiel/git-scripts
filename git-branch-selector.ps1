# --- Git branch selector con fzf ---
function Invoke-GitBranchSwitch {
    if (-not (Test-Path .git)) {
        Write-Host "❌ No estás dentro de un repositorio Git." -ForegroundColor Red
        return
    }

    $branches = git branch -a --color=never | ForEach-Object { $_.Trim() }

    if (-not $branches) {
        Write-Host "⚠️ No hay ramas disponibles."
        return
    }

    $selected = $branches | fzf --prompt="Selecciona una rama > " --height=70% --border --ansi

    if ([string]::IsNullOrWhiteSpace($selected)) {
        Write-Host "⏹ Cancelado."
        return
    }

    $branch = $selected -replace 'remotes/origin/', ''

    Write-Host "🚀 Cambiando a rama '$branch'..." -ForegroundColor Cyan
    git switch $branch
}
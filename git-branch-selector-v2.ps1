# --- Git Switcher Manager (interactivo con fzf) ---
function Invoke-GitSwitcherManager {

	Clear-Host
    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║          GIT SWITCHER MANAGER (INTERACTIVO)    ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

    if (-not (Test-Path .git)) {
        Write-Host "❌ No estás dentro de un repositorio Git." -ForegroundColor Red
        return
    }

    function Show-Branches {
        param (
            [bool]$ShowRemotes = $false
        )

        if ($ShowRemotes) {
            # 🔴 Solo ramas remotas
            $branches = git branch -r --format="%(refname:short)" | Where-Object { $_ -notmatch "HEAD" }
            $branches = $branches | ForEach-Object {
                "`e[91m$_`e[0m"  # rojo clarito
            }
            $prompt = "Selecciona una rama remota > "
        }
        else {
            # 🟢 Solo ramas locales
            $branches = git branch --format="%(refname:short)"
            $branches = $branches | ForEach-Object {
                "`e[92m$_`e[0m"  # verde clarito
            }

            # Agregamos la opción de listar remotas
            $branches += "`e[93m🌐 Listar ramas remotas`e[0m"
            $prompt = "Selecciona una rama local > "
        }

        $selected = $branches | fzf --ansi --height=70% --border --prompt=$prompt

        if ([string]::IsNullOrWhiteSpace($selected)) {
            Write-Host "⏹ Cancelado."
            return
        }

        if ($selected -match "Listar ramas remotas") {
            Show-Branches -ShowRemotes:$true
            return
        }

        # Limpia códigos ANSI
        $branch = ($selected -replace "\x1b\[[0-9;]*m", "").Trim()

        # Si la rama es remota, ofrecemos la opción de crear local tracking
        if ($ShowRemotes) {
            $localBranch = $branch -replace "^origin/", ""
            Write-Host "🌿 Creando rama local '$localBranch' para seguir '$branch'..." -ForegroundColor Cyan
            git switch -c $localBranch --track origin/$localBranch
        }
        else {
            Write-Host "🚀 Cambiando a rama '$branch'..." -ForegroundColor Cyan
            git switch $branch
        }
    }

    Write-Host "🌀 Git Switcher Manager (interactivo)" -ForegroundColor Cyan
    Show-Branches -ShowRemotes:$false
}

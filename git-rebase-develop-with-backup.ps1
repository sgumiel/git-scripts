function Invoke-GitRebaseWithBackup {
    <#
    .SYNOPSIS
        Rebase interactivo con backup y resolución automática por fichero (ours).
    .DESCRIPTION
        - Si no se pasa parámetro, rebase sobre 'develop'.
        - Crea una rama de backup antes del rebase.
        - Menú interactivo para añadir archivos cuyo conflicto se resolverá con OURS.
        - Si no se añaden archivos, todos los conflictos se resuelven manualmente.
    .PARAMETER BaseBranch
        Rama base a usar para el rebase. Por defecto 'develop'.
    #>

    param(
        [string]$BaseBranch = "develop"
    )

    # Mostrar título
    Clear-Host
    Write-Host "===================================" -ForegroundColor Cyan
    Write-Host "          GIT REBASE MANAGER       " -ForegroundColor Yellow
    Write-Host "===================================" -ForegroundColor Cyan
    Write-Host ""

    # Obtener rama actual
    $currentBranch = git rev-parse --abbrev-ref HEAD 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($currentBranch)) {
        Write-Host "❌ No se pudo determinar la rama actual. Asegúrate de estar dentro de un repositorio Git." -ForegroundColor Red
        return
    }
    Write-Host "📍 Rama actual: $currentBranch" -ForegroundColor Green

    # Validar BaseBranch
    if ([string]::IsNullOrWhiteSpace($BaseBranch)) { $BaseBranch = "develop" }
    Write-Host "📥 Rama base para rebase: $BaseBranch" -ForegroundColor Cyan
    Write-Host ""

    # Crear backup
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $backupBranch = "$currentBranch-backup-$timestamp"
    git branch $backupBranch 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Rama de backup creada: $backupBranch" -ForegroundColor Green
    } else {
        Write-Host "❌ Error al crear la rama de backup. Abortando." -ForegroundColor Red
        return
    }

    # Menú interactivo con variable de control
    $oursFiles = @()
    $continueLoop = $true

    while ($continueLoop) {
        Clear-Host
        Write-Host "===================================" -ForegroundColor Cyan
        Write-Host "          GIT REBASE MANAGER       " -ForegroundColor Yellow
        Write-Host "===================================" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Base de rebase: $BaseBranch" -ForegroundColor White
        Write-Host ""
        Write-Host "Archivos que se resolverán automáticamente con 'ours':" -ForegroundColor Yellow

        if ($oursFiles.Count -eq 0) {
            Write-Host "  (ninguno todavía)"
        } else {
            $i = 1
            foreach ($f in $oursFiles) {
                Write-Host ("  {0}) {1}" -f $i, $f) -ForegroundColor Green
                $i++
            }
        }

        Write-Host ""
        Write-Host "Opciones:"
        Write-Host "  1) Añadir archivo a la lista"
        Write-Host "  2) Eliminar archivo de la lista"
        Write-Host "  3) Comenzar rebase"
        Write-Host "  4) Cancelar y salir"
        $choice = Read-Host "`nSelecciona una opción [1-4]"

        switch ($choice) {
            "1" {
                $file = Read-Host "Introduce el nombre (o ruta relativa) del archivo"
                if (![string]::IsNullOrWhiteSpace($file)) {
                    if ($oursFiles -contains $file) {
                        Write-Host "⚠️  El archivo '$file' ya está en la lista." -ForegroundColor Yellow
                        Start-Sleep -Seconds 1
                    } else {
                        $oursFiles += $file
                        Write-Host "✅ Añadido: $file" -ForegroundColor Green
                        Start-Sleep -Seconds 0.7
                    }
                }
            }
            "2" {
                if ($oursFiles.Count -gt 0) {
                    $fileToRemove = Read-Host "Introduce el número o el nombre del archivo a eliminar"
                    # Soportar número o nombre
                    if ($fileToRemove -as [int] -and ($fileToRemove -ge 1) -and ($fileToRemove -le $oursFiles.Count)) {
                        $idx = [int]$fileToRemove - 1
                        $removed = $oursFiles[$idx]
                        $oursFiles = $oursFiles | Where-Object { $_ -ne $removed }
                        Write-Host "🗑️ Eliminado: $removed" -ForegroundColor Red
                    } else {
                        if ($oursFiles -contains $fileToRemove) {
                            $oursFiles = $oursFiles | Where-Object { $_ -ne $fileToRemove }
                            Write-Host "🗑️ Eliminado: $fileToRemove" -ForegroundColor Red
                        } else {
                            Write-Host "⚠️ No se encontró ese archivo en la lista." -ForegroundColor Yellow
                        }
                    }
                } else {
                    Write-Host "⚠️ No hay archivos en la lista." -ForegroundColor Yellow
                }
                Start-Sleep -Seconds 1
            }
            "3" {
                # Confirmación antes de empezar
                $confirm = Read-Host "Iniciar rebase sobre '$BaseBranch'? (s/n)"
                if ($confirm -match '^[sSyY]') {
                    $continueLoop = $false
                } else {
                    # si no confirma se queda en el bucle
                    Write-Host "⏸️ Rebase cancelado por el usuario desde el prompt. Volviendo al menú..." -ForegroundColor Yellow
                    Start-Sleep -Seconds 1
                }
            }
            "4" {
                Write-Host "`n🚫 Operación cancelada por el usuario."
                return
            }
            default {
                Write-Host "⚠️ Opción inválida. Intenta de nuevo." -ForegroundColor Yellow
                Start-Sleep -Seconds 1
            }
        }
    }

    # Si salimos del menú, continuamos con el rebase
    
	Write-Host "`n`n"
    Write-Host "===================================" -ForegroundColor Cyan
    Write-Host "   Ejecutando: git rebase $BaseBranch" -ForegroundColor Yellow
    Write-Host "===================================" -ForegroundColor Cyan
    Write-Host ""

    # Intentar fetch y rebase
    git fetch origin $BaseBranch 2>$null
    git rebase $BaseBranch

    if ($LASTEXITCODE -ne 0) {
        while ($LASTEXITCODE -ne 0) {
			Write-Host "`n⚠️  Conflictos detectados..." -ForegroundColor Red

			$conflicts = git diff --name-only --diff-filter=U
			$conflicts | ForEach-Object { Write-Host "`n⚠️   $_" -ForegroundColor Red }
			
			# Resolver automáticamente los definidos
			foreach ($file in $oursFiles) {
				if (Test-Path $file) {
					git checkout --ours -- $file
					git add -- $file
					git commit --no-edit
					Write-Host "`n→ ✅ Resuelto automáticamente con ours: $file" -ForegroundColor Green
				}
			}

			# Detectar si aún hay conflictos
			$conflicts = git diff --name-only --diff-filter=U
			if ($conflicts) {
				Write-Host "`n🔧 Archivos restantes en conflicto (resolver manualmente):" -ForegroundColor Yellow
				$conflicts | ForEach-Object { Write-Host "   $_" -ForegroundColor Cyan }
				Write-Host ""
				Read-Host "Presiona ENTER cuando hayas resuelto los conflictos y al pulsar ENTER se hará el add automaticamente"
				git add .
			}else {
				Write-Host "`n✅ En este commit no habia conflictos para resolucion manual" -ForegroundColor Yellow
			}

			# Reanudar rebase sin editor
			Write-Host "`n→ Se va a procesar el siguiente commit de la rama" -ForegroundColor Green
			git -c core.editor="echo" rebase --continue
			
		}

		Write-Host "`n🎉 Rebase finalizado correctamente!" -ForegroundColor Green
                
    } else {
        Write-Host "`n✅ Rebase completado correctamente sin conflictos." -ForegroundColor Green
    }

    Write-Host "`nRecordatorio: tu rama de backup es: $backupBranch" -ForegroundColor Cyan
    Write-Host "Puedes volver a ella con: git switch $backupBranch" -ForegroundColor White
	
	Write-Host "`n`n⚠️No olvides actualizar tus ficher $ourFiles con tus cambios! ya que estos ficheros que han actualizado con los cambios del rebase. Se han 'perdido' tus cambios!!!" -ForegroundColor Red
}

# Instala AD DS y DNS con sus herramientas de administracion (incluye el modulo
# ActiveDirectory de PowerShell). Es idempotente: si ya estan, no hace nada.
$ErrorActionPreference = 'Stop'
try {
    $res = Install-WindowsFeature AD-Domain-Services, DNS -IncludeManagementTools
    if (-not $res.Success) { throw "Install-WindowsFeature no tuvo exito" }
    Write-Output "OK: AD DS y DNS instalados (requiere reinicio: $($res.RestartNeeded))"
}
catch { Write-Output "SCRIPT_ERROR: $($_.Exception.Message)" }

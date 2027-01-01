# Crea el bosque y dominio en el primer DC. No reinicia por su cuenta:
# programa el reinicio para que run-command alcance a devolver el resultado.
param(
    [Parameter(Mandatory)] [string] $DomainName,
    [Parameter(Mandatory)] [string] $NetbiosName,
    [Parameter(Mandatory)] [string] $SafeModePassword
)
$ErrorActionPreference = 'Stop'
try {
    if ((Get-CimInstance Win32_ComputerSystem).DomainRole -ge 4) {
        Write-Output "SKIP: este servidor ya es controlador de dominio"
        return
    }
    $sec = ConvertTo-SecureString $SafeModePassword -AsPlainText -Force
    $res = Install-ADDSForest -DomainName $DomainName -DomainNetbiosName $NetbiosName `
        -InstallDns -SafeModeAdministratorPassword $sec -NoRebootOnCompletion -Force
    if ($res.Status -eq 'Error') { throw $res.Message }
    shutdown.exe /r /t 20 /c "Reinicio tras crear el bosque"
    Write-Output "OK: bosque $DomainName creado, reiniciando en 20 s"
}
catch { Write-Output "SCRIPT_ERROR: $($_.Exception.Message)" }

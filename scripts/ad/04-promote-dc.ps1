# Promueve un servidor ya unido al dominio a controlador de dominio adicional.
param(
    [Parameter(Mandatory)] [string] $DomainName,
    [Parameter(Mandatory)] [string] $NetbiosName,
    [Parameter(Mandatory)] [string] $AdminUser,
    [Parameter(Mandatory)] [string] $Password
)
$ErrorActionPreference = 'Stop'
try {
    if ((Get-CimInstance Win32_ComputerSystem).DomainRole -ge 4) {
        Write-Output "SKIP: este servidor ya es controlador de dominio"
        return
    }
    $sec  = ConvertTo-SecureString $Password -AsPlainText -Force
    $cred = New-Object System.Management.Automation.PSCredential("$NetbiosName\$AdminUser", $sec)
    $res = Install-ADDSDomainController -DomainName $DomainName -Credential $cred `
        -InstallDns -SafeModeAdministratorPassword $sec -NoRebootOnCompletion -Force
    if ($res.Status -eq 'Error') { throw $res.Message }
    shutdown.exe /r /t 20 /c "Reinicio tras promover el DC"
    Write-Output "OK: promovido a controlador de dominio, reiniciando en 20 s"
}
catch { Write-Output "SCRIPT_ERROR: $($_.Exception.Message)" }

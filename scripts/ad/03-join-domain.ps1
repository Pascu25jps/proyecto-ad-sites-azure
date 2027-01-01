# Une el equipo al dominio. Programa el reinicio en lugar de usar -Restart.
param(
    [Parameter(Mandatory)] [string] $DomainName,
    [Parameter(Mandatory)] [string] $NetbiosName,
    [Parameter(Mandatory)] [string] $AdminUser,
    [Parameter(Mandatory)] [string] $Password
)
$ErrorActionPreference = 'Stop'
try {
    $cs = Get-CimInstance Win32_ComputerSystem
    if ($cs.PartOfDomain -and $cs.Domain -eq $DomainName) {
        Write-Output "SKIP: ya esta unido a $DomainName"
        return
    }
    $sec  = ConvertTo-SecureString $Password -AsPlainText -Force
    $cred = New-Object System.Management.Automation.PSCredential("$NetbiosName\$AdminUser", $sec)
    Add-Computer -DomainName $DomainName -Credential $cred -Force
    shutdown.exe /r /t 20 /c "Reinicio tras unir al dominio"
    Write-Output "OK: unido a $DomainName, reiniciando en 20 s"
}
catch { Write-Output "SCRIPT_ERROR: $($_.Exception.Message)" }

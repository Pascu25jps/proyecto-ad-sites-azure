# Ejecutar en cada PC por Bastion, como administrador local.
# Requiere DNS de la VNet actualizado y un DC accesible.
#requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -notin @('PC-LIM-01', 'PC-AQP-01')) { throw 'Ejecutar solo en PC-LIM-01 o PC-AQP-01.' }
$Domain = 'corp.andina.example'
$Computer = Get-CimInstance Win32_ComputerSystem
if ($Computer.PartOfDomain) {
    if ($Computer.Domain -ne $Domain) { throw 'La PC ya pertenece a otro dominio.' }
    Write-Host "La PC ya esta unida a $Domain"
    exit 0
}
Resolve-DnsName '_ldap._tcp.dc._msdcs.corp.andina.example' -Type SRV -ErrorAction Stop | Out-Null
$Credential = Get-Credential -Message 'Cuenta del dominio para unir esta PC (p. ej. ANDINA\Administrator)'
Add-Computer -DomainName $Domain -Credential $Credential -Restart -Force

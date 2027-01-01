# Ejecutar en DC-AQP-01 por Bastion. Reinicia al terminar.
# Requiere que su DNS ya apunte a 10.0.0.100.
#requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC-AQP-01') { throw 'Ejecutar solo en DC-AQP-01.' }
$Domain = 'corp.andina.example'
if ((Get-CimInstance Win32_ComputerSystem).PartOfDomain) {
    if ((Get-CimInstance Win32_ComputerSystem).Domain -ne $Domain) { throw 'Ya pertenece a otro dominio.' }
    Write-Host 'DC-AQP-01 ya pertenece al dominio.'
    exit 0
}
Resolve-DnsName '_ldap._tcp.dc._msdcs.corp.andina.example' -Type SRV -ErrorAction Stop | Out-Null
$Credential = Get-Credential -Message 'Cuenta del dominio con permisos para unir DC-AQP-01 (p. ej. ANDINA\Administrator)'
Add-Computer -DomainName $Domain -Credential $Credential -Restart -Force

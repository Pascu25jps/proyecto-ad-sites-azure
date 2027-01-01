# Ejecutar en DC-LIM-01 DESPUES del reinicio del bosque.
#requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC-LIM-01') { throw 'Ejecutar solo en DC-LIM-01.' }
Import-Module ActiveDirectory
Import-Module DnsServer
if ((Get-ADDomain).DNSRoot -ne 'corp.andina.example') { throw 'El dominio no coincide.' }
# Azure DNS para resolucion externa desde redes Azure. No requiere NAT en el DC.
$Forwarder = '168.63.129.16'
$Existing = @(Get-DnsServerForwarder).IPAddress | ForEach-Object { $_.IPAddressToString }
if ($Forwarder -notin $Existing) { Add-DnsServerForwarder -IPAddress $Forwarder }
Resolve-DnsName -Name '_ldap._tcp.dc._msdcs.corp.andina.example' -Type SRV -Server 127.0.0.1 | Select-Object Name,NameTarget,Port
Write-Host 'DNS del DC principal validado.'

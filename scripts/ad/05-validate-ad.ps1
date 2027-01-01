# Ejecutar en un DC con privilegios de administrador de dominio.
# Comprobar tambien nltest /dsgetsite en cada PC.
#requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
Import-Module DnsServer
$Domain = 'corp.andina.example'
if ((Get-ADDomain).DNSRoot -ne $Domain) { throw 'Dominio inesperado.' }
Write-Host '=== Controladores y Sites ==='
$DCs = @(Get-ADDomainController -Filter * | Select-Object HostName,IPv4Address,Site)
$DCs | Format-Table -AutoSize
if ($DCs.Count -ne 2) { throw "Se esperaban 2 DC; se encontraron $($DCs.Count)." }
foreach ($Expected in @(@{ Name='DC-LIM-01'; Site='LIM-HQ' },@{ Name='DC-AQP-01'; Site='AQP-BRANCH' })) {
    $D = $DCs | Where-Object { $_.HostName -like "$($Expected.Name).*" }
    if (-not $D -or $D.Site -ne $Expected.Site) { throw "Site incorrecto para $($Expected.Name)." }
}
Write-Host '=== SRV de AD DNS en cada DC ==='
foreach ($IP in @('10.0.0.100','20.0.0.100')) {
    Resolve-DnsName -Server $IP -Name "_ldap._tcp.dc._msdcs.$Domain" -Type SRV -ErrorAction Stop |
        Select-Object @{N='DnsServer';E={$IP}},NameTarget,Port
}
Write-Host '=== Replicacion ==='
& repadmin.exe /replsummary
if ($LASTEXITCODE -ne 0) { throw "repadmin fallo ($LASTEXITCODE)." }
& repadmin.exe /showrepl /errorsonly
if ($LASTEXITCODE -ne 0) { throw "repadmin showrepl fallo ($LASTEXITCODE)." }
Write-Host '=== Prueba de DCs ==='
& dcdiag.exe /test:Advertising /test:DNS /test:Replications
if ($LASTEXITCODE -ne 0) { Write-Warning "dcdiag informo errores ($LASTEXITCODE); revisar detalles antes de cerrar la fase." }
Write-Host '=== Equipos cliente (consultar desde el DC) ==='
Get-ADComputer -Filter "Name -eq 'PC-LIM-01' -or Name -eq 'PC-AQP-01'" | Select-Object Name,Enabled
Write-Host 'En CADA PC ejecutar: nltest /dsgetsite; nltest /dsgetdc:corp.andina.example; Test-ComputerSecureChannel'

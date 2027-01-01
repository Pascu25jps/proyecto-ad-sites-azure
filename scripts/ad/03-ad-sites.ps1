# Ejecutar en DC-LIM-01 o DC-AQP-01 como administrador del dominio,
# una vez que ambos DC se hayan promovido y replicado.
#requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
$Domain = (Get-ADDomain).DNSRoot
if ($Domain -ne 'corp.andina.example') { throw "Dominio inesperado: $Domain" }
$Sites = @('LIM-HQ', 'AQP-BRANCH')
foreach ($Name in $Sites) {
    if (-not (Get-ADReplicationSite -Identity $Name -ErrorAction SilentlyContinue)) {
        New-ADReplicationSite -Name $Name | Out-Null
    }
}
$Subnets = @(
    @{ Prefix = '10.0.0.0/24'; Site = 'LIM-HQ' },
    @{ Prefix = '10.0.2.0/24'; Site = 'LIM-HQ' },
    @{ Prefix = '20.0.0.0/24'; Site = 'AQP-BRANCH' }
)
foreach ($Item in $Subnets) {
    $Current = Get-ADReplicationSubnet -Identity $Item.Prefix -ErrorAction SilentlyContinue
    if (-not $Current) { New-ADReplicationSubnet -Name $Item.Prefix -Site $Item.Site | Out-Null }
    else { Set-ADReplicationSubnet -Identity $Item.Prefix -Site $Item.Site }
}
$LinkName = 'LIM-HQ-to-AQP-BRANCH'
$Link = Get-ADReplicationSiteLink -Identity $LinkName -ErrorAction SilentlyContinue
if (-not $Link) {
    New-ADReplicationSiteLink -Name $LinkName -SitesIncluded $Sites -Cost 100 -ReplicationFrequencyInMinutes 15 | Out-Null
} else {
    Set-ADReplicationSiteLink -Identity $LinkName -SitesIncluded $Sites -Cost 100 -ReplicationFrequencyInMinutes 15
}
# Mover objetos de servidor entre Sites sin alterar NTDS Settings.
$Config = (Get-ADRootDSE).configurationNamingContext
foreach ($Pair in @(@{ DC='DC-LIM-01'; Site='LIM-HQ' }, @{ DC='DC-AQP-01'; Site='AQP-BRANCH' })) {
    $Server = Get-ADObject -SearchBase "CN=Sites,$Config" -LDAPFilter "(&(objectClass=server)(cn=$($Pair.DC)))" -ErrorAction Stop
    if (@($Server).Count -ne 1) { throw "No se encontro un objeto de servidor unico para $($Pair.DC)." }
    $Destination = "CN=Servers,CN=$($Pair.Site),CN=Sites,$Config"
    if ($Server.DistinguishedName -notlike "*,$Destination") {
        Move-ADObject -Identity $Server.DistinguishedName -TargetPath $Destination
    }
}
Get-ADReplicationSite -Filter * | Select-Object Name
Get-ADReplicationSiteLink -Identity $LinkName | Select-Object Name,Cost,ReplicationFrequencyInMinutes

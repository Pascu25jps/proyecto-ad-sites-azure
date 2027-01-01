# Crea Sites, subnets y Site Link, y mueve cada DC a su Site. Se ejecuta en el primer DC.
# run-command corre como SYSTEM, asi que se pasan credenciales explicitas de administrador de dominio.
param(
    [Parameter(Mandatory)] [string] $NetbiosName,
    [Parameter(Mandatory)] [string] $AdminUser,
    [Parameter(Mandatory)] [string] $Password
)
$ErrorActionPreference = 'Stop'

# Diseno: Site -> subnets. Debe coincidir con docs/arquitectura.md
$siteLima     = 'LIM-HQ'
$siteArequipa = 'AQP-BRANCH'
$subnets = @(
    @{ Name = '10.0.0.0/24'; Site = $siteLima },      # servidores Lima
    @{ Name = '10.0.2.0/24'; Site = $siteLima },      # clientes Lima
    @{ Name = '20.0.0.0/24'; Site = $siteArequipa }   # Arequipa
)
$siteLink = "$siteLima-to-$siteArequipa"
$dcs = @(
    @{ Name = 'DC-LIM-01'; Site = $siteLima },
    @{ Name = 'DC-AQP-01'; Site = $siteArequipa }
)

try {
    $sec  = ConvertTo-SecureString $Password -AsPlainText -Force
    $cred = New-Object System.Management.Automation.PSCredential("$NetbiosName\$AdminUser", $sec)

    foreach ($s in @($siteLima, $siteArequipa)) {
        if (-not (Get-ADReplicationSite -Filter "Name -eq '$s'" -Credential $cred)) {
            New-ADReplicationSite -Name $s -Credential $cred
            Write-Output "Site creado: $s"
        } else { Write-Output "Site ya existe: $s" }
    }

    foreach ($n in $subnets) {
        if (-not (Get-ADReplicationSubnet -Filter "Name -eq '$($n.Name)'" -Credential $cred)) {
            New-ADReplicationSubnet -Name $n.Name -Site $n.Site -Credential $cred
            Write-Output "Subnet creada: $($n.Name) -> $($n.Site)"
        } else { Write-Output "Subnet ya existe: $($n.Name)" }
    }

    if (-not (Get-ADReplicationSiteLink -Filter "Name -eq '$siteLink'" -Credential $cred)) {
        New-ADReplicationSiteLink -Name $siteLink -SitesIncluded $siteLima, $siteArequipa `
            -Cost 100 -ReplicationFrequencyInMinutes 15 -InterSiteTransportProtocol IP -Credential $cred
        Write-Output "Site Link creado: $siteLink"
    } else { Write-Output "Site Link ya existe: $siteLink" }

    foreach ($d in $dcs) {
        $actual = (Get-ADDomainController -Identity $d.Name -Credential $cred).Site
        if ($actual -ne $d.Site) {
            Move-ADDirectoryServer -Identity $d.Name -Site $d.Site -Credential $cred
            Write-Output "DC movido: $($d.Name) -> $($d.Site)"
        } else { Write-Output "DC ya esta en su Site: $($d.Name) -> $($d.Site)" }
    }

    Write-Output "--- RESULTADO ---"
    Get-ADReplicationSubnet -Filter * -Credential $cred | ForEach-Object { "SUBNET $($_.Name) -> $(($_.Site -split ',')[0] -replace 'CN=')" }
    Get-ADDomainController -Filter * -Credential $cred | ForEach-Object { "DC $($_.Name) -> $($_.Site)" }
    Write-Output "OK: sites configurados"
}
catch { Write-Output "SCRIPT_ERROR: $($_.Exception.Message)" }

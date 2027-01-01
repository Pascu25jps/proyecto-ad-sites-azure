# Ejecutar en DC-AQP-01 cuando ya se reinicio unido al dominio.
# Se reinicia al promoverse.
#requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
if ($env:COMPUTERNAME -ne 'DC-AQP-01') { throw 'Ejecutar solo en DC-AQP-01.' }
$Domain = 'corp.andina.example'
$Computer = Get-CimInstance Win32_ComputerSystem
if (-not $Computer.PartOfDomain -or $Computer.Domain -ne $Domain) { throw 'El equipo debe estar unido a corp.andina.example.' }
if (Get-Service NTDS -ErrorAction SilentlyContinue) {
    Write-Host 'NTDS ya esta instalado; compruebe Get-ADDomainController antes de repetir.'
    exit 0
}
Import-Module ServerManager
Install-WindowsFeature AD-Domain-Services,DNS -IncludeManagementTools | Out-Null
Import-Module ADDSDeployment
$Credential = Get-Credential -Message 'Cuenta de Domain Admin (ANDINA\Administrator)'
$Dsrm = Read-Host 'Contrasena DSRM para DC-AQP-01' -AsSecureString
Install-ADDSDomainController -DomainName $Domain -Credential $Credential `
    -InstallDns -SiteName 'Default-First-Site-Name' `
    -SafeModeAdministratorPassword $Dsrm -Force

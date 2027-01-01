# Ejecutar en DC-LIM-01 desde una sesion PowerShell elevada por Bastion.
# Crea el bosque. La maquina se reinicia.
#requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$Domain = 'corp.andina.example'
if ($env:COMPUTERNAME -ne 'DC-LIM-01') { throw 'Este script solo se ejecuta en DC-LIM-01.' }
Import-Module ServerManager
Install-WindowsFeature AD-Domain-Services,DNS -IncludeManagementTools | Out-Null
Import-Module ADDSDeployment
if (Get-Service NTDS -ErrorAction SilentlyContinue) {
    Write-Host 'NTDS ya existe. Verifique el dominio; no se intentara recrear el bosque.'
    exit 0
}
$Dsrm = Read-Host 'Contrasena DSRM (no se mostrara)' -AsSecureString
Write-Host "Creando bosque $Domain. El servidor se reiniciara."
Install-ADDSForest -DomainName $Domain -DomainNetbiosName 'ANDINA' `
    -InstallDns -SafeModeAdministratorPassword $Dsrm -Force

# Ejecutar en cada VM antes de iniciar promociones/uniones.
# Pruebas de red TCP orientativas. No modifica nada.
$Targets = @('10.0.0.100','20.0.0.100')
$Ports = @(53,88,135,389,445,464,3268,9389)
foreach ($IP in $Targets) {
    foreach ($Port in $Ports) {
        $Ok = Test-NetConnection -ComputerName $IP -Port $Port -InformationLevel Quiet -WarningAction SilentlyContinue
        [pscustomobject]@{ Desde=$env:COMPUTERNAME; Hacia=$IP; TCP=$Port; Abierto=$Ok }
    }
}
# Antes de instalar AD, es normal que muchos puertos aparezcan cerrados.

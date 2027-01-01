# Forwarder del DNS del DC hacia el DNS de la plataforma Azure (168.63.129.16).
# Es una IP interna de Azure: resuelve internet sin necesitar salida publica,
# asi que sirve incluso en subnets sin NAT. Idempotente.
$ErrorActionPreference = 'Stop'
try {
    $fw = '168.63.129.16'
    $actuales = @(Get-DnsServerForwarder).IPAddress | ForEach-Object { $_.IPAddressToString }
    if ($actuales -contains $fw) {
        Write-Output "SKIP: el forwarder $fw ya existe"
    } else {
        Add-DnsServerForwarder -IPAddress $fw | Out-Null
        Write-Output "OK: forwarder $fw agregado"
    }
}
catch { Write-Output "SCRIPT_ERROR: $($_.Exception.Message)" }

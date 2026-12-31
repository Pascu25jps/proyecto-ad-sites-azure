// Red (VNets, subnets, NSGs, NAT, peering, Bastion), Key Vault y VMs.
// Ambito: grupo de recursos. La configuracion de AD se hace despues con scripts.

targetScope = 'resourceGroup'

@description('Region de la sede Lima')
param locationLim string = 'brazilsouth'

@description('Region de la sede Arequipa')
param locationAqp string = 'chilecentral'

@description('Entorno, usado en los nombres de los recursos')
@minLength(2)
@maxLength(8)
param env string = 'prod'

@description('Etiquetas aplicadas a todos los recursos')
param tags object = {
  workload: 'andina-adsites'
  environment: env
  owner: 'pascu25jps'
}

@description('DNS de vnet-lim-<env>. Vacio hasta crear el bosque; luego las IPs de los DCs')
param dnsServersLim array = []

@description('DNS de vnet-aqp-<env>. Vacio hasta crear el bosque; luego las IPs de los DCs')
param dnsServersAqp array = []

@description('Desplegar el Bastion. Poner false en sesiones de pruebas por run-command: ahorra ~12 min y su costo')
param deployBastion bool = true

@description('Usuario administrador local de las VMs')
param adminUsername string = 'adm.andina'

@secure()
@description('Contrasena de administrador. Llega por variable de entorno, nunca en el repo')
param adminPassword string

@description('Object ID de quien despliega (az ad signed-in-user show --query id -o tsv)')
param deployerObjectId string

@description('Tamano de VM en Lima. Verificar disponibilidad con az vm list-skus')
param vmSizeLim string = 'Standard_D2s_v4'

@description('Tamano de VM en Arequipa. Verificar disponibilidad con az vm list-skus')
param vmSizeAqp string = 'Standard_B2s_v2'

module lim 'modules/network-lim.bicep' = {
  name: 'network-lim'
  params: {
    location: locationLim
    env: env
    tags: tags
    dnsServers: dnsServersLim
  }
}

module aqp 'modules/network-aqp.bicep' = {
  name: 'network-aqp'
  params: {
    location: locationAqp
    env: env
    tags: tags
    dnsServers: dnsServersAqp
  }
}

module peering 'modules/peering.bicep' = {
  name: 'peering'
  params: {
    vnetLimName: lim.outputs.vnetName
    vnetAqpName: aqp.outputs.vnetName
  }
}

module bastion 'modules/bastion.bicep' = if (deployBastion) {
  name: 'bastion'
  params: {
    location: locationLim
    env: env
    tags: tags
    subnetId: lim.outputs.bastionSubnetId
  }
}

module keyVault 'modules/keyvault.bicep' = {
  name: 'keyvault'
  params: {
    location: locationLim
    tags: tags
    deployerObjectId: deployerObjectId
    adminPassword: adminPassword
  }
}

module vms 'modules/vms.bicep' = {
  name: 'vms'
  params: {
    tags: tags
    adminUsername: adminUsername
    adminPassword: adminPassword
    vms: [
      {
        name: 'DC-LIM-01'
        location: locationLim
        size: vmSizeLim
        subnetId: '${lim.outputs.vnetId}/subnets/snet-lim-servers'
        privateIp: '10.0.0.100'
      }
      {
        name: 'PC-LIM-01'
        location: locationLim
        size: vmSizeLim
        subnetId: '${lim.outputs.vnetId}/subnets/snet-lim-clients'
        privateIp: '10.0.2.10'
      }
      {
        name: 'DC-AQP-01'
        location: locationAqp
        size: vmSizeAqp
        subnetId: '${aqp.outputs.vnetId}/subnets/snet-aqp'
        privateIp: '20.0.0.100'
      }
      {
        name: 'PC-AQP-01'
        location: locationAqp
        size: vmSizeAqp
        subnetId: '${aqp.outputs.vnetId}/subnets/snet-aqp'
        privateIp: '20.0.0.10'
      }
    ]
  }
}

output natPublicIp string = lim.outputs.natPublicIp
output bastionName string = deployBastion ? bastion!.outputs.name : 'no desplegado'
output keyVaultName string = keyVault.outputs.vaultName
output vmNames array = vms.outputs.vmNames

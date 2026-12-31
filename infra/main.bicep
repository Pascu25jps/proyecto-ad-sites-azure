// Etapa de red: VNets, subnets, NSGs, NAT, peering y Bastion.
// Ambito: grupo de recursos. Las VMs y Key Vault llegan en la fase 3.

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

module bastion 'modules/bastion.bicep' = {
  name: 'bastion'
  params: {
    location: locationLim
    env: env
    tags: tags
    subnetId: lim.outputs.bastionSubnetId
  }
}

output natPublicIp string = lim.outputs.natPublicIp
output bastionName string = bastion.outputs.name

// Sede Arequipa: VNet con una subnet (DC-AQP-01 y PC-AQP-01), sin NAT y sin salida a internet.

@description('Region de la sede Arequipa')
param location string

@description('Entorno, usado en los nombres (ej. prod, dev)')
param env string

@description('Etiquetas aplicadas a todos los recursos')
param tags object = {}

@description('DNS de la VNet. Vacio = DNS de Azure (antes de crear el bosque de AD)')
param dnsServers array = []

@description('Prefijo de la subnet del Bastion (esta en vnet-lim-<env>, llega por peering)')
param bastionSubnetPrefix string = '10.0.1.0/26'

module nsg 'nsg.bicep' = {
  name: 'nsg-aqp'
  params: {
    name: 'nsg-snet-aqp-${env}'
    location: location
    bastionSubnetPrefix: bastionSubnetPrefix
    tags: tags
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: 'vnet-aqp-${env}'
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        '20.0.0.0/16'
      ]
    }
    dhcpOptions: empty(dnsServers) ? null : {
      dnsServers: dnsServers
    }
    subnets: [
      {
        name: 'snet-aqp'
        properties: {
          addressPrefix: '20.0.0.0/24'
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: nsg.outputs.id
          }
        }
      }
    ]
  }
}

output vnetName string = vnet.name
output vnetId string = vnet.id

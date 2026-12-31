// Sede Lima: VNet, 3 subnets, NSGs y NAT Gateway (solo para la subnet de clientes).

@description('Region de la sede Lima')
param location string

@description('Entorno, usado en los nombres (ej. prod, dev)')
param env string

@description('Etiquetas aplicadas a todos los recursos')
param tags object = {}

@description('DNS de la VNet. Vacio = DNS de Azure (antes de crear el bosque de AD)')
param dnsServers array = []

@description('Prefijo de AzureBastionSubnet')
param bastionSubnetPrefix string = '10.0.1.0/26'

// ---- NSGs ----
module nsgServers 'nsg.bicep' = {
  name: 'nsg-lim-servers'
  params: {
    name: 'nsg-snet-lim-servers-${env}'
    location: location
    bastionSubnetPrefix: bastionSubnetPrefix
    tags: tags
  }
}

module nsgClients 'nsg.bicep' = {
  name: 'nsg-lim-clients'
  params: {
    name: 'nsg-snet-lim-clients-${env}'
    location: location
    bastionSubnetPrefix: bastionSubnetPrefix
    tags: tags
  }
}

// ---- NAT Gateway ----
resource natIp 'Microsoft.Network/publicIPAddresses@2023-11-01' = {
  name: 'pip-natgw-lim-${env}'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource natGateway 'Microsoft.Network/natGateways@2023-11-01' = {
  name: 'natgw-lim-${env}'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    idleTimeoutInMinutes: 10
    publicIpAddresses: [
      {
        id: natIp.id
      }
    ]
  }
}

// ---- VNet ----
resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: 'vnet-lim-${env}'
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
    dhcpOptions: empty(dnsServers) ? null : {
      dnsServers: dnsServers
    }
    subnets: [
      {
        // DC-LIM-01: sin NAT, sin salida a internet
        name: 'snet-lim-servers'
        properties: {
          addressPrefix: '10.0.0.0/24'
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: nsgServers.outputs.id
          }
        }
      }
      {
        // Nombre obligatorio. Sin NSG a proposito (ver docs/arquitectura.md)
        name: 'AzureBastionSubnet'
        properties: {
          addressPrefix: bastionSubnetPrefix
        }
      }
      {
        // PC-LIM-01: unica subnet con salida a internet, a traves del NAT
        name: 'snet-lim-clients'
        properties: {
          addressPrefix: '10.0.2.0/24'
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: nsgClients.outputs.id
          }
          natGateway: {
            id: natGateway.id
          }
        }
      }
    ]
  }
}

output vnetName string = vnet.name
output vnetId string = vnet.id
output bastionSubnetId string = '${vnet.id}/subnets/AzureBastionSubnet'
output natPublicIp string = natIp.properties.ipAddress

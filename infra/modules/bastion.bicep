// Azure Bastion (SKU Basic) en vnet-lim-<env>. Alcanza tambien las VMs de vnet-aqp-<env> por peering.

param location string

@description('Entorno, usado en los nombres (ej. prod, dev)')
param env string

@description('Etiquetas aplicadas a todos los recursos')
param tags object = {}

@description('ID de AzureBastionSubnet')
param subnetId string

resource bastionIp 'Microsoft.Network/publicIPAddresses@2023-11-01' = {
  name: 'pip-bastion-lim-${env}'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource bastion 'Microsoft.Network/bastionHosts@2023-11-01' = {
  name: 'bastion-lim-${env}'
  location: location
  tags: tags
  sku: {
    name: 'Basic'
  }
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig'
        properties: {
          subnet: {
            id: subnetId
          }
          publicIPAddress: {
            id: bastionIp.id
          }
        }
      }
    ]
  }
}

output name string = bastion.name

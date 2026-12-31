// NSG reutilizable: RDP solo desde la subnet del Bastion.
// El resto del trafico interno (AD, DNS, replicacion) lo permiten las
// reglas por defecto de Azure (AllowVnetInBound), que incluyen VNets en peering.

@description('Nombre del NSG')
param name string

@description('Region del NSG')
param location string

@description('Prefijo de la subnet del Bastion, unico origen permitido para RDP')
param bastionSubnetPrefix string

@description('Etiquetas del recurso')
param tags object = {}

resource nsg 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'Allow-RDP-From-Bastion'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: bastionSubnetPrefix
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
      {
        // Evita el movimiento lateral por RDP entre VMs.
        name: 'Deny-RDP-Other'
        properties: {
          priority: 200
          direction: 'Inbound'
          access: 'Deny'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
    ]
  }
}

output id string = nsg.id

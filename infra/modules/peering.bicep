// Peering global entre vnet-lim-<env> y vnet-aqp-<env>. Se crea en AMBOS sentidos.

param vnetLimName string
param vnetAqpName string

resource vnetLim 'Microsoft.Network/virtualNetworks@2023-11-01' existing = {
  name: vnetLimName
}

resource vnetAqp 'Microsoft.Network/virtualNetworks@2023-11-01' existing = {
  name: vnetAqpName
}

resource limToAqp 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-11-01' = {
  parent: vnetLim
  name: 'lim-to-aqp'
  properties: {
    remoteVirtualNetwork: {
      id: vnetAqp.id
    }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    allowGatewayTransit: false
    useRemoteGateways: false
  }
}

resource aqpToLim 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-11-01' = {
  parent: vnetAqp
  name: 'aqp-to-lim'
  properties: {
    remoteVirtualNetwork: {
      id: vnetLim.id
    }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    allowGatewayTransit: false
    useRemoteGateways: false
  }
}

// Crea las VMs Windows a partir de una lista. Sin IP publica; IP privada estatica.

@description('Lista de VMs: name, location, size, subnetId, privateIp')
param vms array

@description('Usuario administrador local')
param adminUsername string

@secure()
@description('Contrasena de administrador')
param adminPassword string

@description('Etiquetas aplicadas a todos los recursos')
param tags object = {}

resource nic 'Microsoft.Network/networkInterfaces@2023-11-01' = [for vm in vms: {
  name: 'nic-${vm.name}'
  location: vm.location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: vm.subnetId
          }
          privateIPAllocationMethod: 'Static'
          privateIPAddress: vm.privateIp
        }
      }
    ]
  }
}]

resource virtualMachine 'Microsoft.Compute/virtualMachines@2024-03-01' = [for (vm, i) in vms: {
  name: vm.name
  location: vm.location
  tags: tags
  properties: {
    hardwareProfile: {
      vmSize: vm.size
    }
    osProfile: {
      computerName: vm.name
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        provisionVMAgent: true
        enableAutomaticUpdates: true
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-datacenter-g2'
        version: 'latest'
      }
      osDisk: {
        name: 'osdisk-${vm.name}'
        createOption: 'FromImage'
        deleteOption: 'Delete'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic[i].id
          properties: {
            deleteOption: 'Delete'
          }
        }
      ]
    }
  }
}]

output vmNames array = [for (vm, i) in vms: virtualMachine[i].name]

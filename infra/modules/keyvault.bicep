// Key Vault que guarda la contrasena de administrador de las VMs.
// La contrasena NUNCA esta en el repo: llega como parametro seguro en el despliegue.

@description('Region del Key Vault')
param location string

@description('Etiquetas aplicadas a todos los recursos')
param tags object = {}

@description('Object ID de quien despliega. Recibe permiso para leer secretos')
param deployerObjectId string

@secure()
@description('Contrasena de administrador de las VMs')
param adminPassword string

// Nombre global unico, entre 3 y 24 caracteres: kv-andina-<13 caracteres>
var vaultName = 'kv-andina-${uniqueString(resourceGroup().id)}'

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: vaultName
  location: location
  tags: tags
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    // Politicas de acceso en lugar de RBAC: no exigen permisos para asignar roles.
    enableRbacAuthorization: false
    accessPolicies: [
      {
        tenantId: subscription().tenantId
        objectId: deployerObjectId
        permissions: {
          secrets: [
            'get'
            'list'
            'set'
          ]
        }
      }
    ]
    enableSoftDelete: true
    softDeleteRetentionInDays: 7
  }
}

resource secret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  parent: vault
  name: 'adminPassword'
  properties: {
    value: adminPassword
  }
}

output vaultName string = vault.name
output secretName string = secret.name

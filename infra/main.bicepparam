using './main.bicep'

param locationLim = 'brazilsouth'
param locationAqp = 'chilecentral'
param env = 'prod'

// scripts/deploy.sh exporta DEPLOY_BASTION. Un .bicepparam no admite parametros en linea.
param deployBastion = bool(readEnvironmentVariable('DEPLOY_BASTION', 'true'))

// Los secretos llegan por variables de entorno: scripts/deploy.sh las define.
param adminPassword = readEnvironmentVariable('ADMIN_PASSWORD')
param deployerObjectId = readEnvironmentVariable('DEPLOYER_OBJECT_ID')

// Fase de red y VMs: dejar vacio (DNS de Azure).
// Despues de crear el bosque de AD, cambiar a:
//   param dnsServersLim = ['10.0.0.100', '20.0.0.100']
//   param dnsServersAqp = ['20.0.0.100', '10.0.0.100']
param dnsServersLim = []
param dnsServersAqp = []

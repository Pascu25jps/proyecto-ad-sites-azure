using './main.bicep'

param locationLim = 'brazilsouth'
param locationAqp = 'chilecentral'
param env = 'prod'

// scripts/deploy.sh exporta DEPLOY_BASTION. Un .bicepparam no admite parametros en linea.
param deployBastion = bool(readEnvironmentVariable('DEPLOY_BASTION', 'true'))

// Los secretos llegan por variables de entorno: scripts/deploy.sh las define.
param adminPassword = readEnvironmentVariable('ADMIN_PASSWORD')
param deployerObjectId = readEnvironmentVariable('DEPLOYER_OBJECT_ID')

// DNS de las VNets. Por defecto usa el DNS de Azure.
// configure-ad.sh establece los valores durante cada etapa.
param dnsServersLim = json(readEnvironmentVariable('DNS_LIM', '[]'))
param dnsServersAqp = json(readEnvironmentVariable('DNS_AQP', '[]'))


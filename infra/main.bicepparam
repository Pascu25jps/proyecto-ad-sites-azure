using './main.bicep'

param locationLim = 'brazilsouth'
param locationAqp = 'chilecentral'
param env = 'prod'

// Fase de red: dejar vacio (DNS de Azure).
// Despues de crear el bosque de AD, cambiar a:
//   param dnsServersLim = ['10.0.0.100', '20.0.0.100']
//   param dnsServersAqp = ['20.0.0.100', '10.0.0.100']
param dnsServersLim = []
param dnsServersAqp = []

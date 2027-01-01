#!/usr/bin/env bash
# Un solo comando: infraestructura de Azure + Active Directory completo.
# Uso:  ./scripts/up.sh
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
SECONDS=0

"$DIR/deploy.sh"
"$DIR/configure-ad.sh"

echo
echo "Entorno completo en $((SECONDS/60)) min $((SECONDS%60)) s."

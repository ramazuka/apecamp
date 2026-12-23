#!/usr/bin/env bash
# Levanta OmniRoute en una sesión cloud de Claude Code y conecta OpenRouter.
# La API key de OpenRouter la inyecta el proxy del entorno (network secret de openrouter.ai),
# por eso aquí se usa una key de relleno.
set -euo pipefail

command -v omniroute >/dev/null || npm install -g omniroute@3.8.52

mkdir -p ~/.omniroute
touch ~/.omniroute/.env
grep -q '^REQUIRE_API_KEY=' ~/.omniroute/.env || echo 'REQUIRE_API_KEY=false' >> ~/.omniroute/.env
grep -q '^OMNIROUTE_SERVER_HOST=' ~/.omniroute/.env || echo 'OMNIROUTE_SERVER_HOST=127.0.0.1' >> ~/.omniroute/.env

# El fetch de Node solo usa el proxy del entorno con NODE_USE_ENV_PROXY=1
export NODE_USE_ENV_PROXY=1 NODE_NO_WARNINGS=1
export NODE_EXTRA_CA_CERTS="${NODE_EXTRA_CA_CERTS:-/root/.ccr/ca-bundle.crt}"

if ! curl -sf -m 3 http://127.0.0.1:20128/api/health >/dev/null; then
  nohup omniroute serve --no-open --headless --no-tray > ~/.omniroute/serve.log 2>&1 &
  for _ in $(seq 1 40); do
    curl -sf -m 3 http://127.0.0.1:20128/api/health >/dev/null && break
    sleep 2
  done
fi

if ! omniroute providers list 2>/dev/null | grep -q openrouter; then
  echo -n 'sk-or-v1-proxy-injected' | omniroute providers add openrouter --name openrouter --credential-stdin --yes
fi

omniroute providers test openrouter
echo "OmniRoute listo en http://127.0.0.1:20128/v1"

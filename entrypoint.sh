#!/bin/sh
set -e

# The platform routes external traffic to a single port $PORT (default 8080).
# BANTO_ROLE picks which listener binds it; the other binds an unreachable
# internal port. Both roles run this same image, sharing the DB + sekisho.
export RELX_REPLACE_OS_VARS=true
: "${PORT:=8080}"
: "${BANTO_ROLE:=dashboard}"
: "${EMBEDDING_DIM:=1536}"
: "${BANTO_NAMESPACE:=banto}"
: "${BANTO_MODEL:=claude-sonnet-4-6}"
: "${EMBED_MODEL:=text-embedding-3-small}"
: "${BANTO_DB_TLS:=bound}"
: "${BANTO_DB_TIMEOUT:=60000}"

# bound: TLS without a certificate check (Clever's add-on certificate does not
# verify), the server proven instead by SCRAM bound to the TLS session.
case "$BANTO_DB_TLS" in
    bound) BANTO_DB_TLS_OPTS='ssl => true, ssl_options => [{verify, verify_none}], auth => [scram_sha_256], channel_binding => require' ;;
    off) BANTO_DB_TLS_OPTS='ssl => false' ;;
    *) echo "BANTO_DB_TLS must be bound or off, got: $BANTO_DB_TLS" >&2; exit 1 ;;
esac

if [ "$BANTO_ROLE" = "mcp" ]; then
    MCP_PORT="$PORT"
    NOVA_PORT=8079
else
    NOVA_PORT="$PORT"
    MCP_PORT=8079
fi

export PORT BANTO_ROLE EMBEDDING_DIM BANTO_NAMESPACE BANTO_MODEL EMBED_MODEL BANTO_DB_TLS_OPTS BANTO_DB_TIMEOUT NOVA_PORT MCP_PORT

exec /app/bin/banto foreground

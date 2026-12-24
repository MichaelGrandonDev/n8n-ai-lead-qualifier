#!/usr/bin/env bash
# QA smoke tests para el webhook de calificación de leads.
#
# Uso:
#   ./scripts/test-webhook.sh                                   # usa http://localhost:5678/webhook-test/lead-intake
#   ./scripts/test-webhook.sh http://localhost:5678/webhook/lead-intake
#   ./scripts/test-webhook.sh https://tu-n8n.com/webhook/lead-intake
#
# Escenarios:
#   1. Lead caliente  -> espera HTTP 200 y status "ok"
#   2. Lead tibio     -> espera HTTP 200 y status "ok"
#   3. Email inválido -> espera HTTP 400 y status "error"
#
# Sale con código 0 si todos pasan, 1 si alguno falla (apto para CI).

set -u

URL="${1:-${WEBHOOK_URL:-http://localhost:5678/webhook-test/lead-intake}}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$SCRIPT_DIR/../sample-data"
TIMEOUT="${TIMEOUT:-45}"

if ! command -v curl >/dev/null 2>&1; then
  echo "Error: curl no está instalado." >&2
  exit 2
fi

PASS=0
FAIL=0
TMP_BODY="$(mktemp)"
trap 'rm -f "$TMP_BODY"' EXIT

run_case() {
  local title="$1" file="$2" expected_code="$3" expected_status="$4"
  local code curl_exit

  printf '\n▶ %s\n  POST %s\n  payload: %s\n' "$title" "$URL" "$(basename "$file")"

  code="$(curl -sS -o "$TMP_BODY" -w '%{http_code}' \
    --max-time "$TIMEOUT" \
    -X POST "$URL" \
    -H 'Content-Type: application/json' \
    --data-binary "@$file" 2>/dev/null)"
  curl_exit=$?

  if [ "$curl_exit" -ne 0 ]; then
    echo "  ✖ No se pudo conectar (curl exit $curl_exit). ¿Está n8n corriendo y el webhook escuchando?"
    FAIL=$((FAIL + 1))
    return
  fi

  local body
  body="$(cat "$TMP_BODY")"
  echo "  HTTP: $code (esperado $expected_code)"
  echo "  Respuesta: $body"

  if [ "$code" = "$expected_code" ] && printf '%s' "$body" | grep -q "\"status\"[[:space:]]*:[[:space:]]*\"$expected_status\""; then
    echo "  ✔ PASS"
    PASS=$((PASS + 1))
  else
    echo "  ✖ FAIL (se esperaba HTTP $expected_code con status \"$expected_status\")"
    FAIL=$((FAIL + 1))
  fi
}

echo "QA smoke tests · Calificación de leads con IA"
echo "Webhook: $URL"

run_case "Caso 1 · Lead caliente"  "$DATA_DIR/test-payload-hot.json"     200 ok
run_case "Caso 2 · Lead tibio"     "$DATA_DIR/test-payload-warm.json"    200 ok
run_case "Caso 3 · Email inválido" "$DATA_DIR/test-payload-invalid.json" 400 error

printf '\n──────────────────────────────\n'
printf 'Resultado: %d PASS · %d FAIL\n' "$PASS" "$FAIL"

[ "$FAIL" -eq 0 ]

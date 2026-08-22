#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FAIL=0

echo "== Dependency inventory (mobile direct deps) =="
awk '
  /^dependencies:/{in_deps=1; next}
  /^dev_dependencies:/{in_deps=0}
  /^flutter:/{in_deps=0}
  in_deps && /^  [a-z0-9_]+:/{print}
' "${ROOT_DIR}/apps/mobile/pubspec.yaml"

echo
echo "== Disallowed SDK / code-path scan =="
# Dependency / package names and feature code paths only (not disable-flags).
if rg -n -i --glob '!**/build/**' --glob '!**/.dart_tool/**' \
  -e 'firebase_analytics:' \
  -e 'firebase_crashlytics:' \
  -e 'google_mobile_ads' \
  -e 'package:.*admob' \
  -e 'in_app_purchase' \
  -e 'billing_client' \
  -e 'facebook_app_events' \
  -e 'appsflyer' \
  -e 'adjust_sdk' \
  "${ROOT_DIR}/apps/mobile/pubspec.yaml" \
  "${ROOT_DIR}/apps/mobile/lib" \
  "${ROOT_DIR}/apps/mobile/android" >/tmp/cs_disallowed_hits.txt 2>/dev/null; then
  echo "FAIL: matched disallowed SDK dependency or import"
  cat /tmp/cs_disallowed_hits.txt
  FAIL=1
else
  echo "OK: no disallowed advertising/analytics/billing SDK deps"
fi

if rg -n -i --glob '!**/build/**' \
  -e 'exchange.?api.?key' \
  -e 'wallet.?private.?key' \
  -e 'auto.?trad' \
  -e 'copy.?trad' \
  "${ROOT_DIR}/apps/mobile/lib" >/tmp/cs_feature_hits.txt 2>/dev/null; then
  echo "FAIL: matched forbidden feature code path"
  cat /tmp/cs_feature_hits.txt
  FAIL=1
else
  echo "OK: no account/ad/billing/wallet/exchange-key/auto-trade feature paths in mobile lib"
fi

echo
echo "== Manifest permission check =="
MANIFEST="${ROOT_DIR}/apps/mobile/android/app/src/main/AndroidManifest.xml"
PERM_LINES="$(rg -n 'android:name="android.permission.[^"]+"|android:name="com.google.android.gms.permission.[^"]+"' "${MANIFEST}" || true)"
echo "${PERM_LINES}"
UNEXPECTED="$(echo "${PERM_LINES}" | rg -v 'INTERNET|POST_NOTIFICATIONS|AD_ID' || true)"
if [[ -n "${UNEXPECTED}" ]]; then
  echo "FAIL: unexpected permission declarations:"
  echo "${UNEXPECTED}"
  FAIL=1
else
  echo "OK: main manifest only declares INTERNET, POST_NOTIFICATIONS, and AD_ID remove"
fi

if ! rg -q 'tools:node="remove"' "${MANIFEST}"; then
  echo "FAIL: AD_ID remove marker missing"
  FAIL=1
fi

echo
echo "== Secret scan (tracked files that still exist) =="
cd "${ROOT_DIR}"
SECRET_HITS=""
while IFS= read -r -d '' path; do
  [[ -f "${path}" ]] || continue
  case "${path}" in
    *.md|*.example|*.example.*|*key.properties.example*|*google-services.json.example*|*firebase_options.example.dart*) continue ;;
  esac
  if rg -n -i \
    -e 'BEGIN RSA PRIVATE KEY' \
    -e 'BEGIN OPENSSH PRIVATE KEY' \
    -e 'AKIA[0-9A-Z]{16}' \
    "${path}" >/tmp/cs_secret_one.txt 2>/dev/null; then
    SECRET_HITS+="$(cat /tmp/cs_secret_one.txt)"$'\n'
  fi
done < <(git ls-files -z)

if [[ -n "${SECRET_HITS}" ]]; then
  echo "FAIL: potential secrets in tracked files"
  echo "${SECRET_HITS}"
  FAIL=1
else
  echo "OK: no high-confidence secrets in tracked files"
fi

FORBIDDEN_TRACKED=(
  'apps/mobile/android/key.properties'
  'apps/mobile/android/app/google-services.json'
  'apps/mobile/lib/firebase_options.dart'
  'services/backend/.env'
  'services/backend/.env.production'
  'infra/.env.production'
)

for path in "${FORBIDDEN_TRACKED[@]}"; do
  if git ls-files --error-unmatch "${path}" >/dev/null 2>&1; then
    echo "FAIL: secret-bearing path is tracked: ${path}"
    FAIL=1
  else
    echo "OK: not tracked: ${path}"
  fi
done

echo
if [[ "${FAIL}" -ne 0 ]]; then
  echo "Stage 5 dependency/secret scan FAILED"
  exit 1
fi

echo "Stage 5 dependency/secret scan PASSED"

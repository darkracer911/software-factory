#!/usr/bin/env bash
# Bindet ein GitLab-Projekt an die Factory an: legt die Labels an und trägt das Projekt in die Config ein.
# Das Issue Board (eine Spalte pro Status) richtet der Runner beim nächsten Durchlauf selbst ein.
#   ./scripts/add-repo.sh gruppe/projekt          (auch Untergruppen: gruppe/untergruppe/projekt)
# Für jedes weitere Projekt einfach erneut ausführen.
# Zugang: GITLAB_TOKEN (Scope api) aus /etc/software-factory/secrets.env oder der Umgebung.
set -euo pipefail
REPO="${1:?Aufruf: ./scripts/add-repo.sh gruppe/projekt}"
CONF="${FACTORY_CONFIG:-/etc/software-factory/config.json}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [ -z "${GITLAB_TOKEN:-}" ] && [ -f /etc/software-factory/secrets.env ]; then
  set -a; . /etc/software-factory/secrets.env; set +a
fi
: "${GITLAB_TOKEN:?GITLAB_TOKEN fehlt. Token (Scope api) in /etc/software-factory/secrets.env eintragen.}"
if [ -z "${GITLAB_HOST:-}" ] && [ -f "$CONF" ]; then GITLAB_HOST=$(jq -r '.gitlabHost // empty' "$CONF"); fi
export GITLAB_TOKEN GITLAB_HOST="${GITLAB_HOST:-gitlab.com}" REPO
api() { "$ROOT/image/bin/factory-api" "$@"; }
enc() { jq -rn --arg v "$1" '$v|@uri'; }

api GET "projects/:repo" >/dev/null 2>&1 || { echo "Projekt $REPO auf $GITLAB_HOST nicht gefunden oder kein Zugriff (GITLAB_TOKEN prüfen, Scope api, mindestens Rolle Developer)."; exit 1; }

label() {
  local body; body=$(jq -n --arg n "$1" --arg c "#$2" --arg d "$3" '{name:$n, color:$c, description:$d}')
  if ! api POST "projects/:repo/labels" "$body" >/dev/null 2>&1; then
    api PUT "projects/:repo/labels/$(enc "$1")" "$(jq -n --arg c "#$2" --arg d "$3" '{color:$c, description:$d}')" >/dev/null
  fi
  echo "  ✓ $1"
}
echo "Labels in $REPO:"
label "factory"                "5319E7" "Die Software Factory soll dieses Issue bearbeiten"
label "factory::new"           "D4C5F9" "Factory: Neu, noch nicht geprüft"
label "factory::checking"      "BFD4F2" "Factory: prüft Spec bzw. Bug-Beschreibung"
label "factory::question"      "FBCA04" "Factory: Rückfrage, braucht eine Antwort von dir"
label "factory::rejected"      "B60205" "Factory: so nicht baubar, Spec überarbeiten"
label "factory::approved"      "8250DF" "Factory: freigegeben, wartet auf freien Platz"
label "factory::working"       "F9A03F" "Factory: in Arbeit (Architektur, Umsetzung, Tests)"
label "factory::accepting"     "1D76DB" "Factory: unabhängige Abnahme läuft"
label "factory::review"        "E99695" "Factory: MR bereit, du bist dran"
label "factory::done"          "0E8A16" "Factory: gemergt"
label "factory::failed"        "D93F0B" "Factory: technisch hängen geblieben"
label "factory-ticket"          "C5DEF5" "Ticket zu einer Spec (Workflow pocock), keine eigene Factory-Aufgabe"
label "factory-step::architecture" "FDBA74" "Factory-Schritt: Architektur"
label "factory-step::implementing" "FDBA74" "Factory-Schritt: Umsetzung"
label "factory-step::verifying"    "FDBA74" "Factory-Schritt: Tests"

if [ -f "$CONF" ]; then
  TMP=$(mktemp)
  jq --arg r "$REPO" '.repos = ((.repos // []) | map(select(. != "DEIN-GITLAB-NAME/dein-repo")) + [$r] | unique)' "$CONF" > "$TMP" && mv "$TMP" "$CONF" && chmod 600 "$CONF"
  echo "In $CONF eingetragen."
fi

# Factory-Projekt für den Verbesserungs-Lauf: deine eigene Kopie (Fork), aus der dieser Server installiert wurde
if [ -f "$CONF" ] && jq -e '.factoryRepo == "AUTO"' "$CONF" >/dev/null 2>&1; then
  ORIGIN=$(git -C "$ROOT" remote get-url origin 2>/dev/null | sed -E "s#^(git@${GITLAB_HOST//./\\.}:|https?://([^@/]+@)?${GITLAB_HOST//./\\.}/)##; s#\.git\$##" || true)
  ME=$(api GET user | jq -r .username)
  if [ -n "$ORIGIN" ] && [ "${ORIGIN%%/*}" = "$ME" ] && api GET "projects/$(enc "$ORIGIN")" >/dev/null 2>&1; then FR="$ORIGIN"; else FR=""; fi
  TMP=$(mktemp)
  jq --arg r "$FR" '.factoryRepo = $r' "$CONF" > "$TMP" && mv "$TMP" "$CONF" && chmod 600 "$CONF"
  if [ -n "$FR" ]; then echo "Verbesserungs-Vorschläge landen in $FR."
  else echo "Hinweis: Für Verbesserungs-Vorschläge brauchst du eine eigene Kopie der Factory auf GitLab (Fork oder Import), siehe Anleitung."; fi
fi

if [ -f "$CONF" ] && [ "$(jq -r '.board // true' "$CONF")" != "false" ]; then
  echo "Issue Board: $(api GET "projects/:repo" | jq -r .web_url)/-/boards (der Runner legt die Spalten beim nächsten Durchlauf an)"
fi
echo "Fertig. Die Factory übernimmt Issues mit Label 'factory' in $REPO ab der nächsten Minute."

#!/usr/bin/env bash
# Legt ein neues Projekt aus dem Factory-Template auf GitLab an und hängt es an deine Factory.
# Läuft auf deinem Rechner (nicht auf dem Server).
#
#   ./scripts/new-project.sh <projektname> [--public]
#
# Einstellungen (Umgebungsvariablen oder ~/.config/software-factory/env):
#   GITLAB_TOKEN      Dein Token (Scope api), mit dem das Projekt angelegt wird
#   GITLAB_HOST       Host deiner GitLab-Instanz (Standard: gitlab.com)
#   GITLAB_NAMESPACE  Gruppe oder Nutzer, in dem das Projekt entsteht (Standard: dein Benutzername)
#   FACTORY_SERVER    SSH-Ziel deines Servers, z. B. root@203.0.113.10
#   FACTORY_TEMPLATE  Git-URL des Template-Repos (Standard: https://github.com/AlexPEClub/factory-template.git)
#   FACTORY_DIR       Pfad der Factory auf dem Server (Standard: /opt/software-factory)
set -euo pipefail
[ -f "$HOME/.config/software-factory/env" ] && . "$HOME/.config/software-factory/env"

NAME="${1:?Aufruf: ./scripts/new-project.sh <projektname> [--public]}"
VISIBILITY="private"; [ "${2:-}" = "--public" ] && VISIBILITY="public"
TEMPLATE="${FACTORY_TEMPLATE:-https://github.com/AlexPEClub/factory-template.git}"
SERVER="${FACTORY_SERVER:?FACTORY_SERVER fehlt, z. B. export FACTORY_SERVER=root@1.2.3.4}"
FDIR="${FACTORY_DIR:-/opt/software-factory}"
: "${GITLAB_TOKEN:?GITLAB_TOKEN fehlt (Personal Access Token mit Scope api)}"
HOST="${GITLAB_HOST:-gitlab.com}"
HOST="${HOST#http://}"; HOST="${HOST#https://}"; HOST="${HOST%/}"
export GITLAB_TOKEN GITLAB_HOST="$HOST"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
api() { "$ROOT/image/bin/factory-api" "$@"; }

OWNER=$(api GET user | jq -r .username)
NAMESPACE="${GITLAB_NAMESPACE:-$OWNER}"
REPO="$NAMESPACE/$NAME"

echo "▶ Projekt $REPO auf $HOST anlegen"
BODY=$(jq -n --arg n "$NAME" --arg v "$VISIBILITY" '{name:$n, path:$n, visibility:$v, initialize_with_readme:false}')
if [ "$NAMESPACE" != "$OWNER" ]; then
  NS_ID=$(REPO="" api GET "namespaces?search=$(jq -rn --arg v "$NAMESPACE" '$v|@uri')" | jq -r --arg p "$NAMESPACE" '[.[] | select(.full_path == $p)][0].id // empty')
  [ -n "$NS_ID" ] || { echo "Gruppe $NAMESPACE nicht gefunden."; exit 1; }
  BODY=$(jq --argjson id "$NS_ID" '. + {namespace_id:$id}' <<<"$BODY")
fi
REPO="" api POST projects "$BODY" >/dev/null

echo "▶ Inhalt aus dem Template übernehmen"
WORK=$(mktemp -d)
git clone --quiet --depth 1 "$TEMPLATE" "$WORK/$NAME"
cd "$WORK/$NAME"
rm -rf .git
git init --quiet -b main
git add -A
git -c user.name="$OWNER" -c user.email="$OWNER@users.noreply.$HOST" commit --quiet -m "Initial commit aus dem Factory-Template"
git -c "credential.https://$HOST.helper=!f() { test \"\$1\" = get && { echo username=oauth2; echo \"password=\$GITLAB_TOKEN\"; }; }; f" \
  push --quiet "https://$HOST/$REPO.git" main
cd - >/dev/null
mv "$WORK/$NAME" "./$NAME"
rmdir "$WORK" 2>/dev/null || true
cd "$NAME"
git remote add origin "https://$HOST/$REPO.git"
git fetch --quiet origin 2>/dev/null || true
git branch --set-upstream-to=origin/main main >/dev/null 2>&1 || true

echo "▶ An die Factory auf $SERVER hängen"
ssh "$SERVER" "cd $FDIR && ./scripts/add-repo.sh $REPO"

echo
echo "Fertig: $(pwd)"
echo "Nächste Schritte:"
echo "  1. Briefing in docs/briefing.md legen"
echo "  2. Claude Code hier starten und /init ausführen"
echo "  3. Pro Feature: /write-spec PROJ-X, dann /to-factory PROJ-X"
echo "  (Zum Pushen brauchst du eine GitLab-Anmeldung für git, z. B. Credential Manager oder Token.)"

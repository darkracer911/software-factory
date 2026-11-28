---
name: to-factory
description: Hand an approved feature spec to the Software Factory by creating a GitLab issue with the factory label that points to the spec. Use after /write-spec, once the spec is committed and pushed.
argument-hint: "PROJ-X"
user-invocable: true
disable-model-invocation: true
---

# An die Software Factory übergeben

Übergibt eine fertige, vom Menschen abgenommene Spec an die Software Factory.

## Schritte

1. **Spec finden:** `ls -d features/<PROJ-X>-*/` → darin muss `spec.md` liegen. Gibt es keine, abbrechen: „Für <PROJ-X> gibt es noch keine Spec. Erst `/write-spec`."

2. **Prüfen, dass die Spec auf GitLab liegt.** Die Factory liest sie vom Standard-Branch, nicht von deinem Rechner.
   - Standard-Branch: `git symbolic-ref --short refs/remotes/origin/HEAD | sed 's#^origin/##'` (fehlt der Verweis: `git remote set-head origin --auto`)
   - `git fetch origin` und prüfen, dass `spec.md` auf `origin/<standard-branch>` identisch ist: `git diff --quiet origin/<standard-branch> -- features/<ordner>/spec.md`
   - Ist sie lokal geändert, nicht committet oder nicht gepusht: dem Nutzer sagen, was fehlt, und fragen, ob du committen und pushen sollst. Nicht ungefragt pushen.

3. **Projekt bestimmen:** aus `git remote get-url origin` den Projektpfad auf GitLab ableiten (`gruppe/projekt`, auch mit Untergruppen) und den Host merken (z. B. `gitlab.com`). Für die API den Pfad URL-kodieren (`/` → `%2F`).
   Zugang: Ist `glab` installiert und angemeldet (`glab auth status`), nutze `glab`. Sonst die REST API mit `curl` und einem Token (Scope `api`) aus der Umgebung (`GITLAB_TOKEN`). Fehlt beides: den Nutzer bitten, `glab auth login` auszuführen oder `GITLAB_TOKEN` zu setzen. Nie ein Token in Dateien oder Ausgaben schreiben.

4. **Doppelte Übergabe vermeiden:** offene Issues mit Label `factory` suchen, deren Titel `<PROJ-X>` enthält:
   `curl -fsS -H "PRIVATE-TOKEN: $GITLAB_TOKEN" "https://<host>/api/v4/projects/<pfad-kodiert>/issues?labels=factory&state=opened&search=<PROJ-X>&in=title"`
   (oder `glab issue list --label factory --search "<PROJ-X>"`). Gibt es schon ein offenes Issue, dessen Link (`web_url`) zeigen und abbrechen.

5. **Issue anlegen:**
   - Titel: `<PROJ-X>: <Feature-Name aus der Spec>`
   - Label: `factory`
   - Text:
     ```
     Spec: features/<ordner>/spec.md

     <ein Satz, worum es geht, aus den User Stories>

     **Akzeptanzkriterien (Kurzfassung):**
     - AK-1: …
     - AK-2: …

     _Die Spec ist der Vertrag. Die Factory baut danach und meldet sich hier bei Fragen._
     ```
   - Befehl (Text vorher in eine temporäre Datei schreiben, damit Sonderzeichen keine Probleme machen):
     `jq -n --arg t "<titel>" --rawfile d <datei> '{title:$t, description:$d, labels:"factory"}' | curl -fsS -X POST -H "PRIVATE-TOKEN: $GITLAB_TOKEN" -H "Content-Type: application/json" --data-binary @- "https://<host>/api/v4/projects/<pfad-kodiert>/issues"`
     (oder `glab issue create --label factory --title "…" --description "$(cat <datei>)" --yes`)
   - `features/INDEX.md` hier **nicht** ändern. Den Status pflegt ab jetzt die Factory in ihrem Branch.

6. **Rückmeldung an den Nutzer:** Issue-Link (`web_url`) und der Hinweis, dass die Factory es innerhalb einer Minute übernimmt. Fortschritt über die Labels (`factory::…`) am Issue bzw. das Issue Board des Projekts.

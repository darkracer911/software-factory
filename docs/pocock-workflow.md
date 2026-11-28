# Optional: Matt Pococks Workflow in der Factory

Mit diesem Workflow arbeitet deine Factory nach dem Entwicklungsworkflow von **Matt Pocock** und nutzt seine Skills aus [mattpocock/skills](https://github.com/mattpocock/skills) (MIT-Lizenz). Er ist in diesem Repo bereits enthalten (`workflows/pocock/`), der bisherige Workflow bleibt Standard. Du schaltest per Konfiguration um.

> Das ist eine Integration von mir, Matt Pocock ist daran nicht beteiligt. Seine Skills entwickeln sich schnell weiter. Die Factory nutzt deshalb einen festen, getesteten Stand (siehe `image/Dockerfile`).

## So läuft es

- **Lokal mit dir:** `/grill-with-docs` (der Agent fragt dich aus, bis ihr dasselbe meint) und danach `/to-spec`. Die Spec landet als GitLab Issue und bekommt automatisch das Label `factory`. Das ist dein letzter Schritt.
- **Auf dem Server, ohne dich:**
  1. **Prüfung:** Ist die Spec vollständig, prüfbar und passt sie zum Stack? Bei Unklarheiten fragt die Factory im Issue nach.
  2. **`/to-tickets`:** zerlegt die Spec in Tickets (GitLab Issues mit Label `factory-ticket`, Abhängigkeiten als `Blocked by: #…`). Die Zerlegung entscheidet der Agent selbst und schreibt sie zur Info ins Issue.
  3. **`/implement-spec`:** setzt die Tickets mit Sub-Agents um, testgetrieben, mit `/code-review` am Ende, und öffnet einen Entwurfs-Merge-Request im Format von Matts Skill `pr`.
  4. **Abschluss:** Pflicht-Checks auf dem gepushten Stand, MR aus dem Entwurf nehmen, dann die **unabhängige Abnahme** durch einen zweiten Agent.
- **Am Ende wieder du:** Merge Request prüfen, mergen, danach `/retro` (oder der Verbesserungs-Lauf der Factory).

Voraussetzung: Deine Factory läuft bereits (siehe [hostinger-vps-setup.md](hostinger-vps-setup.md)), und auf deinem Rechner hast du Claude Code und die GitLab CLI [`glab`](https://gitlab.com/gitlab-org/cli), angemeldet an deiner GitLab-Instanz (`glab auth login`). Matts lokale Skills nutzen `glab` für den Issue-Tracker.

---

## 1. Server umstellen

Das Job-Image enthält Matts Skills schon (fester Commit). Hast du die Factory vor dieser Änderung installiert, hol zuerst die neue Version:

```bash
factory-rollout
```

Dann den Workflow umschalten. `/implement-spec` braucht etwas länger, deshalb gleich ein höheres Zeitlimit:

```bash
C=/etc/software-factory/config.json
cp $C $C.vorher
jq '.workflow = "pocock" | .jobTimeoutMinutes = 120' $C > /tmp/c && mv /tmp/c $C && chmod 600 $C
systemctl restart software-factory
```

Der Workflow gilt für alle angebundenen Projekte. Das Label `factory-ticket` legt `add-repo.sh` bzw. der Runner an. Bei Projekten, die du schon vorher angebunden hast, legt es der Runner beim nächsten Durchlauf an.

## 2. Projekt einrichten (einmal pro Projekt)

Auf deinem Rechner:

1. **Matts Skills installieren** (einmal pro Rechner, aktualisiert sich selbst):

   ```bash
   claude plugin install mattpocock-skills@claude-plugins-official
   ```

   Hast du sie schon anders installiert (z. B. mit `npx skills`), bleib dabei, sonst hast du jeden Skill doppelt.

2. **Projekt wie gewohnt anlegen bzw. anbinden** (Schritt 8 der [Server-Anleitung](hostinger-vps-setup.md)): neues Projekt mit `new-project.sh` und `/init`, bestehendes mit `add-repo.sh` und `/init`. Die Factory braucht weiterhin `docs/stack.md` und `.factory/setup.json`.

3. **Im Projekt `/setup-matt-pocock-skills` ausführen** und so antworten:
   - **Issue-Tracker:** GitLab (der Skill schlägt es vor, wenn dein `origin` auf GitLab zeigt)
   - **Triage-Labels:** Für `ready-for-agent` den Namen **`factory`** eintragen, die anderen kannst du so lassen. Damit setzt `/to-spec` das Factory-Label automatisch.
   - **Domänen-Doku:** Single-Context

   Das legt `docs/agents/` an und ergänzt deine `CLAUDE.md`. Committe und pushe das.

4. **Optional, aber empfohlen:** eine `CODING_STANDARDS.md` im Projekt. Die liest `/code-review`. Ohne sie prüft das Review nur Matts Grundausstattung an typischen Warnzeichen. Mit jeder `/retro` kommen neue Regeln dazu.

## 3. Benutzen

Im Projekt in Claude Code:

1. `/grill-with-docs` und beschreib, was du entwickeln willst, mit dem Warum. Beantworte die Fragen, bis ihr euch einig seid. Dabei entstehen `GLOSSARY.md` und bei harten Entscheidungen ADRs unter `docs/adr/`. Commit und push.
2. `/to-spec` in derselben Session (nicht vorher `/clear`, die Spec entsteht aus dem Gespräch). Die Spec landet als GitLab Issue mit dem Label `factory`.

Ab da arbeitet die Factory. Den Stand siehst du auf dem Issue Board und im Issue. Am Ende bekommst du einen Merge Request mit Vorschau und Abnahmebericht. Prüfen, mergen, dann `/retro`.

Bugs gehen auch ohne Spec: Issue mit Label `factory`, beschreiben, was falsch ist und was du stattdessen erwartest.

## Zurück zum bisherigen Workflow

```bash
jq '.workflow = "starter-kit"' /etc/software-factory/config.json > /tmp/c && mv /tmp/c /etc/software-factory/config.json && chmod 600 /etc/software-factory/config.json
systemctl restart software-factory
```

## Gut zu wissen

- **Im Container gibt es kein `glab`.** Die Agents der Factory legen Tickets mit `factory-ticket`, Merge Requests mit `factory-mr` und alles Weitere mit `factory-api` an. Die Anweisungen dazu stehen in `workflows/pocock/steps/` und überschreiben, wo nötig, was in `docs/agents/*.md` zu `glab` steht.
- **Matts Skills, die nur Menschen starten dürfen** (`/to-tickets`, `/implement-spec`, `/implement`), startet die Factory selbst, jeweils mit eigenem Aufruf und frischem Kontext. Ein Agent kann sie nicht von sich aus aufrufen.
- **Die Zerlegung in Tickets fragt nicht nach.** In Matts Original segnest du sie im Chat ab. In der Factory entscheidet der Agent und schreibt die Zerlegung nur zur Info ins Issue.
- **Tickets bekommen kein Factory-Label.** Sie werden zusammen mit ihrer Spec in einem Lauf umgesetzt und beim Merge des Merge Requests geschlossen. Selbst wenn ein Ticket doch das Label `factory` trägt (z. B. weil es von Hand angelegt wurde), erkennt der Runner es an `factory-ticket` bzw. `Parent: #…` und behandelt es nicht als eigene Aufgabe.
- **Abhängigkeiten sind Text, keine Blocking-Links.** GitLab-Blocking-Links gibt es nur in den Bezahl-Tarifen. Die Factory schreibt `Blocked by: #…` in die Beschreibung und legt zusätzlich einen „related“-Link an, das funktioniert in jedem Tarif.
- **Limits:** Sub-Agents arbeiten parallel. Das geht schneller, verbraucht aber auch schneller deine Claude-Limits.
- **Getestet:** Die Schrittfolge im Entrypoint, `factory-ticket`, `factory-mr` und die Ticket-Erkennung im Runner sind mit simulierter API und simuliertem `claude` getestet. Ein echter Lauf mit Matts Skills gegen GitLab ist noch nicht erprobt; fang mit einer kleinen Spec an.

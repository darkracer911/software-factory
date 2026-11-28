## Abschluss des Bau-Laufs (Factory)

Die Umsetzung ist fertig. Jetzt die Belege, dann die Meldung. Es gibt kein `glab`.

1. `factory-report verifying "Pflicht-Checks und Merge Request"`
2. Stelle sicher, dass alles committet und `factory/$ISSUE` gepusht ist. Dann `factory-verify` im Repo-Ordner.
   - Rot: Fehler beheben, committen, pushen, erneut `factory-verify` (höchstens drei Runden). Bleibt es rot: `factory-report failed "<was nicht grün wird und warum>"` und beenden.
3. Bei sichtbaren Änderungen: App starten (`.factory/setup.json` → `dev`, freier Port, PID merken, danach stoppen) und Screenshots mit `factory-screenshot`.
4. MR-Text aktualisieren (Skill `pr`: Summary, Evidence, Merge Danger): `factory-mr update <mr-url> --body-file <datei>`. Ergänze die Checks aus `/work/verify.md`, die Screenshots und eine Zeile „Spec: #$ISSUE“. Behalte `Closes #…` für Spec und Tickets.
5. MR aus dem Entwurf nehmen: `factory-mr ready <mr-url>`.
6. `factory-report built "<1–2 Sätze, was umgesetzt wurde>" --pr <mr-url>` und beenden.

Der Runner übernimmt `built` nur, wenn `factory-verify` auf genau dem gepushten Commit grün war. Nach jedem weiteren Commit also erneut `factory-verify`.

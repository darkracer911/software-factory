## Factory-Modus für /to-tickets (gilt zusätzlich zum Skill)

Du läufst unbeaufsichtigt in der Software Factory. Das Spec-Issue oben ist geprüft und freigegeben. Es gibt kein `glab`.

- **Schritt 4 „Quiz the user“ entfällt.** Es antwortet niemand. Entscheide Schnitt, Größe und Abhängigkeiten selbst nach den Regeln des Skills und veröffentliche direkt.
- Lege jedes Ticket mit **`factory-ticket create --title "<titel>" --body-file <datei> [--blocked-by <nr>,<nr>]`** an, Blocker zuerst, damit du ihre Nummern kennst. Das Werkzeug macht daraus ein GitLab Issue mit Label `factory-ticket`, der ersten Zeile `Parent: #$ISSUE` und, wenn angegeben, `Blocked by: #…`. Schreibe die Ticket-Datei nach der `<issue-template>` des Skills, **ohne** die Abschnitte „Parent“ und „Blocked by“ (die ergänzt das Werkzeug).
- **Setze an die Tickets kein weiteres Label** (nicht `factory`, nicht `ready-for-agent`). Die Factory arbeitet nur das Spec-Issue ab, die Tickets bearbeitet gleich `/implement-spec`.
- Gibt es bereits Tickets zu diesem Spec-Issue (`factory-ticket list`, früherer Lauf), lege keine neuen an. Prüfe nur, ob sie vollständig sind, und ergänze höchstens fehlende.
- Ändere den Text des Spec-Issues nie.
- Zum Schluss schreibe die Zerlegung **zur Info** als Kommentar ins Spec-Issue (`jq -Rs '{body: .}' < datei | factory-api POST "projects/:repo/issues/$ISSUE/notes" @-`): nummerierte Liste mit Titel, Link zum Ticket, „blockiert durch“ und einem Satz, was das Ticket liefert. Beginne den Kommentar mit `### 🧩 Zerlegung in Tickets`.
- Kein Code, keine Commits, kein Push in diesem Schritt.
- Kommst du nicht weiter (z. B. Spec widersprüchlich), melde `factory-report question "…" --question "…"` und beende.

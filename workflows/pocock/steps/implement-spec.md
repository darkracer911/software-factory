## Factory-Modus für /implement-spec (gilt zusätzlich zum Skill)

Du läufst unbeaufsichtigt in der Software Factory. Spec = das Issue oben, Tickets = `factory-ticket list` (Issues mit Label `factory-ticket`; „Blocked by: #…“ in der Beschreibung nennt die Blocker, ein Ticket ist frei, wenn alle Blocker geschlossen sind). Es gibt kein `glab`.

- **Integrations-Branch ist `factory/$ISSUE`.** Er ist bereits ausgecheckt. Lege keinen anderen an. Pushe ihn (`git push -u origin factory/$ISSUE`) nach dem ersten Merge eines Tickets.
- Öffne dann einen **Entwurfs-MR** von `factory/$ISSUE` gegen `$FACTORY_DEFAULT_BRANCH`: `factory-mr create --draft --title "<titel>" --body-file <datei>`. Im MR-Text stehen `Closes #$ISSUE` und je Ticket `Closes #<ticket>` (GitLab schließt beim Merge alle genannten Issues). Schreibe den MR-Text nach dem Skill `pr`.
- Gibt es schon einen offenen MR für `factory/$ISSUE`, nutze ihn weiter (`factory-mr create` gibt dann den vorhandenen zurück).
- Arbeite **nur offene Tickets** ab. Bereits erledigte (geschlossene) Tickets nicht erneut umsetzen.
- Halte dich an `docs/stack.md` und die Stack-Regeln unter `/factory/workflows/starter-kit/stacks/`.
- **Nie mergen in den Standard-Branch.** Kein Merge über die API, kein „Merge when pipeline succeeds“. Merges zwischen Ticket-Branches und dem Integrations-Branch sind erlaubt.
- Den Entwurfs-MR **noch nicht** aus dem Entwurf nehmen. Das macht der Abschluss-Schritt nach den Pflicht-Checks.
- Schließe Tickets nicht von Hand. Sie schließen sich beim Merge des MRs.
- Nie im Chat fragen. Bei echter Unklarheit `factory-report question "…" --question "…"` und beenden. Technisch festgefahren: `factory-report failed "…"`.

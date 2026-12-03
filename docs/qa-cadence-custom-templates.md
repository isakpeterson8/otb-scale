# QA: cadence emails use edited templates

School Outreach cadence emails are built from the studio's edits on the
Email Templates page (`custom_templates`), falling back to the defaults in
`src/lib/emailTemplates.ts`. Logic checks:

```
node --experimental-strip-types scripts/verify-cadence-templates.ts
```

Which edited template each cadence email uses:

| Cadence email | Email Templates card (`template_key`) |
|---|---|
| Email 1, Initial Contact | Initial Contact — Email 1 (`initial-1`) |
| Email 1, Familiar Teacher | Reconnecting → Familiar Teacher (`reconnect-familiar`) |
| Email 1, Shared Student | Reconnecting → Shared Student (`reconnect-shared-student`) |
| Email 1, Virtual | Virtual Initial Contact — Email 1 (`virtual-1`) |
| Emails 2-4, any opening | Initial Contact — Email 2/3/4 (`initial-2/3/4`) body; subject is always `Re: <Email 1 subject>` |

## Manual checklist (test studio, not a real member's account)

Edit → enroll → send modal
- [ ] On **Email Templates**, edit *Initial Contact — Email 1*: change the subject and add a marker line to the body (e.g. `QA-MARKER-1`). Save.
- [ ] Reload Email Templates: the edit is still shown.
- [ ] Go to **School Outreach** (no hard refresh). Open **Enroll in Cadence** on a school: the Initial Contact card's first line and **Preview** show the edited text.
- [ ] Start the cadence with Initial Contact. Open the next-email view (Email 1): subject and body are the edited versions, with `$MyName`, `$Location` etc. filled from Settings.
- [ ] Bulk enroll two schools: the Enroll modal preview shows the edited text, and Email 1 for each shows it too.

Send and follow-ups
- [ ] With Gmail connected, send Email 1 to a test inbox: the received email has the edited subject and `QA-MARKER-1`.
- [ ] Edit *Initial Contact — Email 2* body (`QA-MARKER-2`). Open the school's next email (Email 2): body has `QA-MARKER-2`, subject is `Re: <edited Email 1 subject>`. Send: it lands in the same Gmail thread.
- [ ] Email 3 (not edited) shows the default follow-up text, subject still `Re: <edited Email 1 subject>`.

Other openings and fallbacks
- [ ] Edit *Familiar Teacher* (Reconnecting); enroll a school with Familiar Teacher: Email 1 shows that edit.
- [ ] A studio with no edits sees exactly the default templates (compare with a second test studio).
- [ ] Editing a template while the School Outreach page is open in another tab, then reloading that tab, shows the new version for the next email of an already-active enrollment.

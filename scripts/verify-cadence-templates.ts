#!/usr/bin/env node
/**
 * verify-cadence-templates.ts
 *
 * Checks that cadence emails use a studio's edits from the Email Templates page
 * (custom_templates) instead of the built-in defaults. Pure logic only: it
 * touches no database, so it is safe to run anywhere.
 *
 *   node --experimental-strip-types scripts/verify-cadence-templates.ts
 *
 * Covers src/lib/emailTemplates.ts resolveCadenceEmail / resolveOpeningTemplate:
 *   - an edited Email 1 (initial-1) is used for an initial_contact enrollment;
 *   - follow-ups reply under the edited Email 1 subject, so they stay threaded;
 *   - an edited follow-up body (initial-3) is used, unedited ones fall back;
 *   - each opening template reads its own library id (reconnect-*, virtual-1);
 *   - a blank edited subject or body falls back to the default;
 *   - no edits at all gives exactly the defaults;
 *   - an unknown opening or email number returns null for Email 1 / out of range.
 *
 * Manual QA (edit → enroll → send modal → sent email): see
 * docs/qa-cadence-custom-templates.md.
 */
import { dirname, join } from 'path'
import { fileURLToPath } from 'url'
import assert from 'node:assert/strict'

const __dirname = dirname(fileURLToPath(import.meta.url))
const ROOT = join(__dirname, '..')

// Loaded at runtime with its .ts extension (node strip-types needs it; tsc
// doesn't allow it in a static import).
const LIB_PATH = join(ROOT, 'src/lib/emailTemplates.ts')
const lib = (await import(LIB_PATH)) as typeof import('../src/lib/emailTemplates')
const { resolveCadenceEmail, resolveOpeningTemplate, OPENING_TEMPLATES, FOLLOWUP_EMAILS } = lib

let passed = 0
function check(name: string, fn: () => void) {
  fn()
  passed++
  console.log(`  ✓ ${name}`)
}

const edited = {
  'initial-1': { subject: 'Guest Music Instructor', body: 'Dear $Name,\n\nMy edited opening.' },
  'initial-3': { subject: 'Re: Guest Instructor', body: 'Hi $Name,\n\nMy edited email 3.' },
  'reconnect-familiar': { subject: 'Hello again', body: 'Hi $Name, familiar edit.' },
  'virtual-1': { subject: 'Virtual visit', body: 'Virtual edit.' },
  'scheduling-3': { subject: 'Unrelated', body: 'Not a cadence template.' },
}

console.log('Cadence emails use the studio\'s edited templates')

check('edited Email 1 is used', () => {
  assert.deepEqual(resolveCadenceEmail('initial_contact', 1, edited), edited['initial-1'])
})

check('follow-ups reply under the edited Email 1 subject', () => {
  for (const n of [2, 3, 4]) {
    assert.equal(resolveCadenceEmail('initial_contact', n, edited)?.subject, 'Re: Guest Music Instructor')
  }
})

check('edited follow-up body is used; unedited ones fall back', () => {
  assert.equal(resolveCadenceEmail('initial_contact', 3, edited)?.body, edited['initial-3'].body)
  assert.equal(resolveCadenceEmail('initial_contact', 2, edited)?.body, FOLLOWUP_EMAILS[2].body)
  assert.equal(resolveCadenceEmail('initial_contact', 4, edited)?.body, FOLLOWUP_EMAILS[4].body)
})

check('each opening reads its own library id', () => {
  assert.deepEqual(resolveOpeningTemplate('familiar_teacher', edited), edited['reconnect-familiar'])
  assert.deepEqual(resolveOpeningTemplate('virtual', edited), edited['virtual-1'])
  assert.deepEqual(resolveOpeningTemplate('shared_student', edited), {
    subject: OPENING_TEMPLATES.shared_student.subject,
    body: OPENING_TEMPLATES.shared_student.body,
  })
  assert.equal(resolveCadenceEmail('virtual', 2, edited)?.subject, 'Re: Virtual visit')
})

check('blank edited subject or body falls back to the default', () => {
  const blank = { 'initial-1': { subject: '  ', body: '' } }
  assert.deepEqual(resolveOpeningTemplate('initial_contact', blank), {
    subject: OPENING_TEMPLATES.initial_contact.subject,
    body: OPENING_TEMPLATES.initial_contact.body,
  })
})

check('no edits gives exactly the defaults', () => {
  assert.deepEqual(resolveCadenceEmail('initial_contact', 1, {}), {
    subject: OPENING_TEMPLATES.initial_contact.subject,
    body: OPENING_TEMPLATES.initial_contact.body,
  })
  assert.deepEqual(resolveCadenceEmail('initial_contact', 2), {
    subject: `Re: ${OPENING_TEMPLATES.initial_contact.subject}`,
    body: FOLLOWUP_EMAILS[2].body,
  })
})

check('unknown opening / email number', () => {
  assert.equal(resolveCadenceEmail('not_a_template', 1, edited), null)
  assert.equal(resolveCadenceEmail('not_a_template', 2, edited)?.subject, 'Re: Guest Instructor')
  assert.equal(resolveCadenceEmail('initial_contact', 5, edited), null)
  assert.equal(resolveCadenceEmail('initial_contact', 0, edited), null)
})

console.log(`\n${passed} checks passed`)

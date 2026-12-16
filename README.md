# Checkmate

A small Rails application for creating checklists, assigning them to other users and collecting their answers. Built as a technical test assignment.

## Versions

- Ruby 3.4.13 (see `.ruby-version`)
- Rails 8.1.4
- SQLite 3
- Pundit for authorization, Tailwind CSS 4 for styling, RSpec + Capybara for tests

## Setup

```bash
bundle install
bin/rails db:prepare   # creates the database and loads the schema
bin/rails db:seed      # demo users, checklists and assignments (development only)
```

No Node.js and no external services are required. To reset the data: `bin/rails db:reset`.

## Running the app

```bash
bin/dev
```

Open http://localhost:3000. `bin/dev` starts Puma and the Tailwind watcher.

## Running the tests

```bash
bundle exec rspec
```

## Development accounts

All seeded users have the password `password123`.

| Email               | What to look at                                                          |
|---------------------|--------------------------------------------------------------------------|
| `alice@example.com` | Owns two checklists, both assigned to Bob                                |
| `bob@example.com`   | Has a pending assignment and an overdue one in progress with a draft     |
| `carol@example.com` | Has completed Bob's checklist; sign in as Bob to review Carol's answers  |

## Architecture

It is a conventional server-rendered Rails app:

- **Models** hold validations, associations and single-record behaviour (`Assignment#start!`, `Question#move`).
- **Controllers** load records through the current user, authorize with Pundit and render ERB.
- **Service objects** exist only for the two operations that change several tables atomically: `Assignments::Create` and `Assignments::Complete`. Plain CRUD stays in controllers.
- **`AnswerValidator`** is a plain Ruby object that validates submitted answers.
- **Policies** in `app/policies` hold all permission rules.

Authentication is the built-in Rails 8 generator plus a hand-written `RegistrationsController`. The generated password reset flow was removed, because only sign-in and sign-up are meant to be public. The generator's column name `email_address` is kept.

## Data model

```
User
 ├── has_many Checklists (as owner)
 └── has_many Assignments (as assignee) ── has_many assigned_checklists through them

Checklist
 ├── belongs_to User
 ├── has_many Questions
 └── has_many Assignments

Assignment
 ├── belongs_to Checklist, assignee (User), assigned_by (User)
 ├── has_many AssignmentQuestions
 └── has_many Answers through AssignmentQuestions

AssignmentQuestion
 ├── belongs_to Assignment
 ├── belongs_to source_question (Question, optional)
 └── has_one Answer

ActivityLog
 └── belongs_to actor (User), Checklist, Assignment (optional)
```

An `AssignmentQuestion` has at most one answer (enforced by a unique index), so the association is `has_one`.

Critical invariants are enforced by the database, not only by validations: foreign keys, `NOT NULL`, check constraints on enums and on status/timestamp consistency, a no-self-assignment check, and a partial unique index for open assignments.

## Assignment lifecycle

```
pending ──start!──> in_progress ──complete!──> completed
```

- A new assignment is `pending`. `start!` sets `started_at`; `complete!` sets `completed_at`.
- Transitions happen only in POST/PATCH actions and under `with_lock`. `status` is never accepted from params.
- Drafts can be saved any number of times while the assignment is `in_progress`. A completed assignment is read-only.
- "Overdue" is computed (`due_at` in the past and not completed), it is not a stored status.
- A checklist can have only one open assignment per assignee. A model validation gives the friendly message, and the partial unique index `(checklist_id, assignee_id) WHERE status <> 'completed'` is the final guard against race conditions.
- Deleting a checklist is a soft delete (`deleted_at`). It blocks new assignments, but assignments that already exist can still be started and completed.

## Snapshot architecture

When a checklist is assigned, `Assignments::Create` copies each of its questions (prompt, type, required flag, options, position) into `assignment_questions`, and the checklist title into `assignments.checklist_title`, in the same transaction that creates the assignment.

From that moment the assignment never reads from `questions`. The form, the validation and the answers all use the copies, and `answers.assignment_question_id` points at the copy. So the owner can rename the checklist, or edit, reorder, add or delete questions, without affecting what was already assigned.

`source_question_id` is kept only as a reference to the origin. It is nullable with `ON DELETE SET NULL`, so deleting the original question does not touch the snapshot.

The trade-off is some duplicated data. It was preferred over versioning questions because it is much simpler to reason about and to query.

## Answer validation

`AnswerValidator` receives the snapshot questions, the submitted values and a `final:` flag.

| Type         | Accepted value                                   |
|--------------|--------------------------------------------------|
| `checkbox`   | array of distinct strings, all from `options`    |
| `radio`      | one string from `options`                        |
| `short_text` | string, up to 500 characters                     |
| `long_text`  | string, up to 5000 characters                    |

Whitespace-only input counts as empty. Question ids that do not belong to the assignment are rejected. A draft (`final: false`) skips only the *required* check: types, options and lengths are validated in both modes.

## Authorization

Two layers:

1. **Scoped queries.** Records are loaded through the signed-in user, e.g. `Current.user.checklists.kept.find(id)` or `Current.user.assignments.find(id)`. Substituting someone else's id results in a 404.
2. **Pundit policies** decide what may be done with the loaded record (only the assignee can start or submit, only in the right status, and so on). A denied action also renders 404, so the response does not reveal that the record exists.

The owner sees answers only after they are submitted; drafts are private to the assignee.

## Activity log

`ActivityLog.record!` is called explicitly from the operation being logged, inside the same transaction. There are no model callbacks: if the log cannot be written, the business change is rolled back.

Adding, editing, deleting or reordering questions is logged as `checklist_updated`, with the kind of change in `metadata`.

Visibility is defined in `ActivityLogPolicy::Scope`: owners see the full history of their checklists; assignees see the events of their own assignments and the checklist-level events of checklists assigned to them, but not other people's assignments. User and checklist filters are applied on top of that scope, so they cannot widen access.

The log is append-only: there are no edit/delete routes and persisted records are `readonly?`.

## Why SQLite

It needs no setup for a reviewer, and it supports everything this project relies on: foreign keys, check constraints, partial unique indexes and JSON columns. Rails 8 treats it as a first-class database. For an app with heavy concurrent writes I would move to PostgreSQL, since SQLite allows one writer at a time.

## Known limitations

- No password reset, email confirmation or email notifications about new assignments.
- The assignee is picked from a dropdown, so any signed-in user can see the names (not the emails) of all registered users. A production app would likely limit this to a team or use invitations.
- Due dates are entered and displayed in UTC; there are no per-user time zones.
- Only the activity log is paginated; checklist and assignment lists are not.
- An assignment cannot be cancelled or edited after it is created, and a deleted checklist cannot be restored from the UI.
- Append-only is enforced at the application level; `update_all` or raw SQL could still modify log rows.
- UI is tested with `rack_test`; there are no JavaScript browser tests.

## Possible improvements

- Invitations for people who are not registered yet, and email reminders before the due date.
- Autosave of drafts with Turbo.
- Pagination for checklist and assignment lists.
- Per-user time zones.
- PostgreSQL for production, with database-level protection of the activity log.

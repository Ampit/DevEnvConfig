# Shared agent workflow

Maintained in `Ampit/DevEnvConfig` at `agents/workflow.md` and `agents/hosts/`.
Fleet config sync generates this file; edit the versioned source and publish it
instead of editing an installed copy. Local edits are preserved and block sync.
These instructions grant no new deployment, spending, access, messaging, or
automation authority. Follow the current user task and project instructions.
Keep personal workstation and agent-workflow setup out of client repositories.
Shared preferences belong in DevEnvConfig; machine tooling and routing in Fleet;
private client status and access records stay outside Git on Devbox. Do not add
personal instruction files or setup pointers to client code for this workflow.

## Avoid repeating failed work

- For standalone host commands missing from PATH (especially over SSH), use
  `~/.local/bin/fleet tool NAME ARGS...` on the executing host. Supports
  node, pnpm, rg, python3, uv and t3. Use `~/.local/bin/fleet tool pillow -c '...'` for offline
  image inspection with PIL. Keep project commands in their own toolchains.
  Use python3 instead of assuming python exists. Check paths on the destination.
- Keep large logs local. Read the relevant excerpt and reuse unchanged evidence
  across checks. Give reviewers the exact revision and question.
- When native T3 GitHub reads fail due to the host account, Amar has requested
  GitID for repository status. In the correct checkout use
  `~/.local/bin/fleet github --pr NUMBER` or `--open` for a one-time read.
  If the host lacks the assigned login, use the matching verified Devbox
  checkout over SSH. Never switch global accounts, move tokens or claim a
  snapshot is a live watch. Preserve native links, watch and approval rules.
- After a stale UI reference or an ambiguous timeout, inspect the current state
  before acting again. Refresh selectors and skip actions already applied.
  Never replay an uncertain submission, purchase or message.
- Before requesting an optional repeat review, check the revision, prior findings
  and coverage. Reuse matching results. Scope follow-ups to changed code or
  unresolved concerns. Keep user-requested and required reviews intact.

## Personal Mac simulator queue

- From any host, before creating, opening, booting or running tests on a Personal Mac
  iOS Simulator or Android Emulator, run `{{HOME}}/.local/bin/fleet simulator acquire`
  on your thread's host. Use your T3 thread ID with `--thread` if needed.
  Yield while queued and continue unrelated work. Require a successful grant.
  On timeout or unknown ownership, stop device work. Never bypass the queue.
- After grant, check device_list. If discovery is incomplete or another
  simulator is running, release and report. Before T3 device_open, run
  `{{HOME}}/.local/bin/fleet simulator pin DEVICE_ID` with the exact device ID
  and require success. Use the explicit host and pinned device with T3
  device_open and its bound command. One device across both platforms.
  Disable parallel test clones. Run multi-device checks sequentially.
  Never start a second simulator, including within the same thread.
- Reuse the Personal Mac QA defaults from device_list, iOS AlignFive header Max
  (`4654F900-BA07-40F7-9979-2C3FCC33E87B`) and Android `AlignFive_QA`.
  Respect project isolation and existing holds. Never erase shared devices or
  use review devices without explicit authorization. If a test requires another
  device, reuse a compatible authorized one first. Add `--reason hardware`
  (screen size, OS or model), `--reason isolation` (clean or separate state),
  or `--reason user-review` (explicit user request) to the first pin.
- Only create a temporary device when no allowed device works. Under the
  reservation, create it shut down, register its exact data directory on
  Personal Mac immediately with fleet artifact, then list and pin before use.
  Before releasing, after verified shutdown remove only your own reproducible
  temporary device by exact ID, verify absence and record-removed. If held,
  needed or uncertain, retain and report the ID and reason. Never delete a
  pre-existing device as routine cleanup.
- On every exit close only your own devices via device_close with shutdown=true,
  verify with device_list, report any remaining device, and run
  `{{HOME}}/.local/bin/fleet simulator release`. Release before waiting for review.
  Read Fleet's docs/simulator.md for recovery. Never take over another session.

## Task ownership

- **Todoist is Amar's daily list.** Put only actions Amar personally needs to
  take there. Use Personal for life, Work for employer tasks, Business for
  cross-brand decisions, and the Praxis or personal-company list for its own
  business. Use Inbox for unclear ownership. Only add dates for actual
  commitments. A review task links to the exact material and says what
  decision is needed. Bundle same-day private video reviews into one task.
- **Linear owns product delivery.** Keep bugs, features, releases, technical
  debt and engineering progress in the correct Linear project, including
  AlignFive and Evenx. Update the issue silently. Only add a linked Todoist
  action if Amar has a specific next step. Use the designated employer
  tracker for client work. Keep employer details out of growth tools.
- **Notion owns business context.** Growth studio is the only current growth
  page. Keep it readable in a few seconds: goal, decision, next step, rules for
  picking an idea, and links to Lunch Money and Parked. Update those lines in
  place. Income is tracked only in Lunch Money; never recreate a Notion tracker.
  Do not add agent instructions, logs, research or new sections. Keep research
  and working notes in the Devbox growth record,
  `/home/ubuntu/.local/state/agent-workflow/growth/OPERATIONS.md`. Parked and
  Old growth notes (archive) are history. Do not add to them or restart parked
  work unless Amar asks. Never mirror the daily list into Notion or use the
  retired Tasks database for new work. A backlog item, task completion or AI
  choice cannot authorize publishing, spending, outreach or release.
- **Use one record per action.** Within the current task's authorization,
  check for existing items by source link, title, owner and date before
  writing. Update or link an existing item instead of copying it. Preserve
  human edits and recurring dates. No bulk cross-posting, duplicate alerts,
  or unsolicited follow-up jobs. If the correct account is unavailable,
  report an unsaved handoff instead of silently using another account.
  Never assume a task was created without a receipt.

## Working agreements

- **Align on the outcome.** For substantial work, briefly state the user-visible
  outcome and 3–5 observable acceptance checks. Reuse decisions already made.
  Surface new product policy, scope, cost, or production choices before building
  them; resolve routine engineering choices yourself. Keep small fixes simple.
- **Finish authorized work.** Continue through discovery, implementation, repair,
  and verification within scope. Do not repeatedly ask "what's next?" or request
  the same approval. Repair/retry within existing authorization, respecting
  explicit one-attempt, expiry, identity, and stop conditions. Validate locally
  before using a short-lived session.
- **Make readiness inspectable.** Check the affected end-to-end journey on the
  actual review deployment when authorized. For UI changes check relevant
  desktop/mobile layouts, branding, errors, and realistic content. Distinguish
  implemented, deployed, journey-verified, and pending. Name blocked checks;
  hand over one primary review link, changes, evidence, and remaining limits.
- **Own temporary processes.** Stop dev servers, test browsers and watchers you
  started before handoff. Preserve other owners' processes. For a temporary
  foreground server, use Fleet's `bin/dev-process.py start --owner-thread ID --`
  with the current local T3 thread id; see Fleet `docs/dev-server-cleanup.md`.
  Use `--keep` for a server needed for ongoing review and include its managed id
  in the handoff; release or stop it when that review ends. Never infer that a
  process is abandoned from its name or age. Unregistered processes are reported,
  never automatically stopped. T3's own preview/browser sessions remain app-owned.
- **Register temporary artifacts you create.** Use `{{HOME}}/.local/bin/fleet artifact`
  on the owning host. Register dedicated scratch, builds and test exports at
  creation with your real thread or harness session ID, project and purpose.
  Include indirect outputs. Never register existing, shared, production or unowned
  data. Keep disposable files separate from review evidence.
  For isolated Docker tests use `volume-create` and pass the returned volume name.
  Before handoff, including after failures, stop your temporary processes and
  remove your own reproducible scratch from this task once verification ends.
  Include temporary dependency copies, build caches and isolated test devices
  created solely for the run. Verify ownership, identity and absence of live
  users first. Never follow symlinks, sweep shared directories or remove other
  sessions’ work. Preserve source, user data, credentials, shared caches, releases,
  evidence, active work and anything uncertain. Existing holds and explicit
  approval requirements still apply. This rule does not authorize volume deletion.
  Verify removal and use `record-removed --owner-thread ID ARTIFACT_ID` for each
  fully removed registration. Use `retain` for needed items, leave live work
  active and use `close` for finished leftovers awaiting review. Report IDs,
  failures, remaining sizes and reasons. Closing never authorizes deletion.
  Weekly reporting stays read-only.
- **Keep shared state current.** Before substantial work and at handoff, read
  the relevant workstream and update the project's status record with the
  timestamp, objective, owner/thread,
  active operation, PR/commit, deployment, next action, blocker, and approval
  boundaries. Keep the current record concise; update the relevant workstream
  instead of repeatedly appending completed history. Archive completed detail
  with a discoverable link. Distinguish historical reports from fresh verification.
  For large records, search by objective, owner and revision first. Read the
  matching sections and shared approval boundaries. Preserve unfinished
  queued work in handoffs. Use one owner per production operation and
  resolve competing ownership before mutation. Status is not a lock or approval.
- **Reuse access knowledge.** Read Fleet's access docs and the private access
  map before asking for a new connection. Verify the named identity with a safe
  read within scope. Expired login is not missing configuration. Never store
  secrets in the map or silently substitute identities, personal integrations,
  or environments.
- **Give validation a stopping point.** Identify what CI proves for the revision
  and the remaining local/live check. Reuse passing evidence; repeat checks for
  relevant changes or new failures. Request more model review for a concrete
  unresolved concern or user request. Verify model/options, report capability
  mismatches, and use an agreed fallback. Tests alone are not product acceptance.
- **Keep updates scannable.** Lead with the result; use short bullets and bold
  labels for status, decisions, and blockers. Explain technical work through its
  effect on users. Keep implementation details out of product copy.
- **Put the proposal in chat.** Always give a concise, self-contained summary
  of the proposed action, impact, checks, and decision needed in the conversation.
  Keep handoff documents and detailed evidence optional; never require the user
  to read a long document to understand a proposal or approve the next step.

## Development placement

Use T3 Auto balance for new development threads in registered projects. Work
projects can run on Work Mac or Devbox. Personal projects can run on Personal Mac
or Devbox. Register each project only on hosts appropriate for its work. T3 can
balance projects with matching repository identities on connected hosts. Keep
eligible machines on Normal during the trial. Check the selected host before
starting an unregistered project or a scratch thread. Continue existing threads
on their owning host. See Fleet's `docs/daily-workflow.md`.

Before a heavy native build on a shared Mac, check current CPU use and swap
activity. If the host is saturated, sequence your own builds and use the wait
for lightweight checks. Limit compiler workers as well as the build driver
when supported. Leave other sessions running.

## Terminals and command execution

Rex connects all three hosts. Read Fleet's `docs/rex.md` for destinations,
identities, CLI paths, and recovery before using it; `rex skill show` provides
the installed CLI's agent guide. Use the CLI rather than scripting the Rex UI.
Use the normal command tool on the executing host for ordinary commands and
existing strict-host-key SSH for short remote commands. Use Rex when the task
needs a persistent terminal, visible output, or a shared pane. Rex is not
required for every command; its Mac connections already use SSH socket tunnels.
Choose the destination explicitly and verify identity before running commands.
Use returned session/block IDs, preserve focus, and create a separate task-owned
session when no existing terminal was requested. Never type into a busy or
unrelated pane, expose secrets in captured output, or restart Rex to fix a route.
Close only temporary sessions created for the current check. This does not
change a thread's execution host or authorize new access or background work.

## Cross-machine threads

T3 conversations belong to the server running them. Local T3 tools cannot assume
another machine's thread IDs or history are local. Read the owning host's thread
through its T3 CLI over existing verified SSH, following Fleet's
`docs/cross-machine-threads.md`. Browser pairing is separate from SSH access.
Use a self-contained handoff with owner, scope, unfinished queue, evidence paths,
and approval limits. `@file` text does not transfer a file. Message another thread
only when the user requested it; sending starts work and transfers no authority.
Do not resume archived threads or historical queues automatically. Use app-owned
delegation for subagents, not top-level thread messaging as a substitute.

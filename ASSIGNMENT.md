# Challenge Assignment — tool-library

Trial ID: `2026-12-25-tool-library`
Organizer: this week's brief-challenge organizer (parent agent session)
Assigned: 2026-12-25

## Organizer inputs

| Input | Value |
|---|---|
| Business brief | The full brief below is your assignment. |
| Workspace | `/Users/miyako/Documents/GitHub/4d-brief-challenges/2026-12-25/apps/tool-library` (isolated, writable; currently empty — initialize Git baseline there) |
| Skillset | Canonical skills at `/Users/miyako/.copilot/repos/copilot-worktrees/skills/miyako-probable-sniffle/4d-skills`, pinned commit `449dad8f341018fc8cea612004401faccf2012d1` (branch `miyako-application-brief-skill`). Read-only; do not edit. |
| Runtime | macOS, arm64. 4D 21.3 LTS build 100719 is installed at `/Applications/4D 21.3 LTS (100719)/4D.app`; `tool4d` build 21.100719 at `/Applications/4D 21.3 LTS (100719)/tool4d.app/Contents/MacOS/tool4d`. Use the owning skills for tool provisioning and LSP/compile/runtime checks. GUI access may be limited; record exactly what you can validate. |
| Deadline | UTC start `2026-12-25T06:55:00Z`; absolute deadline `2026-12-25T10:55:00Z` (14,400 seconds). Stop all development and owned processes by the deadline. The parent organizer session is the controller; if it is unreachable, self-enforce this deadline and record the limitation. |
| Evidence | Durable directory `/Users/miyako/Documents/GitHub/4d-brief-challenges/2026-12-25/evidence/tool-library` (outside the workspace). Copy sanitized validation evidence, screenshots, notes and final source commit info there; also commit sanitized trial notes in the workspace repository. |
| Images | Optional. Organizer-approved provider: `llm-pi-ai-openrouter` (image generation only). Resolve endpoint/model/credential from the process environment without printing or storing the secret. Maximum 3 calls, no retries, no other provider, no text/code use. If the provider/credential/endpoint is unavailable or cannot be isolated safely, record that and create original local vector artwork instead. The finished app must work offline without the key. |
| Evaluation | Actual user and 4D developer reviews are pending; do not simulate or claim them. |

## How to execute

1. Read the challenge skill and prompt carefully:
   - `/Users/miyako/.copilot/repos/copilot-worktrees/skills/miyako-probable-sniffle/4d-skills/skills/create-new-application-from-brief/SKILL.md`
   - `/Users/miyako/.copilot/repos/copilot-worktrees/skills/miyako-probable-sniffle/4d-skills/skills/create-new-application-from-brief/references/agent-prompt.md`
   - `/Users/miyako/.copilot/repos/copilot-worktrees/skills/miyako-probable-sniffle/4d-skills/skills/create-new-application-from-brief/references/learning-and-feedback.md`
   Follow all routes in the skill's route table, owning skills included.
2. Work only in the workspace above. You are the sole designer and developer;
   do not delegate coding, design or reasoning to any other agent, model, API,
   MCP service or local model. The image-only endpoint above is the sole
   external model use permitted.
3. Build the application end-to-end within the deadline, following the
   agent prompt's checkpoints. Record trial notes and sanitized evidence.
4. When finished, send a concise final report: status (complete/incomplete/blocked),
   branch and commit, workflow and distinctive interaction, syntax/compile/runtime
   outcomes separately, how to launch, remaining defects, and evidence paths.

## Assigned brief

## 9. Tool library: circular inventory

A neighbourhood tool library lends equipment and needs to manage overdue
returns and maintenance holds. Build member checkout, return and inspection.
Consider a shelf view with tool silhouettes, loan-duration rings and a
distinct maintenance lane.

**Acceptance:** Checkout two sample tools, reject checkout of a tool on
maintenance hold, return one with a failed inspection and verify it cannot
be lent again. The overdue and available-tool summaries match known dates.
**Defer:** Membership billing, identity verification and physical locks.
**Learning focus:** Availability policies, repeat actions and date fixtures.

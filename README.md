# Common Ground · Tool Library

> `4d-demo-tool-library-ai` — a fully automated 4D back-office demo built from a business brief.

A 4D back-office app for a neighbourhood tool library: shelf cards with loan-duration rings, a maintenance-hold lane, checkout and return-inspection at the front desk, and a replayable tour.

**Challenge commit:** `ceccc175` (original application commit before this README was assembled)
**Brief:** Tool library: circular inventory
**Built:** 2026-12-25 on macOS arm64 with 4D 21.3 LTS (build 100719)

## Screenshots

![The seeded Common Ground shelf in the running 4D application.](docs/screenshots/shelf-initial.png)

*The seeded Common Ground shelf in the running 4D application.*
![Shelf after two checkouts and a failed return.](docs/screenshots/shelf-walk-state.png)

*Shelf after two checkouts and a failed return.*

## Business brief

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

## How this project was created — fully automated, from brief to 4D app

This application was produced in one autonomous run of the **`create-new-application-from-brief`** challenge. A human organizer selected the brief, fixed the isolated workspace, pinned the skillset commit, supplied the runtime, deadline, evidence destination and (optionally) an image-generation provider. From that point, the agent did the design, coding, schema, sample data, tutorial, validation and evidence without manual code edits.

The run followed the challenge's own contract:

1. **Preflight** — initialize Git, inspect the target 4D runtime, record the skillset commit and the supported 4D version.
2. **Sketch and design** — summarize the operator and daily pain, sketch two interaction concepts, pick one, and define the smallest valuable end-to-end workflow.
3. **Build** — create the 4D project (catalog, ORDA data layer, forms, startup method, methods, CSS/SVG), deterministic synthetic sample data, non-destructive startup seeding, and an in-app tutorial.
4. **Validate** — run syntax diagnostics, schema/form checks, a real whole-project compile, and runtime acceptance/reopen tests. Each gate is recorded separately; static previews are labelled as previews.
5. **Hand off** — commit source and trial notes, retain sanitized evidence outside the workspace, and report defects, untested paths and limitations honestly.

### Agent and harness

- **Model:** Particle-1 (`freepi/particle`), served by the FreePi provider. One autonomous agent session per brief.
- **Agent harness:** DeepSeek Harness, FreePi Desktop profile (web GUI session).
- **Independence:** the challenge agent was the sole designer and developer. No coding or design was delegated to other agents or models. The optional image-only endpoint was the only permitted external model use; **0 image-generation calls were made** — all artwork is original local SVG/form design.
- **Run date:** 2026-12-25.
- **Skillset:** `miyako/skills` at commit `449dad8f341018fc8cea612004401faccf2012d1` (branch `miyako-application-brief-skill`).

### Skills referenced

The run was governed by `create-new-application-from-brief` and routed implementation and validation through the canonical 4D skills named in its route table, including:

`create-new-application-from-brief`, `4dproject`, `4dtools`, `4dcomponents`, `4dcatalog`, `4dorda`, `4dstartup`, `4dform`, `4dmethods`, `4dcss`, `polish-ui-pass`, `4dlang`, `4dlsp`, `4dcompile-errors`, `4dcli`, `4dlocalise`, `demo-sample-data`, `demo-data-distribution`, `demo-shareable-repo`.

### Run statistics

Measured from the harness session record for this brief (a single turn):

| Metric | Value |
|---|---|
| Total tokens processed | 8,601,202 |
| — uncached input tokens | 244,671 |
| — cached input tokens (cache read) | 8,242,688 |
| — output tokens | 113,843 |
| Actual working time | 31m 18s (model 26m 51s + tools 4m 28s) |
| Agent steps | 104 |
| Agent turns | 1 |

The **actual working time** is the agent's model time plus tool execution time from the harness statistics, not the elapsed wall-clock duration. Token counts include cached prompt reads that dominate long autonomous runs.

### Validation at handoff

- 31/31 acceptance checks PASS, including maintenance-hold rejection and failed inspection.
- LSP 0 diagnostics; whole-project compile success with 0 errors and 0 warnings.
- Real 4D.app startup verified: the shelf renders. Two root causes of a blank startup window were fixed (wrong initial form page; HFS path used in the file URL).
- No 4D GUI process left running after verification.

The application documentation, launch instructions, tutorial, design notes and full validation evidence are preserved in this repository. The original project README follows below.

---

# Common Ground · Tool Library

A 4D 21.3 LTS back-office app for a neighbourhood tool library. The shelf is the
main surface: each tool is a single record, its loan duration is shown as a ring,
and tools awaiting repair live in a separate, striped maintenance lane. A front
desk beside the shelf handles member checkout and return-inspection, and the 4D
project is the only writer of business records.

![Shelf after two checkouts and a failed return](<docs/screenshots/shelf-walk-state.png>)

## Run it

Requirements: 4D 21.3 LTS build 100719 or later in the 21.x line.

1. Open `Project/ToolLibrary.4DProject` in 4D.
2. Let 4D compile the project, then choose **Run > Test application** (or press
   F5). The app opens its own window, titled “Common Ground - Tool Library”.
3. On a fresh data file the startup method creates three members, eight tools,
   one overdue loan and two historic inspections. It pins the shelf snapshot to
   **25 December 2026** so every count and loan ring can be checked against known
   dates.
4. Use **Help & tour** in the top bar for the hands-on guide. The tour is UI-only
   and can be skipped or replayed. It does not write to the database.

The app is self-contained: all artwork is inline SVG, all CSS and JavaScript is
bundled under `Resources/web`, and no network request is made at runtime.

## Acceptance walk

The opening state is **5 available, 1 on loan, 1 overdue, 2 on hold** (8 tools in
all).

1. With a borrower selected, pick **Cordless drill** and press **Check out**.
2. Pick **Random orbital sander** and press **Check out**.
   The shelf is now **3 available, 3 on loan**; the overdue ladder is unchanged.
3. Pick **Circular saw** in the maintenance hold bay. Checkout is blocked by
   policy and the desk shows the repair reason. The card and the API both refuse
   the action.
4. Pick **Cordless drill**, enter **Chuck guard cracked**, and press **Fail &
   hold**. The drill moves to the hold bay; available stays at 3 and on-hold
   becomes 3.
5. Try to lend the drill again. The desk refuses it because a failed inspection
   leaves the tool in `MaintenanceHold`.

Expected after the walk: **3 available, 2 on loan, 1 overdue, 3 on hold**.
The second checkout can be returned through **Pass & return** to bring the
available count to 4.

## Rules and data

`AppMeta.referenceDate` is the single date basis for the shelf. Overdue means an
`OnLoan` record whose `dueOn` is before that date. Checkout due dates are
computed from the same reference date, so a fixture does not drift as the clock
moves.

```
Available  ── checkout ─────────────────────────────► OnLoan
OnLoan     ── pass inspection ──────────────────────► Available
OnLoan     ── fail inspection (note required) ──────► MaintenanceHold
MaintenanceHold ── repair must be handled outside this desk ─┘
```

| Table | Purpose | Important fields |
| --- | --- | --- |
| `Tools` | One record per physical tool | `assetCode`, `status`, `holdReason`, `maintenanceSince`, `loanDays`, `silhouette` |
| `Members` | Borrowers | `fullName`, `email`, `active` |
| `Loans` | One row per checkout | `toolID`, `memberID`, `checkedOutOn`, `dueOn`, `returnedOn`, `state`, `inspectionNote` |
| `Inspections` | Immutable audit of each return | `toolID`, `loanID`, `passed`, `note`, `inspectedOn` |
| `AppMeta` | Seed version and date fixture | `seedVersion`, `referenceDate` |

Statuses are exactly `Available`, `OnLoan` and `MaintenanceHold`; loan states are
`OnLoan`, `ReturnedPassed` and `ReturnedFailed`. Checkout and return-inspection
each run in a 4D transaction. Repeated actions are rejected instead of silently
creating a second active loan or a second inspection.

The browser layer only calls three project methods:

- `API_State` — complete shelf snapshot, member list and recent inspections.
- `API_Checkout` — validates availability and member, then writes a loan.
- `API_ReturnInspect` — validates the loan and note, then writes inspection and
  tool state atomically.

## Validation

All three gates were run against the same source:

| Gate | Result |
| --- | --- |
| 4D language server syntax check | 13 files, 0 diagnostics |
| 4D compile (`arm64_macOS_lib`, `x86_64_generic`) | success, 0 errors, 0 warnings |
| Acceptance suite | 31 of 31 checks passed; final fixture **4 available, 1 on loan, 1 overdue, 3 on hold** |

The acceptance suite is `TEST_Run`; it runs on a brand-new data file and writes
`test-report.json`. It covers both checkout samples, a maintenance checkout
rejection, the failed inspection, the attempted reloan, repeat-return guards,
passing return, note validation and seed idempotency.

Reproduce from the project directory with:

```bash
"/Applications/4D 21.3 LTS (100719)/tool4d.app/Contents/MacOS/tool4d" \
  --project "$PWD/Project/ToolLibrary.4DProject" \
  --startup-method=TEST_Run \
  --data "$PWD/Data/AcceptanceTest.4DD" --create-data --skip-onstartup
```

The 4D desktop app was also launched against a clean data file and the real
window was captured after the front end had loaded. The startup path needed two
corrections: the form had been opening page 0 instead of the Web Area page, and
the URL had been built by prefixing `file://` to an HFS-style `platformPath`.
The final form method uses `FORM GOTO PAGE(1; *)` and converts the path with
`Convert path system to POSIX` before opening `file://` + the POSIX path.

Evidence is collected in
[`docs/screenshots`](docs/screenshots):

- `validation/acceptance-test-report.json` — every check with expected and actual
  values.
- `validation/compile.json` — compiler result.
- `screenshots/shelf-initial.png` — real 4D window, clean first-run shelf.
- `screenshots/shelf-walk-state.png` — real 4D window after two checkouts and a
  failed return.
- `tool-logs/` — raw syntax, compile and test logs.

## Deliberate limits

Membership billing and identity verification are outside this challenge. Cards
and borrower details are illustrative fixtures. A maintenance hold has no
in-app “clear repair” action: returning a tool into service is a deliberate
maintenance task, not part of the desk's checkout/return loop. Physical locks
and label printing are also deferred. The app is optimized for a desktop 4D
window; its shelf reflows, but it has no public mobile endpoint.

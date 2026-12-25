# Common Ground · Tool Library

A 4D 21.3 LTS back-office app for a neighbourhood tool library. The shelf is the
main surface: each tool is a single record, its loan duration is shown as a ring,
and tools awaiting repair live in a separate, striped maintenance lane. A front
desk beside the shelf handles member checkout and return-inspection, and the 4D
project is the only writer of business records.

![Shelf after two checkouts and a failed return](<../../evidence/tool-library/screenshots/shelf-walk-state.png>)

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
[`evidence/tool-library`](../../evidence/tool-library):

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

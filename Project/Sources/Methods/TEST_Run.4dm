//%attributes = {"invisible":true}
// Acceptance fixture test. Run against a fresh data file:
// tool4d --project Project/ToolLibrary.4DProject --startup-method=TEST_Run
//        --data Data/test.4DD --create-data --skip-onstartup
// It writes test-report.json at the project root for durable evidence.
MESSAGES OFF
var $results : Collection
$results:=New collection()
var $started : Text
$started:=Timestamp
var $state : Object
var $ref : Date
var $res : Object
var $s : Object
var $tool : cs.ToolsEntity
var $member : cs.MembersEntity
var $drill : cs.ToolsEntity
var $sander : cs.ToolsEntity
var $saw : cs.ToolsEntity
var $ladder : cs.ToolsEntity
var $drillLoanID : Integer
var $sanderLoanID : Integer

// 1. Fresh seed and known-date baseline.
$state:=API_State()
$ref:=SEED_ReferenceDate()
TEST_Check("fresh seed reports ok"; ($state.seedState="ok"); "ok"; $state.seedState; $results)
TEST_Check("reference date is a date"; ($ref>!00-00-00!); "not empty"; DateText($ref); $results)
$s:=$state.summary
TEST_Check("baseline available count"; ($s.available=5); "5"; String($s.available); $results)
TEST_Check("baseline active loan count"; ($s.onLoan=1); "1"; String($s.onLoan); $results)
TEST_Check("baseline overdue count"; ($s.overdue=1); "1"; String($s.overdue); $results)
TEST_Check("baseline maintenance count"; ($s.maintenance=2); "2"; String($s.maintenance); $results)

$drill:=ds.Tools.query("assetCode = :1"; "TL-001")[0]
$sander:=ds.Tools.query("assetCode = :1"; "TL-002")[0]
$saw:=ds.Tools.query("assetCode = :1"; "TL-003")[0]
$ladder:=ds.Tools.query("assetCode = :1"; "TL-004")[0]
$member:=ds.Members.query("fullName = :1"; "Maya Chen")[0]

// 2. Checkout two sample tools.
$res:=API_Checkout(New object("toolID"; $drill.ID; "memberID"; $member.ID))
TEST_Check("first sample checkout succeeds"; ($res.ok=True); "ok=true"; String($res.ok)+" / "+String($res.code); $results)
$drillLoanID:=$res.loanID
$res:=API_Checkout(New object("toolID"; $sander.ID; "memberID"; $member.ID))
TEST_Check("second sample checkout succeeds"; ($res.ok=True); "ok=true"; String($res.ok)+" / "+String($res.code); $results)
$sanderLoanID:=$res.loanID
$state:=API_State()
$s:=$state.summary
TEST_Check("available after two checkouts"; ($s.available=3); "3"; String($s.available); $results)
TEST_Check("active loans after two checkouts"; ($s.onLoan=3); "3"; String($s.onLoan); $results)
TEST_Check("overdue unchanged on known dates"; ($s.overdue=1); "1"; String($s.overdue); $results)

// 3. Maintenance hold rejects checkout and does not write a loan.
$res:=API_Checkout(New object("toolID"; $saw.ID; "memberID"; $member.ID))
TEST_Check("maintenance checkout rejected"; ($res.ok=False); "ok=false"; String($res.ok)+" / "+String($res.code); $results)
TEST_Check("maintenance rejection names the policy"; ($res.code="MAINTENANCE_HOLD"); "MAINTENANCE_HOLD"; String($res.code); $results)
$state:=API_State()
$s:=$state.summary
TEST_Check("held tool creates no availability change"; (($s.available=3)&($s.onLoan=3)); "3 / 3"; String($s.available)+" / "+String($s.onLoan); $results)

// 4. Failed inspection and the follow-on policy block.
$res:=API_ReturnInspect(New object("loanID"; $drillLoanID; "passed"; False; "note"; "Chuck guard cracked"))
TEST_Check("failed return succeeds"; ($res.ok=True); "ok=true"; String($res.ok)+" / "+String($res.code); $results)
TEST_Check("failed return code"; ($res.code="RETURNED_FAILED"); "RETURNED_FAILED"; String($res.code); $results)
$state:=API_State()
$s:=$state.summary
TEST_Check("failed return increases holds"; ($s.maintenance=3); "3"; String($s.maintenance); $results)
TEST_Check("failed return reduces active loans"; ($s.onLoan=2); "2"; String($s.onLoan); $results)
$res:=API_Checkout(New object("toolID"; $drill.ID; "memberID"; $member.ID))
TEST_Check("tool cannot be lent after failed inspection"; ($res.ok=False); "ok=false"; String($res.ok)+" / "+String($res.code); $results)
TEST_Check("post-failure rejection code"; ($res.code="MAINTENANCE_HOLD"); "MAINTENANCE_HOLD"; String($res.code); $results)
$res:=API_ReturnInspect(New object("loanID"; $drillLoanID; "passed"; False; "note"; "Second attempt"))
TEST_Check("repeat return is rejected"; ($res.ok=False); "ok=false"; String($res.ok)+" / "+String($res.code); $results)
TEST_Check("repeat return code"; ($res.code="ALREADY_RETURNED"); "ALREADY_RETURNED"; String($res.code); $results)

// 5. Passing return returns the item to the shelf.
$res:=API_ReturnInspect(New object("loanID"; $sanderLoanID; "passed"; True; "note"; "Clean and complete"))
TEST_Check("passed return succeeds"; ($res.ok=True); "ok=true"; String($res.ok)+" / "+String($res.code); $results)
$state:=API_State()
$s:=$state.summary
TEST_Check("passing return restores availability"; ($s.available=4); "4"; String($s.available); $results)
TEST_Check("only seeded overdue loan remains"; ($s.overdue=1); "1"; String($s.overdue); $results)
TEST_Check("maintenance holds persist"; ($s.maintenance=3); "3"; String($s.maintenance); $results)

// 6. Validation and idempotency.
$res:=API_ReturnInspect(New object("loanID"; $drillLoanID; "passed"; True; "note"; "x"))
TEST_Check("already-returned guard holds for pass path"; ($res.ok=False); "ok=false"; String($res.ok)+" / "+String($res.code); $results)
var $ladderLoans : cs.LoansSelection
$ladderLoans:=ds.Loans.query("toolID = :1 and state = :2"; $ladder.ID; "OnLoan")
$res:=API_ReturnInspect(New object("loanID"; $ladderLoans[0].ID; "passed"; False; "note"; ""))
TEST_Check("failed inspection requires a note"; ($res.ok=False); "ok=false"; String($res.ok)+" / "+String($res.code); $results)
TEST_Check("missing note code"; ($res.code="NOTE_REQUIRED"); "NOTE_REQUIRED"; String($res.code); $results)
var $seedAgain : Boolean
$seedAgain:=SEED_Ensure()
TEST_Check("seed gate remains idempotent"; $seedAgain; "true"; String($seedAgain); $results)
TEST_Check("inventory still has eight tools"; (ds.Tools.all().length=8); "8"; String(ds.Tools.all().length); $results)

var $allPass : Boolean
$allPass:=True
var $i : Integer
For ($i; 0; $results.length-1)
	If (Not($results[$i].passed))
		$allPass:=False
	End if
End for
$state:=API_State()
var $report : Object
$report:=New object()
$report.trial:="2026-12-25-tool-library"
$report.generatedAt:=Timestamp
$report.startedAt:=$started
$report.referenceDate:=DateText($ref)
$report.engine:="tool4d 21.3 LTS build 21.100719"
$report.allPassed:=$allPass
$report.checks:=$results
$report.finalSummary:=$state.summary
File("/PACKAGE/test-report.json").setText(JSON Stringify($report; *))
If ($allPass)
	File("/PACKAGE/test-status.txt").setText("PASS")
Else
	File("/PACKAGE/test-status.txt").setText("FAIL")
End if
QUIT 4D

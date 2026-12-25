//%attributes = {"invisible":true}
// Return is inseparable from inspection. A failed result atomically moves the tool
// to MaintenanceHold, which makes the next checkout attempt a policy rejection.
#DECLARE($request : Object) -> $response : Object
$response:=New object("ok"; False; "code"; "INVALID_REQUEST"; "message"; "Return could not be completed.")
SEED_Ensure()
var $ref : Date
$ref:=SEED_ReferenceDate()
If (Undefined($request.loanID)) | Undefined($request.passed)
	$response.message:="Choose a loan and an inspection outcome."
	return $response
End if
var $loanID : Integer
var $loan : cs.LoansEntity
var $tool : cs.ToolsEntity
$loanID:=$request.loanID
$loan:=ds.Loans.get($loanID)
If ($loan=Null)
	$response.code:="LOAN_NOT_FOUND"
	$response.message:="That loan could not be found."
	return $response
End if
If ($loan.state# "OnLoan")
	$response.code:="ALREADY_RETURNED"
	$response.message:="This tool has already been returned."
	return $response
End if
$tool:=ds.Tools.get($loan.toolID)
If ($tool=Null)
	$response.code:="TOOL_NOT_FOUND"
	$response.message:="The loan points to a missing tool."
	return $response
End if

var $passed : Boolean
$passed:=False
If ($request.passed=True)
	$passed:=True
End if
var $note : Text
$note:=""
If (Not(Undefined($request.note))) & ($request.note#Null)
	$note:=String($request.note)
End if
If (Not($passed)) & (Length($note)=0)
	$response.code:="NOTE_REQUIRED"
	$response.message:="Describe the fault before placing the tool on maintenance hold."
	return $response
End if
If (Length($note)=0)
	$note:="Passed on inspection"
End if

var $status : Object
var $inspection : cs.InspectionsEntity
Try
	ds.startTransaction()
	$loan.returnedOn:=$ref
	$loan.inspectionNote:=$note
	If ($passed)
		$loan.state:="ReturnedPassed"
	Else
		$loan.state:="ReturnedFailed"
	End if
	$status:=$loan.save()
	If (Not($status.success))
		ds.cancelTransaction()
		$response.code:="SAVE_FAILED"
		$response.message:="The loan return could not be saved."
		return $response
	End if

	$inspection:=ds.Inspections.new()
	$inspection.toolID:=$tool.ID
	$inspection.loanID:=$loan.ID
	$inspection.passed:=$passed
	$inspection.note:=$note
	$inspection.inspectedOn:=$ref
	$status:=$inspection.save()
	If (Not($status.success))
		ds.cancelTransaction()
		$response.code:="SAVE_FAILED"
		$response.message:="The inspection could not be saved."
		return $response
	End if

	If ($passed)
		$tool.status:="Available"
		$tool.holdReason:=""
	Else
		$tool.status:="MaintenanceHold"
		$tool.holdReason:=$note
		$tool.maintenanceSince:=$ref
	End if
	$status:=$tool.save()
	If (Not($status.success))
		ds.cancelTransaction()
		$response.code:="SAVE_FAILED"
		$response.message:="The tool status could not be updated."
		return $response
	End if

	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$response.code:="COMMIT_FAILED"
		$response.message:="The return could not be committed. Please try again."
		return $response
	End if
Catch
	ds.cancelTransaction()
	$response.code:="SAVE_FAILED"
	$response.message:="The return could not be committed. Please try again."
	return $response
End try

$response.ok:=True
$response.inspectionID:=$inspection.ID
$response.loanID:=$loan.ID
If ($passed)
	$response.code:="RETURNED_PASSED"
	$response.message:=$tool.name+" passed inspection and is back on the available shelf."
Else
	$response.code:="RETURNED_FAILED"
	$response.message:=$tool.name+" failed inspection and is now on maintenance hold."
End if

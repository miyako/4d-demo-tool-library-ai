//%attributes = {"invisible":true}
// Creates a loan only when the tool is Available and the member is active.
// Maintenance hold is a policy rejection, not a validation warning.
#DECLARE($request : Object) -> $response : Object
$response:=New object("ok"; False; "code"; "INVALID_REQUEST"; "message"; "Checkout could not be completed.")
SEED_Ensure()
var $ref : Date
$ref:=SEED_ReferenceDate()
var $toolID : Integer
var $memberID : Integer
If (Undefined($request.toolID)) | Undefined($request.memberID)
	$response.message:="Choose a tool and a member first."
	return $response
End if
$toolID:=$request.toolID
$memberID:=$request.memberID
var $tool : cs.ToolsEntity
var $member : cs.MembersEntity
$tool:=ds.Tools.get($toolID)
$member:=ds.Members.get($memberID)
If ($tool=Null)
	$response.code:="TOOL_NOT_FOUND"
	$response.message:="That tool is no longer in the inventory."
	return $response
End if
If ($member=Null)
	$response.code:="MEMBER_NOT_FOUND"
	$response.message:="That member record no longer exists."
	return $response
End if
If (Not($member.active))
	$response.code:="MEMBER_INACTIVE"
	$response.message:="Membership is paused. Reactivate the member before lending."
	return $response
End if
If ($tool.status="MaintenanceHold")
	$response.code:="MAINTENANCE_HOLD"
	$response.message:=$tool.name+" is on maintenance hold and cannot be lent: "+$tool.holdReason
	return $response
End if
If ($tool.status="OnLoan")
	$response.code:="ALREADY_ON_LOAN"
	$response.message:=$tool.name+" is already out on loan."
	return $response
End if
If ($tool.status# "Available")
	$response.code:="NOT_AVAILABLE"
	$response.message:=$tool.name+" is not available for checkout."
	return $response
End if

var $status : Object
var $loan : cs.LoansEntity
Try
	ds.startTransaction()
	$loan:=ds.Loans.new()
	$loan.toolID:=$tool.ID
	$loan.memberID:=$member.ID
	$loan.checkedOutOn:=$ref
	$loan.dueOn:=$ref+$tool.loanDays
	$loan.state:="OnLoan"
	$loan.inspectionNote:=""
	$status:=$loan.save()
	If (Not($status.success))
		ds.cancelTransaction()
		$response.code:="SAVE_FAILED"
		$response.message:="The loan could not be saved."
		return $response
	End if
	$tool.status:="OnLoan"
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
		$response.message:="The checkout could not be committed. Please try again."
		return $response
	End if
Catch
	ds.cancelTransaction()
	$response.code:="SAVE_FAILED"
	$response.message:="The checkout could not be committed. Please try again."
	return $response
End try

$response.ok:=True
$response.code:="CHECKED_OUT"
$response.message:=$tool.name+" checked out to "+$member.fullName+". Due "+DateText($loan.dueOn)+"."
$response.loanID:=$loan.ID
$response.toolID:=$tool.ID
$response.due:=DateText($loan.dueOn)

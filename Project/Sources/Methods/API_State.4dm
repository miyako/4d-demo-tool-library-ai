//%attributes = {"invisible":true}
// Read model for the shelf. All joins are built as plain objects so the Web Area
// receives stable JSON rather than entity references.
#DECLARE -> $response : Object
var $seeded : Boolean
$seeded:=SEED_Ensure()
var $ref : Date
$ref:=SEED_ReferenceDate()

$response:=New object()
$response.ok:=True
$response.referenceDate:=DateText($ref)
$response.seedState:="ok"
If (Not($seeded))
	$response.seedState:="attention"
End if

var $toolList : Collection
$toolList:=New collection()
var $toolSel : cs.ToolsSelection
$toolSel:=ds.Tools.all().orderBy("assetCode asc")
var $available : Integer
var $onLoan : Integer
var $maintenance : Integer
var $overdue : Integer
$available:=0
$onLoan:=0
$maintenance:=0
$overdue:=0
var $i : Integer
var $tool : cs.ToolsEntity
var $loanSel : cs.LoansSelection
var $loan : cs.LoansEntity
var $member : cs.MembersEntity
var $toolObj : Object
var $loanObj : Variant
var $daysToDue : Integer
var $duration : Integer
var $elapsed : Integer
var $percent : Real

For ($i; 0; $toolSel.length-1)
	$tool:=$toolSel[$i]
	If ($tool.status="Available")
		$available:=$available+1
	End if
	If ($tool.status="OnLoan")
		$onLoan:=$onLoan+1
	End if
	If ($tool.status="MaintenanceHold")
		$maintenance:=$maintenance+1
	End if

	$toolObj:=New object()
	$toolObj.id:=$tool.ID
	$toolObj.code:=$tool.assetCode
	$toolObj.name:=$tool.name
	$toolObj.category:=$tool.category
	$toolObj.bin:=$tool.shelfBin
	$toolObj.silhouette:=$tool.silhouette
	$toolObj.status:=$tool.status
	$toolObj.holdReason:=$tool.holdReason
	$toolObj.maintenanceSince:=DateText($tool.maintenanceSince)
	$toolObj.loanDays:=$tool.loanDays
	$toolObj.activeLoan:=Null

	If ($tool.status="OnLoan")
		$loanSel:=ds.Loans.query("toolID = :1 and state = :2"; $tool.ID; "OnLoan")
		If ($loanSel.length>0)
			$loan:=$loanSel[0]
			$member:=ds.Members.get($loan.memberID)
			$daysToDue:=$loan.dueOn-$ref
			$duration:=$loan.dueOn-$loan.checkedOutOn
			$elapsed:=$ref-$loan.checkedOutOn
			$percent:=1
			If ($duration>0)
				$percent:=$elapsed/$duration
			End if
			If ($percent<0)
				$percent:=0
			End if
			If ($percent>1)
				$percent:=1
			End if
			If ($loan.dueOn<$ref)
				$overdue:=$overdue+1
			End if

			$loanObj:=New object()
			$loanObj.id:=$loan.ID
			$loanObj.memberID:=$loan.memberID
			If ($member#Null)
				$loanObj.memberName:=$member.fullName
			Else
				$loanObj.memberName:="Unknown member"
			End if
			$loanObj.checkedOut:=DateText($loan.checkedOutOn)
			$loanObj.due:=DateText($loan.dueOn)
			$loanObj.daysToDue:=$daysToDue
			$loanObj.ringPercent:=$percent*100
			$loanObj.overdue:=($loan.dueOn<$ref)
			$toolObj.activeLoan:=$loanObj
		End if
	End if
	$toolList.push($toolObj)
End for

var $memberList : Collection
$memberList:=New collection()
var $memberSel : cs.MembersSelection
$memberSel:=ds.Members.all().orderBy("fullName asc")
var $memberObj : Object
For ($i; 0; $memberSel.length-1)
	$member:=$memberSel[$i]
	$memberObj:=New object("id"; $member.ID; "name"; $member.fullName; "email"; $member.email; "active"; $member.active)
	$memberList.push($memberObj)
End for

// Recent inspection ledger, newest first. It makes the failed-return path visible
// after the shelf card has moved to the maintenance lane.
var $activity : Collection
$activity:=New collection()
var $inspectionSel : cs.InspectionsSelection
$inspectionSel:=ds.Inspections.all().orderBy("inspectedOn desc")
var $inspection : cs.InspectionsEntity
var $activityLoan : cs.LoansEntity
var $activityTool : cs.ToolsEntity
var $activityMember : cs.MembersEntity
var $activityObj : Object
var $count : Integer
$count:=0
For ($i; 0; $inspectionSel.length-1)
	If ($count>=5)
		Break
	End if
	$inspection:=$inspectionSel[$i]
	$activityLoan:=ds.Loans.get($inspection.loanID)
	$activityTool:=ds.Tools.get($inspection.toolID)
	$activityMember:=Null
	If ($activityLoan#Null)
		$activityMember:=ds.Members.get($activityLoan.memberID)
	End if
	$activityObj:=New object()
	$activityObj.id:=$inspection.ID
	If ($activityTool#Null)
		$activityObj.tool:=$activityTool.name
	Else
		$activityObj.tool:="Unknown tool"
	End if
	If ($activityMember#Null)
		$activityObj.member:=$activityMember.fullName
	Else
		$activityObj.member:="Unknown member"
	End if
	$activityObj.passed:=$inspection.passed
	$activityObj.note:=$inspection.note
	$activityObj.inspectedOn:=DateText($inspection.inspectedOn)
	$activity.push($activityObj)
	$count:=$count+1
End for

$response.referenceDate:=DateText($ref)
$response.tools:=$toolList
$response.members:=$memberList
$response.activity:=$activity
$response.summary:=New object("available"; $available; "onLoan"; $onLoan; "overdue"; $overdue; "maintenance"; $maintenance; "total"; $toolSel.length)

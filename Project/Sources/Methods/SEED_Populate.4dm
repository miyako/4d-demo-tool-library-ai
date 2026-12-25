//%attributes = {"invisible":true}
// Deterministic demo fixture, anchored to the day the database is first seeded.
// Sets are either all committed or none; no sample record is written outside the transaction.
#DECLARE -> $ok : Boolean
var $ref : Date
$ref:=Current date
var $status : Object
var $drill : cs.ToolsEntity
var $sander : cs.ToolsEntity
var $saw : cs.ToolsEntity
var $ladder : cs.ToolsEntity
var $tiller : cs.ToolsEntity
var $washer : cs.ToolsEntity
var $cutter : cs.ToolsEntity
var $heatgun : cs.ToolsEntity
var $maya : cs.MembersEntity
var $jonas : cs.MembersEntity
var $ellie : cs.MembersEntity
var $loan : cs.LoansEntity
var $history : cs.LoansEntity
var $failedHistory : cs.LoansEntity
var $inspection : cs.InspectionsEntity
var $meta : cs.AppMetaEntity

Try
	ds.startTransaction()

	// Members
	$maya:=ds.Members.new()
	$maya.fullName:="Maya Chen"
	$maya.email:="maya.chen@example.org"
	$maya.phone:="555-0101"
	$maya.joinedOn:=$ref-220
	$maya.active:=True
	$status:=$maya.save()
	If (Not($status.success))
		throw(1001; "Seed member save failed: "+String($status.statusText))
	End if

	$jonas:=ds.Members.new()
	$jonas.fullName:="Jonas Patel"
	$jonas.email:="jonas.patel@example.org"
	$jonas.phone:="555-0102"
	$jonas.joinedOn:=$ref-410
	$jonas.active:=True
	$status:=$jonas.save()
	If (Not($status.success))
		throw(1002; "Seed member save failed: "+String($status.statusText))
	End if

	$ellie:=ds.Members.new()
	$ellie.fullName:="Ellie Brooks"
	$ellie.email:="ellie.brooks@example.org"
	$ellie.phone:="555-0103"
	$ellie.joinedOn:=$ref-90
	$ellie.active:=True
	$status:=$ellie.save()
	If (Not($status.success))
		throw(1003; "Seed member save failed: "+String($status.statusText))
	End if

	// Tools. Silhouette keys select original SVG artwork in the web shelf.
	$drill:=ds.Tools.new()
	$drill.assetCode:="TL-001"
	$drill.name:="Cordless drill"
	$drill.category:="Power"
	$drill.shelfBin:="A1"
	$drill.silhouette:="drill"
	$drill.status:="Available"
	$drill.holdReason:=""
	$drill.loanDays:=7
	$status:=$drill.save()
	If (Not($status.success))
		throw(1010; "Seed tool save failed: "+String($status.statusText))
	End if

	$sander:=ds.Tools.new()
	$sander.assetCode:="TL-002"
	$sander.name:="Random orbital sander"
	$sander.category:="Power"
	$sander.shelfBin:="A2"
	$sander.silhouette:="sander"
	$sander.status:="Available"
	$sander.holdReason:=""
	$sander.loanDays:=7
	$status:=$sander.save()
	If (Not($status.success))
		throw(1011; "Seed tool save failed: "+String($status.statusText))
	End if

	$saw:=ds.Tools.new()
	$saw.assetCode:="TL-003"
	$saw.name:="Circular saw"
	$saw.category:="Power"
	$saw.shelfBin:="A3"
	$saw.silhouette:="saw"
	$saw.status:="MaintenanceHold"
	$saw.holdReason:="Frayed power cord - awaiting repair"
	$saw.maintenanceSince:=$ref-3
	$saw.loanDays:=5
	$status:=$saw.save()
	If (Not($status.success))
		throw(1012; "Seed tool save failed: "+String($status.statusText))
	End if

	$ladder:=ds.Tools.new()
	$ladder.assetCode:="TL-004"
	$ladder.name:="Extension ladder"
	$ladder.category:="Access"
	$ladder.shelfBin:="B1"
	$ladder.silhouette:="ladder"
	$ladder.status:="OnLoan"
	$ladder.holdReason:=""
	$ladder.loanDays:=7
	$status:=$ladder.save()
	If (Not($status.success))
		throw(1013; "Seed tool save failed: "+String($status.statusText))
	End if

	$tiller:=ds.Tools.new()
	$tiller.assetCode:="TL-005"
	$tiller.name:="Garden tiller"
	$tiller.category:="Garden"
	$tiller.shelfBin:="C1"
	$tiller.silhouette:="tiller"
	$tiller.status:="Available"
	$tiller.holdReason:=""
	$tiller.loanDays:=10
	$status:=$tiller.save()
	If (Not($status.success))
		throw(1014; "Seed tool save failed: "+String($status.statusText))
	End if

	$washer:=ds.Tools.new()
	$washer.assetCode:="TL-006"
	$washer.name:="Pressure washer"
	$washer.category:="Garden"
	$washer.shelfBin:="C2"
	$washer.silhouette:="washer"
	$washer.status:="Available"
	$washer.holdReason:=""
	$washer.loanDays:=5
	$status:=$washer.save()
	If (Not($status.success))
		throw(1015; "Seed tool save failed: "+String($status.statusText))
	End if

	$cutter:=ds.Tools.new()
	$cutter.assetCode:="TL-007"
	$cutter.name:="Tile cutter"
	$cutter.category:="Access"
	$cutter.shelfBin:="B2"
	$cutter.silhouette:="tilecutter"
	$cutter.status:="Available"
	$cutter.holdReason:=""
	$cutter.loanDays:=7
	$status:=$cutter.save()
	If (Not($status.success))
		throw(1016; "Seed tool save failed: "+String($status.statusText))
	End if

	$heatgun:=ds.Tools.new()
	$heatgun.assetCode:="TL-008"
	$heatgun.name:="Heat gun"
	$heatgun.category:="Power"
	$heatgun.shelfBin:="A4"
	$heatgun.silhouette:="heatgun"
	$heatgun.status:="MaintenanceHold"
	$heatgun.holdReason:="Trigger sticks - safety check"
	$heatgun.maintenanceSince:=$ref-1
	$heatgun.loanDays:=7
	$status:=$heatgun.save()
	If (Not($status.success))
		throw(1017; "Seed tool save failed: "+String($status.statusText))
	End if

	// One live overdue loan: the ladder was due two days before the snapshot.
	$loan:=ds.Loans.new()
	$loan.toolID:=$ladder.ID
	$loan.memberID:=$jonas.ID
	$loan.checkedOutOn:=$ref-5
	$loan.dueOn:=$ref-2
	$loan.state:="OnLoan"
	$loan.inspectionNote:=""
	$status:=$loan.save()
	If (Not($status.success))
		throw(1020; "Seed loan save failed: "+String($status.statusText))
	End if

	// Closed loan with a passed inspection.
	$history:=ds.Loans.new()
	$history.toolID:=$drill.ID
	$history.memberID:=$maya.ID
	$history.checkedOutOn:=$ref-14
	$history.dueOn:=$ref-7
	$history.returnedOn:=$ref-8
	$history.state:="ReturnedPassed"
	$history.inspectionNote:="Passed; chuck and battery checked."
	$status:=$history.save()
	If (Not($status.success))
		throw(1021; "Seed history save failed: "+String($status.statusText))
	End if

	$inspection:=ds.Inspections.new()
	$inspection.toolID:=$drill.ID
	$inspection.loanID:=$history.ID
	$inspection.passed:=True
	$inspection.note:="Passed; chuck and battery checked."
	$inspection.inspectedOn:=$ref-8
	$status:=$inspection.save()
	If (Not($status.success))
		throw(1022; "Seed inspection save failed: "+String($status.statusText))
	End if

	// Closed loan whose failed inspection put the heat gun on hold.
	$failedHistory:=ds.Loans.new()
	$failedHistory.toolID:=$heatgun.ID
	$failedHistory.memberID:=$ellie.ID
	$failedHistory.checkedOutOn:=$ref-10
	$failedHistory.dueOn:=$ref-3
	$failedHistory.returnedOn:=$ref-4
	$failedHistory.state:="ReturnedFailed"
	$failedHistory.inspectionNote:="Trigger sticks - safety check"
	$status:=$failedHistory.save()
	If (Not($status.success))
		throw(1023; "Seed failed-history save failed: "+String($status.statusText))
	End if

	$inspection:=ds.Inspections.new()
	$inspection.toolID:=$heatgun.ID
	$inspection.loanID:=$failedHistory.ID
	$inspection.passed:=False
	$inspection.note:="Trigger sticks - safety check"
	$inspection.inspectedOn:=$ref-4
	$status:=$inspection.save()
	If (Not($status.success))
		throw(1024; "Seed negative inspection save failed: "+String($status.statusText))
	End if

	// Seed marker and the date fixture used by all shelf summaries.
	$meta:=ds.AppMeta.new()
	$meta.metaKey:="seedVersion"
	$meta.metaValue:="1"
	$status:=$meta.save()
	If (Not($status.success))
		throw(1030; "Seed marker save failed: "+String($status.statusText))
	End if

	$meta:=ds.AppMeta.new()
	$meta.metaKey:="referenceDate"
	$meta.metaValue:=String($ref; "yyyy-MM-dd")
	$status:=$meta.save()
	If (Not($status.success))
		throw(1031; "Seed date save failed: "+String($status.statusText))
	End if

	If (ds.validateTransaction())
		$ok:=True
	Else
		ds.cancelTransaction()
		$ok:=False
	End if
Catch
	ds.cancelTransaction()
	File("/PACKAGE/seed-error.log").setText("Seed failed: "+String(Last errors[0].errCode)+" "+String(Last errors[0].message))
	$ok:=False
End try

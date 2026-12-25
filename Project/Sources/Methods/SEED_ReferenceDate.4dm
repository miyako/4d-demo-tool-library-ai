//%attributes = {"invisible":true}
// The fixture date is the single "as of" date for overdue and ring calculations.
#DECLARE -> $ref : Date
var $sel : cs.AppMetaSelection
$sel:=ds.AppMeta.query("metaKey = :1"; "referenceDate")
If ($sel.length=0)
	$ref:=Current date
Else
	var $text : Text
	$text:=String($sel[0].metaValue)
	If (Length($text)>=10)
		$ref:=Date(Substring($text; 1; 10)+"T00:00:00")
	Else
		$ref:=Current date
	End if
End if

//%attributes = {"invisible":true}
// Stable YYYY-MM-DD transport text. A nullable date field arrives as a Variant
// (Null when unset), so guard before touching date operators.
#DECLARE($value : Variant) -> $text : Text
$text:=""
If (Undefined($value)) | ($value=Null)
	return $text
End if
var $date : Date
$date:=$value
If ($date#!00-00-00!)
	$text:=String($date; "yyyy-MM-dd")
End if

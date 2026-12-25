//%attributes = {"invisible":true}
#DECLARE($name : Text; $passed : Boolean; $expected : Text; $actual : Text; $results : Collection)
$results.push(New object("name"; $name; "passed"; $passed; "expected"; $expected; "actual"; $actual))

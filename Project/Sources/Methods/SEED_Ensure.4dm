//%attributes = {"invisible":true}
// Startup-safe seed gate. A fully empty database is seeded once in a transaction;
// an existing database is never overwritten, even if it looks partial.
#DECLARE -> $ok : Boolean
var $metaSel : cs.AppMetaSelection
$metaSel:=ds.AppMeta.query("metaKey = :1"; "seedVersion")
If ($metaSel.length>0)
	$ok:=True
Else
	// No seed marker: only seed when every user table is empty. A partially
	// populated store is left untouched and reported as needing attention.
	If ((ds.Members.all().length=0) & (ds.Tools.all().length=0) & (ds.Loans.all().length=0) & (ds.Inspections.all().length=0))
		$ok:=SEED_Populate()
	Else
		$ok:=False
	End if
End if

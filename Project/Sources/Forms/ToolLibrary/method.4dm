// Load the locally bundled shelf after the event loop starts. A timer avoids the
// blank-Web-Area trap documented for file URLs and leaves the DIALOG method free
// to return to its event loop.
Case of
	: (FORM Event.code=On Load)
		FORM GOTO PAGE(1; *)
		SET TIMER(1)
	: (FORM Event.code=On Timer)
		SET TIMER(0)
		var $file : 4D.File
		$file:=File("/RESOURCES/web/index.html")
		var $posix : Text
		$posix:=Convert path system to POSIX($file.platformPath)
		WA OPEN URL(*; "ShelfWeb"; "file://"+$posix)
End case

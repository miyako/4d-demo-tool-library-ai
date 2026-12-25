// Desktop entry point: seed safely, then open the one operational window.
var $window : Integer
SEED_Ensure()
$window:=Open form window("ToolLibrary"; Plain form window)
// Keep the window moveable/resizable without covering the whole desktop.
SET WINDOW RECT(80; 60; 1280; 760)
DIALOG("ToolLibrary"; New object())
QUIT 4D

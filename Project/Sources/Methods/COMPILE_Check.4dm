//%attributes = {"invisible":true}
// Developer compile gate. Writes compile.json to the package root.
MESSAGES OFF
var $result : Object
$result:=Compile project(New object("targets"; New collection("arm64_macOS_lib"; "x86_64_generic")))
File("/PACKAGE/compile.json").setText(JSON Stringify($result; *))
QUIT 4D

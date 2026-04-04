Dim fso, dir, bat
fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
bat = dir & "\build_web.bat"
CreateObject("WScript.Shell").Run "cmd.exe /k call """ & bat & """", 1, False

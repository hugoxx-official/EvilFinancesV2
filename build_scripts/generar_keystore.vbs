Dim fso, dir, bat
fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
bat = dir & "\generar_keystore.bat"
CreateObject("WScript.Shell").Run "cmd.exe /k call """ & bat & """", 1, False

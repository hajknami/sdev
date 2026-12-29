Option Explicit
Dim fso, shell, folder, cmd, code, ps
Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")
folder = fso.GetParentFolderName(WScript.ScriptFullName)
shell.CurrentDirectory = folder
ps = shell.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"
cmd = """" & ps & """ -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & folder & "\Enable-Web.ps1"" -AutoLaunch"
code = shell.Run(cmd, 0, True)
If code <> 0 Then
    MsgBox "Web setup failed. See profile\agent\web\setup.log or run Enable-Web.cmd to see the error.", vbExclamation, "Basalt Web"
End If

' Launches the auto-deploy watcher with NO visible window.
' Used by install-autodeploy.bat and by the Startup shortcut.
Dim shell, fso, here
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
here = fso.GetParentFolderName(WScript.ScriptFullName)
shell.CurrentDirectory = here
shell.Run "powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & here & "\auto-deploy.ps1""", 0, False

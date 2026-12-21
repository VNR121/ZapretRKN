Option Explicit
Dim sh, fso, target, cmd, i, args
If WScript.Arguments.Count < 1 Then WScript.Quit 1

target = WScript.Arguments(0)
Set fso = CreateObject("Scripting.FileSystemObject")

If InStr(target, "\") > 0 Or InStr(target, "/") > 0 Or InStr(target, ":") > 0 Then
    If Not fso.FileExists(target) Then WScript.Quit 2
End If

args = ""
For i = 1 To WScript.Arguments.Count - 1
    args = args & " """ & Replace(WScript.Arguments(i), """", """""") & """"
Next

cmd = """" & target & """" & args
Set sh = CreateObject("WScript.Shell")
sh.Run cmd, 0, False
@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "LOG=%~dp0build_launcher.log"
> "%LOG%" echo ==== Build Launcher %DATE% %TIME% ====

set "CSC=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%SystemRoot%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not exist "%CSC%" (
    echo [ERROR] csc.exe not found. Need .NET Framework 4.x
    >> "%LOG%" echo [ERROR] csc.exe not found
    pause
    exit /b 1
)

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
set "OUT=%ROOT%\ZapretRKN.exe"
set "ICON=%~dp0icon.ico"
set "SRC=%~dp0launcher.cs"

>> "%LOG%" echo ROOT=%ROOT%
>> "%LOG%" echo OUT=%OUT%
>> "%LOG%" echo SRC=%SRC%
>> "%LOG%" echo CSC=%CSC%

if not exist "%SRC%" (
    echo [ERROR] Source not found: %SRC%
    >> "%LOG%" echo [ERROR] Source not found: %SRC%
    pause
    exit /b 1
)

echo Compiling ZapretRKN.exe...
>> "%LOG%" echo Compiling...

if exist "%OUT%" del /f /q "%OUT%" >> "%LOG%" 2>&1

if exist "%ICON%" (
    "%CSC%" /nologo /optimize+ /target:winexe /out:"%OUT%" /win32icon:"%ICON%" /r:System.Windows.Forms.dll /r:System.Drawing.dll "%SRC%" >> "%LOG%" 2>&1
) else (
    "%CSC%" /nologo /optimize+ /target:winexe /out:"%OUT%" /r:System.Windows.Forms.dll /r:System.Drawing.dll "%SRC%" >> "%LOG%" 2>&1
)

set "CSC_ERR=%errorlevel%"
>> "%LOG%" echo CSC_EXIT=%CSC_ERR%

if not "%CSC_ERR%"=="0" (
    echo [ERROR] Compilation failed. See %LOG%
    type "%LOG%"
    pause
    exit /b 1
)

if not exist "%OUT%" (
    echo [ERROR] Output file was not created.
    >> "%LOG%" echo [ERROR] Output file was not created.
    pause
    exit /b 1
)

for %%A in ("%OUT%") do echo OK: %%A (%%~zA bytes)
>> "%LOG%" echo OK: %OUT%
pause
exit /b 0
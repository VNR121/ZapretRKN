@echo off
chcp 65001 > nul
set "LOCAL_VERSION=1.3.1.1.1"

if "%~1"=="status_zapret" (
    call :test_service zapret soft
    call :tcp_enable
    exit /b
)
if "%~1"=="check_updates" (
    if defined NO_UPDATE_CHECK exit /b
    if exist "%~dp0utils\check_updates.enabled" (
        if not "%~2"=="soft" ( start "" /b cmd.exe /c ""%~f0" check_updates soft" ) else ( call :service_check_updates soft )
    )
    exit /b
)
if "%~1"=="load_game_filter" ( call :game_switch_status & exit /b )
if "%~1"=="load_youtube_ws" ( call :youtube_ws_status & exit /b )
if "%~1"=="load_user_lists" ( call :load_user_lists & exit /b )

if "%~1"=="reinstall_from_general" (
    setlocal EnableDelayedExpansion
    call :load_user_lists
    call :game_switch_status
    call :youtube_ws_status
    call :create_service_from_file "%~dp0general.bat"
    exit /b
)

if "%1"=="admin" (
    call :load_user_lists
    echo Р—Р°РїСѓС‰РµРЅРѕ СЃ РїСЂР°РІР°РјРё Р°РґРјРёРЅРёСЃС‚СЂР°С‚РѕСЂР°
) else (
    echo Р—Р°РїСЂРѕСЃ РїСЂР°РІ Р°РґРјРёРЅРёСЃС‚СЂР°С‚РѕСЂР°...
    powershell -NoProfile -Command "Start-Process 'cmd.exe' -ArgumentList '/c \"\"%~f0\" admin\"' -Verb RunAs"
    exit
)

:: MENU ================================
setlocal EnableDelayedExpansion
title ZapretRKN Manager v!LOCAL_VERSION!
:menu
cls
chcp 65001 > nul
call :ipset_switch_status
call :game_switch_status
call :youtube_ws_status
call :check_updates_switch_status
call :get_strategy_name

set "menu_choice=null"
echo.
echo   ZapretRKN Manager v!LOCAL_VERSION!
echo.  !CurrentStrategy!
echo   ----------------------------------------
echo   :: РЎР›РЈР–Р‘Рђ
sc query "zapret" >nul 2>&1
if errorlevel 1 ( echo      1. РЈСЃС‚Р°РЅРѕРІРёС‚СЊ СЃР»СѓР¶Р±Сѓ ) else ( echo      1. РџРµСЂРµСѓСЃС‚Р°РЅРѕРІРёС‚СЊ СЃР»СѓР¶Р±Сѓ )
echo      2. РЈРґР°Р»РёС‚СЊ СЃР»СѓР¶Р±С‹
echo      3. РџСЂРѕРІРµСЂРёС‚СЊ СЃС‚Р°С‚СѓСЃ
echo.
echo   :: РќРђРЎРўР РћР™РљР
echo      4. Game Filter            [!GameFilterStatus!]
echo      5. Р¤РёР»СЊС‚СЂ IPSet           [!IPsetStatus!]
echo      6. РђРІС‚Рѕ-РїСЂРѕРІРµСЂРєР°          [!CheckUpdatesStatus!]
echo      7. YouTube WS             [!YoutubeWSDisplay!]
echo      8. Р—Р°РјРµРЅР° Р°РєС‚РёРІРЅС‹С… С„РµР№РєРѕРІ
echo.
echo   :: РћР‘РќРћР’Р›Р•РќРРЇ
echo      9. РћР±РЅРѕРІРёС‚СЊ IP-Р»РёСЃС‚
echo      10. РћР±РЅРѕРІРёС‚СЊ С„Р°Р№Р» hosts
echo      11. РџСЂРѕРІРµСЂРёС‚СЊ РѕР±РЅРѕРІР»РµРЅРёСЏ
echo.
echo   :: РРќРЎРўР РЈРњР•РќРўР«
echo      12. Р”РёР°РіРЅРѕСЃС‚РёРєР°
echo      13. РўРµСЃС‚С‹
echo      14. РђРІС‚РѕРїРѕРґР±РѕСЂ СЃС‚СЂР°С‚РµРіРёРё
echo   ----------------------------------------
echo      0. Р’С‹С…РѕРґ
echo.

set /p "menu_choice=   Р’С‹Р±РµСЂРёС‚Рµ РїСѓРЅРєС‚ (0-14): "
if "%menu_choice%"=="1" goto service_install
if "%menu_choice%"=="2" goto service_remove
if "%menu_choice%"=="3" goto service_status
if "%menu_choice%"=="4" goto game_switch
if "%menu_choice%"=="5" goto ipset_switch
if "%menu_choice%"=="6" goto check_updates_switch
if "%menu_choice%"=="7" goto youtube_ws_switch
if "%menu_choice%"=="8" goto replace_active_fakes
if "%menu_choice%"=="9" goto ipset_update
if "%menu_choice%"=="10" goto hosts_update
if "%menu_choice%"=="11" goto service_check_updates
if "%menu_choice%"=="12" goto service_diagnostics
if "%menu_choice%"=="13" goto run_tests
if "%menu_choice%"=="14" goto autotest_strategy
if "%menu_choice%"=="0" exit /b
goto menu

:: LOAD USER LISTS =====================
:load_user_lists
set "LISTS_PATH=%~dp0lists\"
if not exist "%LISTS_PATH%" mkdir "%LISTS_PATH%"
if not exist "%LISTS_PATH%ipset-exclude-user.txt" ( echo 203.0.113.113/32>"%LISTS_PATH%ipset-exclude-user.txt" )
if not exist "%LISTS_PATH%list-general-user.txt" ( >"%LISTS_PATH%list-general-user.txt" echo # РќРµ РѕСЃС‚Р°РІР»СЏР№С‚Рµ СЌС‚РѕС‚ С„Р°Р№Р» РїСѓСЃС‚С‹Рј & echo domain.example.abc>>"%LISTS_PATH%list-general-user.txt" )
if not exist "%LISTS_PATH%list-exclude-user.txt" ( echo domain.example.abc>"%LISTS_PATH%list-exclude-user.txt" )
exit /b

:: TCP ENABLE ==========================
:tcp_enable
chcp 437 > nul
netsh interface tcp show global | findstr /i "timestamps" | findstr /i "enabled" > nul || netsh interface tcp set global timestamps=enabled > nul 2>&1
chcp 65001 > nul
exit /b

:: STATUS ==============================
:service_status
cls
chcp 65001 > nul
sc query "zapret" >nul 2>&1
if !errorlevel!==0 (
    for /f "tokens=2*" %%A in ('reg query "HKLM\System\CurrentControlSet\Services\zapret" /v zapret-discord-youtube 2^>nul') do echo РЈСЃС‚Р°РЅРѕРІР»РµРЅРЅР°СЏ СЃС‚СЂР°С‚РµРіРёСЏ: "%%B"
)
call :test_service zapret
call :test_service WinDivert
echo:
tasklist /FI "IMAGENAME eq winws2.exe" | find /I "winws2.exe" > nul
if !errorlevel!==0 ( echo [OK] РћР±С…РѕРґ ^(winws2.exe^) Р РђР‘РћРўРђР•Рў. ) else ( 
    tasklist /FI "IMAGENAME eq winws.exe" | find /I "winws.exe" > nul
    if !errorlevel!==0 ( echo [OK] РћР±С…РѕРґ ^(winws.exe^) Р РђР‘РћРўРђР•Рў. ) else ( echo [РћРЁРР‘РљРђ] РћР±С…РѕРґ РќР• СЂР°Р±РѕС‚Р°РµС‚. )
)
pause
goto menu

:test_service
set "ServiceName=%~1"
set "ServiceStatus="
for /f "tokens=3 delims=: " %%A in ('sc query "%ServiceName%" ^| findstr /i "STATE"') do set "ServiceStatus=%%A"
set "ServiceStatus=%ServiceStatus: =%"
if "%ServiceStatus%"=="RUNNING" (
    if "%~2"=="soft" (
        echo РЎР»СѓР¶Р±Р° "%ServiceName%" РЈР–Р• Р—РђРџРЈР©Р•РќРђ, РёСЃРїРѕР»СЊР·СѓР№С‚Рµ "РЈРґР°Р»РёС‚СЊ СЃР»СѓР¶Р±С‹", РµСЃР»Рё С…РѕС‚РёС‚Рµ Р·Р°РїСѓСЃС‚РёС‚СЊ standalone bat.
        exit /b
    ) else ( echo РЎР»СѓР¶Р±Р° "%ServiceName%" СЂР°Р±РѕС‚Р°РµС‚. )
) else if "%ServiceStatus%"=="STOP_PENDING" (
    echo( [!] %ServiceName% РІ СЃРѕСЃС‚РѕСЏРЅРёРё STOP_PENDING. Р’РѕР·РјРѕР¶РµРЅ РєРѕРЅС„Р»РёРєС‚.
) else if not "%~2"=="soft" ( echo РЎР»СѓР¶Р±Р° "%ServiceName%" РќР• СЂР°Р±РѕС‚Р°РµС‚. )
exit /b

:: REMOVE ==============================
:service_remove
cls
chcp 65001 > nul
call :remove_service_soft
pause
goto menu

:remove_service_soft
set SRVCNAME=zapret
sc query "!SRVCNAME!" >nul 2>&1
if !errorlevel!==0 ( net stop %SRVCNAME% >nul 2>&1 & sc delete %SRVCNAME% >nul 2>&1 ) else ( echo РЎР»СѓР¶Р±Р° "%SRVCNAME%" РЅРµ СѓСЃС‚Р°РЅРѕРІР»РµРЅР°. )
tasklist | findstr /I /L /C:"winws.exe" /C:"winws2.exe" > nul
if !errorlevel!==0 ( taskkill /IM winws.exe /IM winws2.exe /F > nul 2>&1 )
net stop "WinDivert" >nul 2>&1
sc delete "WinDivert" >nul 2>&1
net stop "WinDivert14" >nul 2>&1
sc delete "WinDivert14" >nul 2>&1
exit /b

:: INSTALL =============================
:service_install
cls
chcp 65001 > nul
cd /d "%~dp0"
echo Р’С‹Р±РµСЂРёС‚Рµ С„Р°Р№Р» СЃС‚СЂР°С‚РµРіРёРё:
set "count=0"
if exist "%~dp0strategies\" (
    for /f "delims=" %%F in ('dir /b /o:n "%~dp0strategies\*.bat" 2^>nul') do (
        set /a count+=1
        echo   !count!. [strategies] %%F
        set "file!count!=%~dp0strategies\%%F"
    )
)
if exist "%~dp0general.bat" (
    set /a count+=1
    echo   !count!. [root] general.bat
    set "file!count!=%~dp0general.bat"
)
if !count!==0 (
    echo РќРµС‚ РґРѕСЃС‚СѓРїРЅС‹С… С„Р°Р№Р»РѕРІ СЃС‚СЂР°С‚РµРіРёР№.
    pause
    goto menu
)
echo   0. РќР°Р·Р°Рґ
echo.
set "choice="
set /p "choice=Р’РІРµРґРёС‚Рµ РЅРѕРјРµСЂ (0-!count!, РїРѕ СѓРјРѕР»С‡Р°РЅРёСЋ 0): "
if "!choice!"=="" ( set "choice=0" )
if "!choice!"=="0" ( goto menu )
set "selectedFile=!file%choice%!"
if not defined selectedFile ( echo РќРµРІРµСЂРЅС‹Р№ РІС‹Р±РѕСЂ. & pause & goto menu )

call :create_service_from_file "!selectedFile!"
pause
goto menu

:: APPLY STRATEGY TO GENERAL =======
:apply_strategy_to_general
set "STRAT_FILE=%~1"
set "OUT_FILE=%~dp0general.bat"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0utils\scripts\apply_strategy.ps1" -StrategyFile "%STRAT_FILE%" -OutputFile "%OUT_FILE%" -ProjectRoot "%~dp0"
if errorlevel 1 exit /b 1
exit /b 0

:: CREATE SERVICE LOGIC ================
:create_service_from_file
cd /d "%~dp0"
set "selectedFile=%~1"
set "BIN_PATH=%~dp0bin\"
set "LISTS_PATH=%~dp0lists\"
set "LUA_PATH=%~dp0lua\"
call :youtube_ws_status
set "capture=0"
set "ENGINE=winws2.exe"
set "args="
set QUOTE="
for /f "usebackq tokens=*" %%a in ("!selectedFile!") do (
    set "line=%%a"
    if !capture!==0 if /i "!line:~0,6!"=="start " (
        set "tail=!line:*winws2.exe"=!"
        if not "!tail!"=="!line!" (
            set "ENGINE=winws2.exe"
            set "line=!tail!"
            set "capture=1"
        ) else (
            set "tail=!line:*winws.exe"=!"
            if not "!tail!"=="!line!" (
                set "ENGINE=winws.exe"
                set "line=!tail!"
                set "capture=1"
            )
        )
    )
    if !capture!==1 (
        if "!line:~-1!"=="^" ( set "line=!line:~0,-1!" ) else ( set "capture=2" )
        if "!line:~0,1!"==" " set "line=!line:~1!"
        if "!line:~-1!"==" " set "line=!line:~0,-1!"

        if "!ENGINE!"=="winws2.exe" (
            set "line=!line:%%BIN%%=.\!"
            set "line=!line:%%LISTS%%=..\lists\!"
            set "line=!line:%%LUA%%=..\lua\!"
        ) else (
            set "line=!line:%%BIN%%=!BIN_PATH!!"
            set "line=!line:%%LISTS%%=!LISTS_PATH!!"
            set "line=!line:%%LUA%%=!LUA_PATH!!"
        )

        set "line=!line:%%GameFilter%%=%GameFilter%!"
        set "line=!line:%%GameFilterTCP%%=%GameFilterTCP%!"
        set "line=!line:%%GameFilterUDP%%=%GameFilterUDP%!"
        set "line=!line:%%YoutubeWSOptions%%=%YoutubeWSOptions%!"
        set "line=!line:%%YoutubeWSProfile%%=%YoutubeWSProfile%!"
        set "args=!args! !line!"
    )
)
if not "!capture!"=="2" ( echo РќРµ СѓРґР°Р»РѕСЃСЊ РїСЂРѕС‡РёС‚Р°С‚СЊ РєРѕРјР°РЅРґСѓ РёР· "!selectedFile!". & exit /b 1 )
if "!ENGINE!"=="winws2.exe" set "args=--chdir !args!"
set "ARGS=!args:%QUOTE%=\%QUOTE%!"

call :tcp_enable
chcp 65001 > nul
set SRVCNAME=zapret
net stop %SRVCNAME% >nul 2>&1
sc delete %SRVCNAME% >nul 2>&1
sc create %SRVCNAME% binPath= "\"!BIN_PATH!!ENGINE!\" !ARGS!" DisplayName= "zapret" start= auto
sc description %SRVCNAME% "Zapret DPI bypass software"
sc start %SRVCNAME%
if errorlevel 1 (
    echo.
    echo [РћРЁРР‘РљРђ] РќРµ СѓРґР°Р»РѕСЃСЊ Р·Р°РїСѓСЃС‚РёС‚СЊ СЃР»СѓР¶Р±Сѓ. РџСЂРѕРІРµСЂСЊС‚Рµ, С‡С‚Рѕ РІСЃРµ С„Р°Р№Р»С‹ РЅР° РјРµСЃС‚Рµ.
    exit /b 1
) else (
    for %%F in ("!selectedFile!") do ( set "filename=%%~nF" )
    reg add "HKLM\System\CurrentControlSet\Services\zapret" /v zapret-discord-youtube /t REG_SZ /d "!filename!" /f
    echo.
    echo РЎР»СѓР¶Р±Р° СѓСЃС‚Р°РЅРѕРІР»РµРЅР° РЅР° Р±Р°Р·Рµ "%~n1" ^(!ENGINE!^).
    exit /b 0
)

:: AUTOTEST STRATEGY ===================
:autotest_strategy
chcp 65001 > nul
cls
if not exist "%~dp0strategies\" (
    echo [РћРЁРР‘РљРђ] РџР°РїРєР° strategies РЅРµ РЅР°Р№РґРµРЅР°.
    pause
    goto menu
)
echo   РђРІС‚РѕРїРѕРґР±РѕСЂ СЃС‚СЂР°С‚РµРіРёРё
echo   ----------------------------------------
echo.
echo РЎРєСЂРёРїС‚ РїСЂРѕРІРµСЂРёС‚ РІСЃРµ СЃС‚СЂР°С‚РµРіРёРё Рё РІС‹Р±РµСЂРµС‚ Р»СѓС‡С€СѓСЋ.
echo Р’РќРРњРђРќРР•: РўРµРєСѓС‰Р°СЏ СЃР»СѓР¶Р±Р° Р±СѓРґРµС‚ РѕСЃС‚Р°РЅРѕРІР»РµРЅР° РЅР° 1-2 РјРёРЅСѓС‚С‹!
echo.
set /p "at_confirm=РџСЂРѕРґРѕР»Р¶РёС‚СЊ? (Y/N): "
if /i not "!at_confirm!"=="Y" goto menu

call :remove_service_soft
set "TMPFILE=%TEMP%\zapret_best_strategy.txt"
if "!TMPFILE:~-1!"=="\" set "TMPFILE=!TMPFILE:~0,-1!"
del /f /q "!TMPFILE!" >nul 2>&1

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0utils\scripts\test_strategies.ps1"
set "AT_RESULT=!errorlevel!"

echo.
if not "!AT_RESULT!"=="0" (
    if "!AT_RESULT!"=="2" ( echo [РћРЁРР‘РљРђ] РќРё РѕРґРЅР° СЃС‚СЂР°С‚РµРіРёСЏ РЅРµ СЃСЂР°Р±РѕС‚Р°Р»Р°. ) else ( echo [РћРЁРР‘РљРђ] РўРµСЃС‚ Р·Р°РІРµСЂС€РёР»СЃСЏ СЃ РѕС€РёР±РєРѕР№. )
    pause
    goto menu
)

set "BEST="
for /f "usebackq delims=" %%B in ("!TMPFILE!") do set "BEST=%%B"
for /f "tokens=* delims=" %%B in ("!BEST!") do set "BEST=%%B"

if not defined BEST ( echo [РћРЁРР‘РљРђ] РќРµ СѓРґР°Р»РѕСЃСЊ РѕРїСЂРµРґРµР»РёС‚СЊ РїРѕР±РµРґРёС‚РµР»СЏ. & pause & goto menu )

echo Р›СѓС‡С€Р°СЏ СЃС‚СЂР°С‚РµРіРёСЏ: !BEST!
set /p "at_apply=РџСЂРёРјРµРЅРёС‚СЊ РµС‘? (Y/N, РїРѕ СѓРјРѕР»С‡Р°РЅРёСЋ Y): "
if "!at_apply!"=="" set "at_apply=Y"
if /i not "!at_apply!"=="Y" goto menu

call :apply_strategy_to_general "%~dp0strategies\!BEST!"
if errorlevel 1 ( echo [РћРЁРР‘РљРђ] РќРµ СѓРґР°Р»РѕСЃСЊ РїСЂРёРјРµРЅРёС‚СЊ !BEST!. & pause & goto menu )

echo.
echo РЎС‚СЂР°С‚РµРіРёСЏ !BEST! СѓСЃРїРµС€РЅРѕ РїСЂРёРјРµРЅРµРЅР° РІ general.bat ^(СЃ РєРѕРґРѕРј С‚СЂРµСЏ^).
echo РђРІС‚РѕРјР°С‚РёС‡РµСЃРєР°СЏ РїРµСЂРµСѓСЃС‚Р°РЅРѕРІРєР° СЃР»СѓР¶Р±С‹...
call :create_service_from_file "%~dp0general.bat"
if errorlevel 1 (
    echo [РћРЁРР‘РљРђ] РќРµ СѓРґР°Р»РѕСЃСЊ РїРµСЂРµСѓСЃС‚Р°РЅРѕРІРёС‚СЊ СЃР»СѓР¶Р±Сѓ.
    pause
    goto menu
)
reg add "HKLM\System\CurrentControlSet\Services\zapret" /v zapret-discord-youtube /t REG_SZ /d "!BEST!" /f
echo Р“РѕС‚РѕРІРѕ! РЎР»СѓР¶Р±Р° РїРµСЂРµР·Р°РїСѓС‰РµРЅР°, С‚СЂРµР№ Р±СѓРґРµС‚ РґРѕСЃС‚СѓРїРµРЅ.
pause
goto menu

:: GAME SWITCH ========================
:game_switch_status
set "gameFlagFile=%~dp0utils\game_filter.enabled"
set "GameFilterMode=disabled"
set "GameFilterTCPRange=1024-65535"
set "GameFilterUDPRange=1024-65535"
set "GameFilterStatus=РѕС‚РєР»СЋС‡РµРЅ"
set "GameFilter=12"
set "GameFilterTCP=12"
set "GameFilterUDP=12"
if not exist "%gameFlagFile%" exit /b

set "GameFilterTCPCandidate="
set "GameFilterUDPCandidate="
for /f "usebackq tokens=1,* delims==" %%A in ("%gameFlagFile%") do (
    if /i "%%A"=="mode" set "GameFilterMode=%%B"
    if /i "%%A"=="all" set "GameFilterMode=all"
    if /i "%%A"=="udp" ( if "%%B"=="" (set "GameFilterMode=udp") else set "GameFilterUDPCandidate=%%B" )
    if /i "%%A"=="tcp" ( if "%%B"=="" (set "GameFilterMode=tcp") else set "GameFilterTCPCandidate=%%B" )
)
call :validate_game_filter_range "%GameFilterTCPCandidate%"
if defined ValidatedGameFilterRange set "GameFilterTCPRange=%ValidatedGameFilterRange%"
call :validate_game_filter_range "%GameFilterUDPCandidate%"
if defined ValidatedGameFilterRange set "GameFilterUDPRange=%ValidatedGameFilterRange%"

if /i "%GameFilterMode%"=="all" ( set "GameFilterStatus=РІРєР»СЋС‡РµРЅ (TCP Рё UDP)" & set "GameFilter=%GameFilterTCPRange%" & set "GameFilterTCP=%GameFilterTCPRange%" & set "GameFilterUDP=%GameFilterUDPRange%" ) else if /i "%GameFilterMode%"=="tcp" ( set "GameFilterStatus=РІРєР»СЋС‡РµРЅ (TCP)" & set "GameFilter=%GameFilterTCPRange%" & set "GameFilterTCP=%GameFilterTCPRange%" & set "GameFilterUDP=12" ) else if /i "%GameFilterMode%"=="udp" ( set "GameFilterStatus=РІРєР»СЋС‡РµРЅ (UDP)" & set "GameFilter=%GameFilterUDPRange%" & set "GameFilterTCP=12" & set "GameFilterUDP=%GameFilterUDPRange%" ) else ( set "GameFilterMode=disabled" )
exit /b

:game_switch
chcp 65001 > nul
cls
call :game_switch_status
echo РќР°СЃС‚СЂРѕР№РєР° Game Filter:
if "%GameFilterMode%"=="disabled"   (echo   1. * РћС‚РєР»СЋС‡РёС‚СЊ) else        echo   1.   РћС‚РєР»СЋС‡РёС‚СЊ
if "%GameFilterMode%"=="all"        (echo   2. * TCP Рё UDP) else        echo   2.   TCP Рё UDP
if "%GameFilterMode%"=="tcp"        (echo   3. * TCP) else              echo   3.   TCP
if "%GameFilterMode%"=="udp"        (echo   4. * UDP) else              echo   4.   UDP
echo.
echo   5. РР·РјРµРЅРёС‚СЊ РґРёР°РїР°Р·РѕРЅ TCP (С‚РµРєСѓС‰РёР№: %GameFilterTCPRange%)
echo   6. РР·РјРµРЅРёС‚СЊ РґРёР°РїР°Р·РѕРЅ UDP (С‚РµРєСѓС‰РёР№: %GameFilterUDPRange%)
echo   7. РР·РјРµРЅРёС‚СЊ РѕР±Р°
echo.
echo   0. Р’С‹С…РѕРґ
echo.
set "GameFilterChoice=0"
set /p "GameFilterChoice=Р’С‹Р±РµСЂРёС‚Рµ РїСѓРЅРєС‚ (0-7, РїРѕ СѓРјРѕР»С‡Р°РЅРёСЋ: 0): "
if "%GameFilterChoice%"=="" set "GameFilterChoice=0"
echo(!GameFilterChoice!| findstr /r /x /c:"[0-7]" >nul
if errorlevel 1 (
    echo РќРµРІРµСЂРЅС‹Р№ РІРІРѕРґ.
    pause
    goto game_switch
)
if "%GameFilterChoice%"=="1" ( set "GameFilterMode=disabled" ) else if "%GameFilterChoice%"=="2" ( set "GameFilterMode=all" ) else if "%GameFilterChoice%"=="3" ( set "GameFilterMode=tcp" ) else if "%GameFilterChoice%"=="4" ( set "GameFilterMode=udp" ) else if "%GameFilterChoice%"=="5" ( call :change_game_filter_range tcp ) else if "%GameFilterChoice%"=="6" ( call :change_game_filter_range udp ) else if "%GameFilterChoice%"=="7" ( call :change_game_filter_range all ) else ( goto menu )
echo.
call :save_game_filter_settings
echo РџРµСЂРµР·Р°РїСѓСЃС‚РёС‚Рµ zapret, С‡С‚РѕР±С‹ РїСЂРёРјРµРЅРёС‚СЊ РёР·РјРµРЅРµРЅРёСЏ.
pause
goto game_switch

:change_game_filter_range
set "GameFilterRangeInput="
echo.
echo РР·РјРµРЅРµРЅРёРµ РїРѕСЂС‚РѕРІ РґР»СЏ %~1 (РїСЂРёРјРµСЂ: 1024-1934,1936-65535)
set /p "GameFilterRangeInput=Р’РІРµРґРёС‚Рµ РїРѕСЂС‚С‹/РґРёР°РїР°Р·РѕРЅС‹: "
call :validate_game_filter_range "%GameFilterRangeInput%"
if not defined ValidatedGameFilterRange (
    echo РќРµРІРµСЂРЅС‹Р№ РІРІРѕРґ.
    pause
    goto game_switch
)
if /i "%~1"=="tcp" set "GameFilterTCPRange=%ValidatedGameFilterRange%"
if /i "%~1"=="udp" set "GameFilterUDPRange=%ValidatedGameFilterRange%"
if /i "%~1"=="all" ( set "GameFilterTCPRange=%ValidatedGameFilterRange%" & set "GameFilterUDPRange=%ValidatedGameFilterRange%" )
exit /b

:validate_game_filter_range
set "ValidatedGameFilterRange="
setlocal EnableDelayedExpansion
set "GameFilterRangeToValidate=%~1"
set "GameFilterRangeToValidate=!GameFilterRangeToValidate: =!"
if not defined GameFilterRangeToValidate exit /b
for %%A in ("!GameFilterRangeToValidate:,=" "!") do (
    call :gf_validate_item "%%~A"
    if not defined GameFilterRangeItemValid exit /b
)
endlocal & set "ValidatedGameFilterRange=%GameFilterRangeToValidate%"
exit /b

:gf_validate_item
set "GameFilterRangeItemValid="
setlocal EnableDelayedExpansion
set "GameFilterRangeItem=%~1"
echo(!GameFilterRangeItem!| findstr /r /x /c:"[1-9][0-9]*" /c:"[1-9][0-9]*-[1-9][0-9]*" > nul || exit /b
for /f "tokens=1,2 delims=-" %%A in ("!GameFilterRangeItem!") do ( set "GameFilterRangeStart=%%A" & set "GameFilterRangeEnd=%%B" )
if not defined GameFilterRangeEnd set "GameFilterRangeEnd=!GameFilterRangeStart!"
if not "!GameFilterRangeStart:~5,1!"=="" exit /b
if not "!GameFilterRangeEnd:~5,1!"=="" exit /b
set /a GameFilterRangeStartNumber=GameFilterRangeStart, GameFilterRangeEndNumber=GameFilterRangeEnd
if !GameFilterRangeStartNumber! gtr 65535 exit /b
if !GameFilterRangeEndNumber! gtr 65535 exit /b
if !GameFilterRangeStartNumber! gtr !GameFilterRangeEndNumber! exit /b
endlocal & set "GameFilterRangeItemValid=1"
exit /b

:save_game_filter_settings
>"%gameFlagFile%" ( echo mode=%GameFilterMode% & echo tcp=%GameFilterTCPRange% & echo udp=%GameFilterUDPRange% )
exit /b

:: YOUTUBE WS ===========================
:youtube_ws_status
set "YoutubeWSFile=%~dp0utils\youtube_ws.enabled"
set "YoutubeWSRequestedMode="
set "YoutubeWSMode=disabled"
set "YoutubeWSOptions="
set "YoutubeWSProfile="
set "YoutubeWSActions="
set "YoutubeWSExtra="
set "YoutubeWSModeCount=0"
set "YoutubeWSDisplay=РѕС‚РєР»СЋС‡РµРЅ"
if exist "%YoutubeWSFile%" (
    for /f "tokens=2 delims==" %%A in ('findstr /i /r /x /c:"mode=[a-z][a-z0-9-]*" "%YoutubeWSFile%" 2^>nul') do set "YoutubeWSRequestedMode=%%A"
)
if not defined YoutubeWSRequestedMode set "YoutubeWSRequestedMode=disabled"
call :youtube_ws_mode disabled
call :youtube_ws_mode ws-fake "--lua-desync=fake:blob=gz:tcp_seq=-10000:tcp_ack=-66000:ip_id=zero:repeats=5 --lua-desync=multidisorder:pos=1,midsld:ip_id=zero" "--blob=gz:0x00000000"
call :youtube_ws_mode ws-disorder "--lua-desync=multidisorder:pos=1,midsld-1:ip_id=zero"
call :youtube_ws_mode ws-disorder2 "--lua-desync=multidisorder:pos=1,sld+2,midsld+2,endhost-3:ip_id=zero"
if not exist "%YoutubeWSFile%" call :save_youtube_ws_settings
if /i "%YoutubeWSMode%"=="disabled" exit /b 0
if not exist "%~dp0lua\wssize-compensate.lua" (
    set "YoutubeWSMode=disabled"
    set "YoutubeWSDisplay=РѕС‚РєР»СЋС‡РµРЅ (РЅРµС‚ Lua)"
    exit /b 0
)
if not exist "%~dp0lua\wssize-retry.lua" (
    set "YoutubeWSMode=disabled"
    set "YoutubeWSDisplay=РѕС‚РєР»СЋС‡РµРЅ (РЅРµС‚ Lua)"
    exit /b 0
)
set "YoutubeWSOptions=--wf-tcp-empty=1 --ipcache-hostname=1 --lua-init=@"..\lua\wssize-compensate.lua" --lua-init=@"..\lua\wssize-retry.lua""
if defined YoutubeWSExtra set "YoutubeWSOptions=%YoutubeWSOptions% %YoutubeWSExtra%"
set "YoutubeWSProfile=--name=GooglevideoWS --filter-tcp=443 --hostlist-domains=googlevideo.com --payload=all --in-range=-s1 --lua-desync=wssize_first_retry --lua-desync=wssize_compensate --in-range=x --lua-desync=wssize:wsize=1:scale=1 --payload=tls_client_hello %YoutubeWSActions% --new"
exit /b 0

:youtube_ws_mode
set /a YoutubeWSModeCount+=1
set "YoutubeWSMode%YoutubeWSModeCount%=%~1"
if /i not "%YoutubeWSRequestedMode%"=="%~1" exit /b 0
set "YoutubeWSMode=%~1"
set "YoutubeWSActions=%~2"
set "YoutubeWSExtra=%~3"
if /i "%~1"=="disabled"   set "YoutubeWSDisplay=РѕС‚РєР»СЋС‡РµРЅ"
if /i "%~1"=="ws-fake"    set "YoutubeWSDisplay=РІРєР»СЋС‡РµРЅ (ws-fake)"
if /i "%~1"=="ws-disorder" set "YoutubeWSDisplay=РІРєР»СЋС‡РµРЅ (ws-disorder)"
if /i "%~1"=="ws-disorder2" set "YoutubeWSDisplay=РІРєР»СЋС‡РµРЅ (ws-disorder2)"
exit /b 0

:youtube_ws_switch
cls
echo.
echo   YouTube WS [!YoutubeWSDisplay!]
echo.
for /l %%N in (1,1,!YoutubeWSModeCount!) do (
    set "mode_name=!YoutubeWSMode%%N!"
    if "!mode_name!"=="disabled" set "mode_name=РѕС‚РєР»СЋС‡РµРЅ"
    echo   %%N. !mode_name!
)
echo   0. РќР°Р·Р°Рґ
echo.
set "YoutubeWSChoice="
set /p "YoutubeWSChoice=Р’С‹Р±РµСЂРёС‚Рµ РїСѓРЅРєС‚ (0-!YoutubeWSModeCount!, РїРѕ СѓРјРѕР»С‡Р°РЅРёСЋ: 0): "
set "YoutubeWSMode="
for /l %%N in (1,1,!YoutubeWSModeCount!) do if "!YoutubeWSChoice!"=="%%N" set "YoutubeWSMode=!YoutubeWSMode%%N!"
if not defined YoutubeWSMode goto menu
call :save_youtube_ws_settings
if errorlevel 1 ( echo РќРµ СѓРґР°Р»РѕСЃСЊ СЃРѕС…СЂР°РЅРёС‚СЊ РЅР°СЃС‚СЂРѕР№РєРё YouTube WS ) else ( echo РџРµСЂРµР·Р°РїСѓСЃС‚РёС‚Рµ СЃС‚СЂР°С‚РµРіРёСЋ РёР»Рё РїРµСЂРµСѓСЃС‚Р°РЅРѕРІРёС‚Рµ СЃР»СѓР¶Р±Сѓ, С‡С‚РѕР±С‹ РїСЂРёРјРµРЅРёС‚СЊ РёР·РјРµРЅРµРЅРёСЏ )
pause
goto menu

:save_youtube_ws_settings
> "%YoutubeWSFile%" (echo mode=%YoutubeWSMode%) || exit /b 1
exit /b 0

:: CHECK UPDATES SWITCH =================
:check_updates_switch_status
set "checkUpdatesFlag=%~dp0utils\check_updates.enabled"
if exist "%checkUpdatesFlag%" ( set "CheckUpdatesStatus=РІРєР»СЋС‡РµРЅР°" ) else ( set "CheckUpdatesStatus=РѕС‚РєР»СЋС‡РµРЅР°" )
exit /b

:check_updates_switch
chcp 65001 > nul
cls
if not exist "%checkUpdatesFlag%" ( echo Р’РєР»СЋС‡Р°СЋ Р°РІС‚РѕРїСЂРѕРІРµСЂРєСѓ... & echo ENABLED > "%checkUpdatesFlag%" ) else ( echo РћС‚РєР»СЋС‡Р°СЋ Р°РІС‚РѕРїСЂРѕРІРµСЂРєСѓ... & del /f /q "%checkUpdatesFlag%" )
pause
goto menu

:: REPLACE ACTIVE FAKES =================
:replace_active_fakes
chcp 65001 > nul
cls
set "BIN_PATH=%~dp0bin\"
set "fake_count=0"
set "fake_type="
set "fake_number="
set "discord_hash="
set "game_hash="
set "current_discord_fake=(РЅРµ РЅР°Р№РґРµРЅ)"
set "current_game_fake=(РЅРµ РЅР°Р№РґРµРЅ)"
if not exist "%BIN_PATH%" ( echo РћС€РёР±РєР°: РїР°РїРєР° bin РЅРµ РЅР°Р№РґРµРЅР°. & pause & goto menu )
pushd "%BIN_PATH%"
for /f "tokens=1,2,3 delims=|" %%A in ('powershell -NoProfile -Command "foreach ($item in @(@{Name='ACTIVE_DISCORD_UDP.bin'; Label='ACTIVE_DISCORD'},@{Name='ACTIVE_GAME_UDP.bin'; Label='ACTIVE_GAME'})) { if (Test-Path -LiteralPath $item.Name) { Write-Output ($item.Label + [char]124 + $item.Label + [char]124 + (Get-FileHash -LiteralPath $item.Name -Algorithm SHA256).Hash) } }; $files = @(Get-ChildItem -LiteralPath . -File -Filter '*.bin'); foreach ($file in $files) { if ($file.BaseName -notlike 'ACTIVE_*') { Write-Output ('FAKE' + [char]124 + $file.BaseName + [char]124 + (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash) } }"') do (
    if "%%A"=="ACTIVE_DISCORD" ( set "discord_hash=%%C" ) else if "%%A"=="ACTIVE_GAME" ( set "game_hash=%%C" ) else if "%%A"=="FAKE" ( set /a fake_count+=1 & set "fake_file!fake_count!=%BIN_PATH%%%B.bin" & set "fake_name!fake_count!=%%B" & set "fake_hash!fake_count!=%%C" )
)
popd
if !fake_count! EQU 0 ( echo Р’ РїР°РїРєРµ bin РЅРµ РЅР°Р№РґРµРЅС‹ С„Р°Р№Р»С‹ .bin. & pause & goto menu )
for /l %%N in (1,1,!fake_count!) do (
    if defined discord_hash if /i "!fake_hash%%N!"=="!discord_hash!" set "current_discord_fake=!fake_name%%N!"
    if defined game_hash if /i "!fake_hash%%N!"=="!game_hash!" set "current_game_fake=!fake_name%%N!"
)
:replace_active_fakes_prompt
echo.
echo Р’РІРµРґРёС‚Рµ РЅРѕРјРµСЂ С‚РёРїР° С„РµР№РєР° Рё РЅРѕРјРµСЂ С„Р°Р№Р»Р°-С„РµР№РєР°.
echo РџСЂРёРјРµСЂ: 1 4 (Р·Р°РјРµРЅСЏРµС‚ Discord UDP РЅР° С„РµР№Рє РїРѕРґ РЅРѕРјРµСЂРѕРј 4)
echo.
echo   1. Discord UDP     (С‚РµРєСѓС‰РёР№: !current_discord_fake!)
echo   2. GameFilter UDP  (С‚РµРєСѓС‰РёР№: !current_game_fake!)
echo.
for /l %%N in (1,1,!fake_count!) do echo   %%N. !fake_name%%N!
echo.
echo   0. РќР°Р·Р°Рґ (РёР»Рё РЅР°Р¶РјРёС‚Рµ Enter)
echo.
set "replace_choice="
set /p "replace_choice=Р’РІРµРґРёС‚Рµ РІС‹Р±РѕСЂ: "
if not defined replace_choice goto menu
if "!replace_choice!"=="0" goto menu
set "active_file="
set "fake_type="
set "fake_number="
for /f "tokens=1,2" %%A in ("!replace_choice!") do ( set "fake_type=%%A" & set "fake_number=%%B" )
if "!fake_type!"=="1" ( set "active_file=%BIN_PATH%ACTIVE_DISCORD_UDP.bin" ) else if "!fake_type!"=="2" ( set "active_file=%BIN_PATH%ACTIVE_GAME_UDP.bin" ) else ( echo РќРµРІРµСЂРЅС‹Р№ С‚РёРї С„РµР№РєР°. & pause & cls & goto replace_active_fakes_prompt )
set "source_file="
for /l %%N in (1,1,!fake_count!) do if "%%N"=="!fake_number!" set "source_file=!fake_file%%N!"
if not defined source_file ( echo РќРµРІРµСЂРЅС‹Р№ РЅРѕРјРµСЂ С„Р°Р№Р»Р°. & pause & cls & goto replace_active_fakes_prompt )
del /f /q "!active_file!" >nul 2>&1
copy /y "!source_file!" "!active_file!" >nul
if errorlevel 1 ( echo РћС€РёР±РєР° Р·Р°РјРµРЅС‹ Р°РєС‚РёРІРЅРѕРіРѕ С„РµР№РєР°. ) else (
    echo РђРєС‚РёРІРЅС‹Р№ С„РµР№Рє СѓСЃРїРµС€РЅРѕ Р·Р°РјРµРЅРµРЅ.
    for /l %%N in (1,1,!fake_count!) do if "%%N"=="!fake_number!" ( if "!fake_type!"=="1" set "current_discord_fake=!fake_name%%N!" & if "!fake_type!"=="2" set "current_game_fake=!fake_name%%N!" )
)
pause
cls
goto replace_active_fakes_prompt

:: IPSET SWITCH =======================
:ipset_switch_status
set "listFile=%~dp0lists\ipset-all.txt"
set "lineCount=0"
if exist "%listFile%" ( for /f %%i in ('type "%listFile%" 2^>nul ^| find /c /v ""') do set "lineCount=%%i" )
if !lineCount!==0 ( set "IPsetStatus=Р»СЋР±РѕР№" ) else (
    findstr /C:"203.0.113.113/32" "%listFile%" >nul
    if !errorlevel!==0 ( set "IPsetStatus=РѕС‚РєР»СЋС‡РµРЅ" ) else ( set "IPsetStatus=Р·Р°РіСЂСѓР¶РµРЅ" )
)
exit /b

:ipset_switch
chcp 65001 > nul
cls
set "listFile=%~dp0lists\ipset-all.txt"
set "backupFile=%listFile%.backup"
if "%IPsetStatus%"=="Р·Р°РіСЂСѓР¶РµРЅ" (
    echo РџРµСЂРµРєР»СЋС‡РµРЅРёРµ РІ "РѕС‚РєР»СЋС‡С‘РЅ"...
    if not exist "%backupFile%" ( 
        ren "%listFile%" "ipset-all.txt.backup"
        if errorlevel 1 ( echo РћС€РёР±РєР° РїРµСЂРµРёРјРµРЅРѕРІР°РЅРёСЏ. & pause & goto menu )
    ) else ( 
        del /f /q "%backupFile%"
        ren "%listFile%" "ipset-all.txt.backup"
        if errorlevel 1 ( echo РћС€РёР±РєР° РїРµСЂРµРёРјРµРЅРѕРІР°РЅРёСЏ. & pause & goto menu )
    )
    >"%listFile%" echo 203.0.113.113/32
) else if "%IPsetStatus%"=="РѕС‚РєР»СЋС‡РµРЅ" (
    echo РџРµСЂРµРєР»СЋС‡РµРЅРёРµ РІ "Р»СЋР±РѕР№"...
    >"%listFile%" ( rem Creating empty file )
) else if "%IPsetStatus%"=="Р»СЋР±РѕР№" (
    echo РџРµСЂРµРєР»СЋС‡РµРЅРёРµ РІ "Р·Р°РіСЂСѓР¶РµРЅ"...
    if exist "%backupFile%" ( 
        del /f /q "%listFile%"
        ren "%backupFile%" "ipset-all.txt"
        if errorlevel 1 ( echo РћС€РёР±РєР° РїРµСЂРµРёРјРµРЅРѕРІР°РЅРёСЏ. & pause & goto menu )
    ) else ( echo РћС€РёР±РєР°: РЅРµС‚ Р±СЌРєР°РїР°. РЎРЅР°С‡Р°Р»Р° РѕР±РЅРѕРІРёС‚Рµ СЃРїРёСЃРѕРє. & pause & goto menu )
)
pause
goto menu

:: IPSET UPDATE =======================
:ipset_update
chcp 65001 > nul
cls
set "listFile=%~dp0lists\ipset-all.txt"
set "backupFile=%listFile%.backup"
set "url=https://raw.githubusercontent.com/Flowseal/zapret-discord-youtube/refs/heads/main/.service/ipset-service.txt"
set "targetFile=%listFile%"

if exist "%listFile%" (
    findstr /C:"203.0.113.113/32" "%listFile%" >nul && (
        if exist "%backupFile%" (
            set "targetFile=%backupFile%"
            echo РўРµРєСѓС‰РёР№ СЂРµР¶РёРј: "РѕС‚РєР»СЋС‡С‘РЅ". РћР±РЅРѕРІР»СЏСЋ Р±СЌРєР°Рї.
        ) else (
            echo РўРµРєСѓС‰РёР№ СЂРµР¶РёРј: "РѕС‚РєР»СЋС‡С‘РЅ", РЅРѕ Р±СЌРєР°РїР° РЅРµС‚. РћР±РЅРѕРІР»СЏСЋ РѕСЃРЅРѕРІРЅРѕР№ С„Р°Р№Р».
        )
    )
)

echo РћР±РЅРѕРІР»РµРЅРёРµ ipset-all...

if exist "%SystemRoot%\System32\curl.exe" (
    curl --version | find "libcurl/7" >nul
    if !errorlevel!==0 (
        curl --ssl-no-revoke -L -f -o "!targetFile!" "%url%"
    ) else (
        curl --ssl-revoke-best-effort -L -f -o "!targetFile!" "%url%"
    )
) else (
    powershell -NoProfile -Command "$url = '%url%'; $out = '!targetFile!'; $res = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing; if ($res.StatusCode -eq 200) { $res.Content | Out-File -FilePath $out -Encoding UTF8 } else { exit 1 }"
)

if not exist "!targetFile!" (
    echo [РћРЁРР‘РљРђ] Р¤Р°Р№Р» РЅРµ Р±С‹Р» СЃРѕР·РґР°РЅ.
    pause
    goto menu
)

for %%A in ("!targetFile!") do (
    if %%~zA LSS 1000 (
        echo Р¤Р°Р№Р» СЃР»РёС€РєРѕРј РјР°Р»РµРЅСЊРєРёР№: %%~zA Р±Р°Р№С‚.
    ) else (
        echo Р“РѕС‚РѕРІРѕ: %%~zA Р±Р°Р№С‚.
    )
)

pause
goto menu

:: HOSTS UPDATE =======================
:hosts_update
chcp 65001 > nul
cls
set "hostsFile=%SystemRoot%\System32\drivers\etc\hosts"
set "hostsUrl=https://raw.githubusercontent.com/Flowseal/zapret-discord-youtube/refs/heads/main/.service/hosts"
set "tempFile=%TEMP%\zapret_hosts.txt"
set "needsUpdate=0"

if not exist "%~dp0utils\backup\" mkdir "%~dp0utils\backup\"
if exist "%tempFile%" del /f /q "%tempFile%"

set "cacheBuster=%RANDOM%%RANDOM%%RANDOM%"
set "requestUrl=%hostsUrl%?t=%cacheBuster%"
echo РџСЂРѕРІРµСЂРєР° С„Р°Р№Р»Р° hosts...

if exist "%SystemRoot%\System32\curl.exe" (
    curl -L -s -f -o "%tempFile%" "%requestUrl%"
) else (
    powershell -NoProfile -Command ^
        "$url = '%requestUrl%';" ^
        "$out = '%tempFile%';" ^
        "$res = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing;" ^
        "if ($res.StatusCode -eq 200) { $res.Content | Out-File -FilePath $out -Encoding ASCII } else { exit 1 }"
)

if not exist "%tempFile%" (
    echo РќРµ СѓРґР°Р»РѕСЃСЊ СЃРєР°С‡Р°С‚СЊ С„Р°Р№Р» hosts.
    pause
    goto menu
)

set "firstLine="
set "lastLine="
for /f "usebackq delims=" %%a in ("%tempFile%") do (
    if not defined firstLine set "firstLine=%%a"
    set "lastLine=%%a"
)

>nul 2>&1 findstr /C:"!firstLine!" "%hostsFile%" || set "needsUpdate=1"
>nul 2>&1 findstr /C:"!lastLine!" "%hostsFile%" || set "needsUpdate=1"

if "%needsUpdate%"=="1" (
    echo Р¤Р°Р№Р» hosts С‚СЂРµР±СѓРµС‚ РѕР±РЅРѕРІР»РµРЅРёСЏ.
    echo Р‘СѓРґСѓС‚ РґРѕР±Р°РІР»РµРЅС‹ Р·Р°РїРёСЃРё Telegram РёР· СЃРїРёСЃРєР° Flowseal.
    set /p "do_hosts=РћР±РЅРѕРІРёС‚СЊ hosts Р°РІС‚РѕРјР°С‚РёС‡РµСЃРєРё? [Y/n]: "
    if /i "!do_hosts!"=="n" (
        start notepad "%tempFile%"
        explorer /select,"%hostsFile%"
        goto hosts_done
    )

    for /f %%D in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "DATESTR=%%D"
    copy /y "%hostsFile%" "%~dp0utils\backup\hosts_backup_%DATESTR%.txt" >nul
    for /f "skip=10 delims=" %%F in ('dir /b /o-d "%~dp0utils\backup\hosts_backup_*.txt" 2^>nul') do del /f /q "%~dp0utils\backup\%%F" >nul 2>&1

    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "$hosts='%hostsFile%'; $src='%tempFile%';" ^
        "$lines = Get-Content -LiteralPath $hosts -ErrorAction Stop;" ^
        "$clean = New-Object System.Collections.Generic.List[string];" ^
        "$inBlock=$false; foreach($l in $lines){ if($l -match '^# >>> ZapretRKN hosts BEGIN'){ $inBlock=$true; continue }; if($l -match '^# <<< ZapretRKN hosts END'){ $inBlock=$false; continue }; if(-not $inBlock){ $clean.Add($l) } };" ^
        "while($clean.Count -gt 0 -and $clean[$clean.Count-1] -eq ''){ $clean.RemoveAt($clean.Count-1) };" ^
        "$new = Get-Content -LiteralPath $src | Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' };" ^
        "$clean.Add(''); $clean.Add('# >>> ZapretRKN hosts BEGIN >>>'); foreach($n in $new){ $clean.Add($n.Trim()) }; $clean.Add('# <<< ZapretRKN hosts END <<<');" ^
        "[System.IO.File]::WriteAllLines($hosts, $clean, (New-Object System.Text.ASCIIEncoding));" ^
        "ipconfig /flushdns | Out-Null"

    if errorlevel 1 (
        echo [РћРЁРР‘РљРђ] РќРµ СѓРґР°Р»РѕСЃСЊ РѕР±РЅРѕРІРёС‚СЊ hosts. РћС‚РєСЂС‹РІР°СЋ РІСЂСѓС‡РЅСѓСЋ.
        start notepad "%tempFile%"
        explorer /select,"%hostsFile%"
    ) else (
        echo hosts РѕР±РЅРѕРІР»С‘РЅ, DNS-РєРµС€ СЃР±СЂРѕС€РµРЅ.
    )
) else (
    echo Р¤Р°Р№Р» hosts Р°РєС‚СѓР°Р»РµРЅ.
)

:hosts_done
if exist "%tempFile%" del /f /q "%tempFile%" >nul 2>&1
pause
goto menu

:: CHECK UPDATES =======================
:service_check_updates
setlocal EnableDelayedExpansion
chcp 65001 > nul
cls
set "GITHUB_VERSION_URL=https://raw.githubusercontent.com/VNR121/ZapretRKN/main/.service/version.txt"
set "GITHUB_RELEASE_URL=https://github.com/VNR121/ZapretRKN/releases/tag/"
set "GITHUB_DOWNLOAD_URL=https://github.com/VNR121/ZapretRKN/releases/latest"
set "VER_TMP=%TEMP%\zapret_version_check.txt"
if exist "!VER_TMP!" del /f /q "!VER_TMP!" >nul 2>&1

echo РџСЂРѕРІРµСЂРєР° РѕР±РЅРѕРІР»РµРЅРёР№...

if exist "%SystemRoot%\System32\curl.exe" goto scu_curl
goto scu_ps

:scu_curl
curl -L -s -f --max-time 5 -o "!VER_TMP!" "%GITHUB_VERSION_URL%"
goto scu_after_download

:scu_ps
powershell -NoProfile -Command "try { $r = Invoke-WebRequest -Uri '%GITHUB_VERSION_URL%' -Headers @{'Cache-Control'='no-cache'} -UseBasicParsing -TimeoutSec 5; [System.IO.File]::WriteAllText('!VER_TMP!', $r.Content.Trim()) } catch { exit 1 }"

:scu_after_download
set "GITHUB_VERSION="
if exist "!VER_TMP!" (
    for /f "usebackq tokens=* delims=" %%A in ("!VER_TMP!") do (
        if not defined GITHUB_VERSION set "GITHUB_VERSION=%%A"
    )
    del /f /q "!VER_TMP!" >nul 2>&1
)

if not defined GITHUB_VERSION (
    echo Р’РЅРёРјР°РЅРёРµ: РЅРµ СѓРґР°Р»РѕСЃСЊ РїРѕР»СѓС‡РёС‚СЊ РїРѕСЃР»РµРґРЅСЋСЋ РІРµСЂСЃРёСЋ.
    if /i "%~1"=="soft" ( endlocal & exit /b 0 )
    pause
    endlocal & goto menu
)

if /i "!LOCAL_VERSION!"=="!GITHUB_VERSION!" (
    echo РЈСЃС‚Р°РЅРѕРІР»РµРЅР° РїРѕСЃР»РµРґРЅСЏСЏ РІРµСЂСЃРёСЏ: !LOCAL_VERSION!
    if /i "%~1"=="soft" ( endlocal & exit /b 0 )
    pause
    endlocal & goto menu
)

echo Р”РѕСЃС‚СѓРїРЅР° РЅРѕРІР°СЏ РІРµСЂСЃРёСЏ: !GITHUB_VERSION!
echo РЎС‚СЂР°РЅРёС†Р° СЂРµР»РёР·Р°: %GITHUB_RELEASE_URL%!GITHUB_VERSION!
echo РћС‚РєСЂС‹РІР°СЋ СЃС‚СЂР°РЅРёС†Сѓ Р·Р°РіСЂСѓР·РєРё...
start "" "%GITHUB_DOWNLOAD_URL%"
if /i "%~1"=="soft" ( endlocal & exit /b 0 )
pause
endlocal & goto menu

:: DIAGNOSTICS =========================
:service_diagnostics
chcp 65001 > nul
cls
echo Zapret СѓСЃС‚Р°РЅРѕРІР»РµРЅ РІ: '%~dp0'
echo.
sc query BFE | findstr /I "RUNNING" > nul
if !errorlevel!==0 ( echo [OK] Base Filtering Engine СЂР°Р±РѕС‚Р°РµС‚ ) else ( echo [X] Base Filtering Engine РЅРµ Р·Р°РїСѓС‰РµРЅ )
echo.
netsh interface tcp show global | findstr /i "timestamps" | findstr /i "enabled" > nul
if !errorlevel!==0 ( echo [OK] TCP timestamps РІРєР»СЋС‡РµРЅС‹ ) else ( netsh interface tcp set global timestamps=enabled > nul 2>&1 & echo [OK] TCP timestamps РІРєР»СЋС‡РµРЅС‹ )
echo.
tasklist /FI "IMAGENAME eq AdguardSvc.exe" | find /I "AdguardSvc.exe" > nul
if !errorlevel!==0 ( echo [X] РћР±РЅР°СЂСѓР¶РµРЅ РїСЂРѕС†РµСЃСЃ Adguard ) else ( echo [OK] Adguard РЅРµ РѕР±РЅР°СЂСѓР¶РµРЅ )
echo.
sc query | findstr /I "Killer" > nul
if !errorlevel!==0 ( echo [X] РћР±РЅР°СЂСѓР¶РµРЅС‹ СЃР»СѓР¶Р±С‹ Killer ) else ( echo [OK] РЎР»СѓР¶Р±С‹ Killer РЅРµ РѕР±РЅР°СЂСѓР¶РµРЅС‹ )
echo.
set "DIAG_PATH=%~dp0"
powershell -NoProfile -Command "if ($env:DIAG_PATH -match '[\u0430-\u044F\u0410-\u042F\u0451\u0401]') { exit 0 } else { exit 1 }"
if !errorlevel!==0 ( echo [X] РџСѓС‚СЊ СЃРѕРґРµСЂР¶РёС‚ РєРёСЂРёР»Р»РёС†Сѓ ) else ( echo [OK] РџСѓС‚СЊ Р±РµР· РєРёСЂРёР»Р»РёС†С‹ )
echo.
pause
goto menu

:: RUN TESTS =============================
:run_tests
chcp 65001 >nul
cls
powershell -NoProfile -Command "if ($PSVersionTable -and $PSVersionTable.PSVersion -and $PSVersionTable.PSVersion.Major -ge 3) { exit 0 } else { exit 1 }" >nul 2>&1
if %errorlevel% neq 0 ( echo РўСЂРµР±СѓРµС‚СЃСЏ PowerShell 3.0 РёР»Рё РЅРѕРІРµРµ. & pause & goto menu )
echo Р—Р°РїСѓСЃРє С‚РµСЃС‚РѕРІ РєРѕРЅС„РёРіСѓСЂР°С†РёРё РІ РѕРєРЅРµ PowerShell...
start "" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0utils\testzapret.ps1"
pause
goto menu

:get_strategy_name
set "CurrentStrategy="
for /f "tokens=2*" %%A in ('reg query "HKLM\System\CurrentControlSet\Services\zapret" /v zapret-discord-youtube 2^>nul') do set "CurrentStrategy=РЎС‚СЂР°С‚РµРіРёСЏ: %%B"
if not defined CurrentStrategy set "CurrentStrategy=РЎС‚СЂР°С‚РµРіРёСЏ: РЅРµ РѕРїСЂРµРґРµР»РµРЅР°"
exit /b


@echo off
chcp 65001 > nul
:: 65001 - UTF-8

cd /d "%~dp0"

rem --- Запуск трея ДО гарда: даже если winws уже работает, трей должен появиться.
rem --- В Session 0 (служба) трей не стартуем.
set "START_TRAY=0"
if /i not "%~1"=="notray" if exist "%~dp0utils\scripts\rkn_tray.ps1" if exist "%~dp0utils\scripts\run_hidden.vbs" set "START_TRAY=1"
if "%START_TRAY%"=="1" (
    powershell -NoProfile -Command "exit [Diagnostics.Process]::GetCurrentProcess().SessionId" 2>nul
    if not errorlevel 1 set "START_TRAY=0"
)
if "%START_TRAY%"=="1" (
    start "" wscript.exe "%~dp0utils\scripts\run_hidden.vbs" "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0utils\scripts\rkn_tray.ps1"
)

rem --- Защита от повторного запуска (конфликт WinDivert), двойная проверка ---
tasklist /FI "IMAGENAME eq winws2.exe" 2>nul | find /I "winws2.exe" >nul
if not errorlevel 1 exit /b 0
tasklist /FI "IMAGENAME eq winws.exe" 2>nul | find /I "winws.exe" >nul
if not errorlevel 1 exit /b 0
timeout /t 2 /nobreak >nul
tasklist /FI "IMAGENAME eq winws2.exe" 2>nul | find /I "winws2.exe" >nul
if not errorlevel 1 exit /b 0
tasklist /FI "IMAGENAME eq winws.exe" 2>nul | find /I "winws.exe" >nul
if not errorlevel 1 exit /b 0

set "BIN=%~dp0bin\"
set "LISTS=%~dp0lists\"
set "LUA=%~dp0lua\"

if not exist "%BIN%winws2.exe" (
    echo [ОШИБКА] Не найден "%BIN%winws2.exe"
    timeout /t 5 /nobreak >nul
    exit /b 1
)

call service.bat status_zapret
call service.bat check_updates
call service.bat load_game_filter
call service.bat load_youtube_ws
call service.bat load_user_lists
echo:

cd /d "%BIN%"

start /b "" "%BIN%winws2.exe" --wf-tcp-out=80,443,2053,2083,2087,2096,8443,%GameFilterTCP% --wf-udp-out=443,19294-19344,50000-50100,%GameFilterUDP% %YoutubeWSOptions% ^
--blob=zero4:0x00000000 ^
--lua-init=@"%LUA%blobs.lua" ^
--lua-init=@"%LUA%zapret-lib.lua" ^
--lua-init=@"%LUA%zapret-antidpi.lua" ^
--lua-init=@"%LUA%quic-upgrade.lua" ^
--template=i ^
--ipset-exclude="%LISTS%ipset-exclude.txt" --ipset-exclude="%LISTS%ipset-exclude-user.txt" ^
--new ^
--template=h ^
--hostlist-exclude="%LISTS%list-exclude.txt" --hostlist-exclude="%LISTS%list-exclude-user.txt" ^
--import=i ^
--new ^
%YoutubeWSProfile% ^
--name="Domain Quic" ^
--filter-udp=443 ^
--hostlist="%LISTS%list-general.txt"         --hostlist="%LISTS%list-general-user.txt" ^
--import=h ^
--payload=quic_initial ^
--lua-desync=fake:blob=quic_google:repeats=5 ^
--lua-desync=quic_upgrade ^
--new ^
--name="Discord Voice" ^
--filter-udp=19294-19344,50000-50100 ^
--filter-l7=discord,stun ^
--payload=discord_ip_discovery,stun ^
--lua-desync=fake:blob=ACTIVE_DISCORD:repeats=5 ^
--new ^
--name="Discord Media" ^
--filter-tcp=2053,2083,2087,2096,8443 ^
--hostlist-domains=discord.media ^
--payload=tls_client_hello ^
--lua-desync=fake:blob=tls_google:tcp_ts=-600000:repeats=7 ^
--lua-desync=multisplit:pos=1:seqovl=681:seqovl_pattern=tls_google ^
--new ^
--name="Googlevideo" ^
--filter-tcp=443 ^
--hostlist-domains=googlevideo.com ^
--payload=tls_client_hello ^
--lua-desync=fake:blob=zero4:tcp_ts=-600000:ip_id=zero:repeats=11 ^
--lua-desync=fake:blob=tls_sochi_park:tls_mod=rnd,dupsid,sni=www.google.com:tcp_ts=-600000:repeats=4 ^
--lua-desync=multisplit:pos=1,sld+2,midsld+2,endhost-3:seqovl=717:seqovl_pattern=tls_google2:ip_id=zero ^
--new ^
--name="Youtube" ^
--filter-tcp=443 ^
--hostlist="%LISTS%list-google.txt" ^
--payload=tls_client_hello ^
--lua-desync=hostfakesplit:host=www.google.com:midhost=midsld-1:tcp_ts=-600000:ip_id=zero:repeats=4 ^
--new ^
--name="Domain TLS" ^
--filter-tcp=80,443 ^
--hostlist="%LISTS%list-general.txt"         --hostlist="%LISTS%list-general-user.txt" ^
--import=h ^
--payload=tls_client_hello ^
--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5 ^
--lua-desync=fake:blob=stun2:tcp_ts=-600000:repeats=5 ^
--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5 ^
--payload=http_req ^
--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5 ^
--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5 ^
--new ^
--name="IP Quic" ^
--filter-udp=443 ^
--ipset="%LISTS%ipset-all.txt" ^
--import=h ^
--payload=quic_initial ^
--lua-desync=fake:blob=quic_google:repeats=11 ^
--new ^
--name="IP TLS" ^
--filter-tcp=80,443,8443 ^
--ipset="%LISTS%ipset-all.txt" ^
--import=h ^
--payload=tls_client_hello ^
--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5 ^
--lua-desync=fake:blob=stun2:tcp_ts=-600000:repeats=5 ^
--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5 ^
--payload=http_req ^
--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5 ^
--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5 ^
--new ^
--name="GameFilter TCP" ^
--filter-tcp=%GameFilterTCP% ^
--ipset="%LISTS%ipset-all.txt" ^
--import=i ^
--out-range=-n4 ^
--payload=tls_client_hello ^
--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5 ^
--lua-desync=fake:blob=stun2:tcp_ts=-600000:repeats=5 ^
--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5 ^
--payload=http_req ^
--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5 ^
--lua-desync=hostfakesplit:host=mail.ru:tcp_ts=-600000:repeats=5 ^
--payload=unknown ^
--lua-desync=fake:blob=tls_sochi_park:tcp_ts=-600000:repeats=5:payload=all ^
--lua-desync=fake:blob=stun2:tcp_ts=-600000:repeats=5:payload=all ^
--new ^
--name="GameFilter UDP" ^
--filter-udp=%GameFilterUDP% ^
--ipset="%LISTS%ipset-all.txt" ^
--import=i ^
--out-range=-n4 ^
--payload=all ^
--lua-desync=fake:blob=ACTIVE_GAME:repeats=10:payload=all
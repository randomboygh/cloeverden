@echo off
rem Runs the Cloeverden server without a window and starts it again when it crashes
rem (backlog 2p item 2). Put it beside the game (the release has it there) and run
rem   run-server.bat [--port N] [--world <folder>] [--tunnel] ...
rem with the server's usual options (README "A server without a screen"). The server's log
rem goes to this window and to logs\server.log (the KEEP_LOGS runs before as server.1.log,
rem server.2.log, ..., the newest first); the restarts are in logs\restarts.log. The
rem server's "stop" (or closing the window) ends it for good;
rem when it could not start (the port taken, the world not opened: exit code 2) it is not
rem started again either; after a crash it starts again in RESTART_WAIT seconds, unless it
rem crashed QUICK_TRIES times in a row within QUICK_SECONDS of its start.
setlocal EnableDelayedExpansion
if not defined RESTART_WAIT set RESTART_WAIT=5
if not defined QUICK_SECONDS set QUICK_SECONDS=60
if not defined QUICK_TRIES set QUICK_TRIES=5
if not defined KEEP_LOGS set KEEP_LOGS=5
set "here=%~dp0"
if "%here:~-1%"=="\" set "here=%here:~0,-1%"
set "game=%GAME%"
if not defined game (
	for %%f in ("%here%\*.console.exe") do if not defined game set "game=%%~ff"
)
if not defined game (
	echo run-server.bat: the game ^(*.console.exe^) is not beside this script
	exit /b 1
)
if not exist "%here%\logs" mkdir "%here%\logs"
set quick=0

:again
call :shift_logs
call :note "starting the server"
call :now started
"%game%" --headless --log-file "%here%\logs\server.log" -- --server %*
set code=%errorlevel%
if "%code%"=="0" (
	call :note "the server stopped"
	exit /b 0
)
if "%code%"=="2" (
	call :note "the server could not start (see logs\server.log); not starting it again"
	exit /b 2
)
call :now ended
set /a took=ended-started
if %took% lss 0 set /a took+=86400
if %took% lss %QUICK_SECONDS% (set /a quick+=1) else (set quick=1)
if %quick% geq %QUICK_TRIES% (
	call :note "the server crashed (exit code %code%) %quick% times in a row right after its start; giving up"
	exit /b %code%
)
call :note "the server crashed (exit code %code%); starting it again in %RESTART_WAIT% s"
rem A wait that works with no keyboard too (timeout refuses a redirected input).
set /a pings=RESTART_WAIT+1
ping -n %pings% 127.0.0.1 >nul
goto again

rem A line on the screen and in logs\restarts.log, with the date and time.
:note
echo [%date% %time:~0,8%] %~1
echo [%date% %time:~0,8%] %~1>>"%here%\logs\restarts.log"
exit /b 0

rem The last run's log becomes server.1.log, the older ones one further, the oldest goes.
:shift_logs
for /l %%i in (%KEEP_LOGS%,-1,2) do (
	set /a p=%%i-1
	if exist "%here%\logs\server.!p!.log" move /y "%here%\logs\server.!p!.log" "%here%\logs\server.%%i.log" >nul
)
if exist "%here%\logs\server.log" move /y "%here%\logs\server.log" "%here%\logs\server.1.log" >nul
exit /b 0

rem The seconds since midnight into the variable named by the argument.
:now
set "t=%time: =0%"
for /f "tokens=1-3 delims=:.," %%a in ("%t%") do set /a "%~1=(1%%a-100)*3600+(1%%b-100)*60+(1%%c-100)"
exit /b 0

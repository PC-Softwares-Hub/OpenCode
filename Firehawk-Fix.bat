@echo off
setlocal EnableExtensions
title Firehawk Panels - OpenCode Fix

set "TOOL=%~dp0Firehawk-OpenCode-Fix\bin\firehawk.cmd"
if not exist "%TOOL%" (
    echo.
    echo   Firehawk Panels
    echo   Could not find Firehawk-OpenCode-Fix next to this file.
    echo   Keep this .bat beside the Firehawk-OpenCode-Fix folder.
    echo.
    pause
    exit /b 1
)

echo.
echo   Firehawk Panels
echo   OpenCode free-limit fix
echo   ------------------------

set "FOLDER=%~1"
if not defined FOLDER goto run_all
if "%FOLDER:~-1%"=="\" if not "%FOLDER:~-2%"==":\" set "FOLDER=%FOLDER:~0,-1%"
echo   Project folder: %FOLDER%
goto tips

:run_all
echo   Project folder: every project (auto)

:tips
echo.
echo   Tip: if it says "same egress block", restart your modem/router
echo        to get a new IP, then run this file again.
echo.

if not defined FOLDER goto do_all
call "%TOOL%" reset "%FOLDER%"
goto after_run

:do_all
call "%TOOL%" reset

:after_run
set "RC=%ERRORLEVEL%"
echo.
if "%RC%"=="0" (
    echo   Finished. If OpenCode was open, it was reopened.
) else (
    echo   Something went wrong. See the messages above.
)
echo.
pause
exit /b %RC%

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

set "FOLDER=%~1"
if not defined FOLDER set "FOLDER=%~dp0"
if "%FOLDER:~-1%"=="\" if not "%FOLDER:~-2%"==":\" set "FOLDER=%FOLDER:~0,-1%"

echo.
echo   Firehawk Panels
echo   OpenCode free-limit fix
echo   ------------------------
echo   Project folder: %FOLDER%
echo.
echo   Tip: if it says "same egress block", restart your modem/router
echo        to get a new IP, then run this file again.
echo.

call "%TOOL%" reset "%FOLDER%"
set "RC=%ERRORLEVEL%"
echo.
if "%RC%"=="0" (
    echo   Finished. Reopen OpenCode to continue chatting.
) else (
    echo   Something went wrong. See the messages above.
)
echo.
pause
exit /b %RC%
@echo off
setlocal

:dispatch
if /i "%~1"=="migrate" goto :cli
if /i "%~1"=="help" goto :cli
if "%~1"=="-h" goto :cli
if "%~1"=="--help" goto :cli
if "%~1"=="-V" goto :cli
if "%~1"=="--version" goto :cli
goto :launch

:cli

alacritty.exe %*
exit /b %ERRORLEVEL%

:launch
set "CONFIG=%~dp0..\.config\alacritty\alacritty.toml"
if not exist "%CONFIG%" (
    echo alacritty.cmd: missing %CONFIG% >&2
    exit /b 1
)

set "ALC_ARGS=%*"

start "" /B "%COMSPEC%" /C ""%~dp0alacritty-boot.cmd""
exit /b %ERRORLEVEL%

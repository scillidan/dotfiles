@echo off
REM theme.py writes a launch config importing the user config plus the chosen
REM theme, so Alacritty picks it up on startup.
for /f "usebackq delims=" %%t in (`python "%~dp0themes\lib\theme.py" alacritty 2^>nul`) do set "WRAPPER=%%t"
if not defined WRAPPER (
    echo boot: theme.py alacritty failed >&2
    exit /b 1
)
if not exist "%WRAPPER%" (
    echo boot: missing %WRAPPER% >&2
    exit /b 1
)

alacritty.exe --config-file "%WRAPPER%" --working-directory "%USERHOME%\Downloads" %ALC_ARGS% --command cmd.exe /K "%~dp0alacritty-shell.cmd"
exit /b %ERRORLEVEL%

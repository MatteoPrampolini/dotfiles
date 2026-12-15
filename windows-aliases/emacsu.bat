@echo off

echo Stopping Emacs...
call "%~dp0killp.bat" emacs

echo Running doom sync...
powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\.emacs.d\bin\doom.ps1" sync
if errorlevel 1 exit /b 1

echo Starting Emacs server...
call "%~dp0emacs_server.bat"
if errorlevel 1 exit /b 1

echo Emacs server is running.
echo Starting Emacs client...
call "%~dp0emacs_client.bat" %*

echo DONEE

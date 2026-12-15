@echo off
emacsclient.exe --alternate-editor= -e t
exit /b %errorlevel%%

@echo off
rem Profil-Update: uebernimmt Welten, Karten, Einstellungen usw. aus dem alten Profil.
rem Doppelklick im Ordner des NEUEN Profils. Details in Profil-Update.ps1.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Profil-Update.ps1" %*
set RC=%ERRORLEVEL%
echo.
pause
exit /b %RC%

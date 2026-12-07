@echo off
setlocal
title Gonix
rem Doble clic para abrir Gonix. Pide permisos de administrador por su cuenta.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Gonix.ps1"
set "gonix_exit=%errorlevel%"
if not "%gonix_exit%"=="0" pause
exit /b %gonix_exit%

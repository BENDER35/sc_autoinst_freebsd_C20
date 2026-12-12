@echo off
rem Lanzador Windows para 1 Descargar release y descomprimir (delega en el .ps1 de esta carpeta)
setlocal
powershell -ExecutionPolicy Bypass -File "%~dp0sc-autoinst-freebsd-c20.ps1" %*
exit /b %ERRORLEVEL%

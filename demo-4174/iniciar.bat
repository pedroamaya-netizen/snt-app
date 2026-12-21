@echo off
rem Demo local de SeniatApp: la app real en el navegador, con datos simulados.
rem Levanta un servidor en http://localhost:4174 (la app espera ese puerto).
cd /d "%~dp0servidor"
where node >nul 2>nul
if errorlevel 1 (
  echo.
  echo Falta Node.js ^(version 18 o superior^). Instalalo desde https://nodejs.org y vuelve a abrir este archivo.
  echo.
  pause
  exit /b 1
)
set PORT=4174
start "" cmd /c "timeout /t 2 >nul & start http://localhost:4174/telefono.html"
echo.
echo Demo de la app en http://localhost:4174/telefono.html  -  cierra esta ventana para apagarla.
echo.
node server.mjs
pause

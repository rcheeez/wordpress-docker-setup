@echo off
echo Stopping WordPress Docker Environment...
echo.

REM Change to project root directory
cd /d "%~dp0..\.."

docker-compose down

echo.
echo All containers stopped.
pause

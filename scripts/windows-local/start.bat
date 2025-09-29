@echo off
echo ===============================================
echo       WordPress Local Environment
echo ===============================================
echo.

REM Change to project root directory
cd /d "%~dp0..\.."

REM Check if Docker is running
docker info >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Error: Docker is not running. Please start Docker Desktop.
    pause
    exit /b 1
)

echo 🏠 Starting LOCAL environment...

REM Check if .env file exists
if not exist ".env" (
    echo Creating .env file from template...
    copy ".env.example" ".env"
    echo ⚠️ Please edit .env file with your configuration before running again.
    pause
    exit /b 1
)

echo 🚀 Building and starting containers...
docker-compose up -d --build

echo.
echo ⏳ Waiting for services to be ready...
timeout /t 30 /nobreak >nul

echo.
echo 🎉 WordPress Local Environment Started!
echo.
echo 🌐 WordPress URL: http://localhost:8080
echo 🗄️ phpMyAdmin URL: http://localhost:8081
echo.
echo 📊 Container Status:
docker-compose ps

echo.
echo 💡 Next Steps:
echo 1. Open http://localhost:8080 to setup WordPress
echo 2. Use phpMyAdmin at http://localhost:8081 for database management
echo 3. Start developing your WordPress site!
echo.
echo 📋 Available Commands:
echo - scripts\windows-local\stop.bat
echo - scripts\windows-local\logs.bat
echo - scripts\windows-local\backup.bat
echo - scripts\windows-local\export-for-shared-hosting.bat
echo - scripts\windows-local\export-for-vps.bat
echo - scripts\windows-local\deploy-to-uat.bat
echo.
pause

@echo off
echo Wordpress Docker Build and Push Script
echo =======================================
echo.

REM Change to project root directory
cd /d "%~dp0.."

REM Check if Docker is running
docker info >nul 2>&1
if %errorlevel% neq 0 (
    echo Error: Docker is not running. Please start Docker Desktop..
    pause
    exit /b 1
)

REM Set Image names and tag
set WP_IMAGE=kwebmaker/wordpress-app-test
set TAG=latest

echo Building Wordpress Docker Image...
echo Image: %WP_IMAGE%:%TAG%
docker build -t %WP_IMAGE%:%TAG% .

echo Build completed successfully!
echo.

REM Ask for Docker Push
set /p PUSH_CHOICE="Do you want to push to Docker Hub? (y/n): "
if /i "%PUSH_CHOICE%" == "y" (
    echo Pushing Wordpress Image to Docker Hub...
    docker push %WP_IMAGE%:%TAG%

    echo Successfully pushed the Wordpress Image to Docker Hub!
    echo Wordpress: %WP_IMAGE%:%TAG%
) else (
    echo Skipping Docker Hub push
)

echo.
echo Process Completed!
echo.
pause
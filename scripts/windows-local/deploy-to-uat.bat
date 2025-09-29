@echo off
echo ==========================================
echo     WordPress Real UAT Deployment
echo ==========================================
echo.

cd /d "%~dp0..\.."

REM Load environment variables
if not exist ".env" (
    echo Error: .env file not found. Please create it from .env.example
    pause
    exit /b 1
)

REM Parse .env file for required variables
for /f "usebackq tokens=1,2 delims==" %%a in (".env") do (
    if "%%a"=="DB_ROOT_PASSWORD" set DB_ROOT_PASSWORD=%%b
    if "%%a"=="UAT_SERVER_IP" set UAT_SERVER_IP=%%b
    if "%%a"=="UAT_SERVER_USER" set UAT_SERVER_USER=%%b
    if "%%a"=="UAT_PEM_FILE" set UAT_PEM_FILE=%%b
    if "%%a"=="DOCKER_IMAGE" set DOCKER_IMAGE=%%b
    if "%%a"=="DB_PASSWORD" set DB_PASSWORD=%%b
    if "%%a"=="UAT_DOMAIN" set UAT_DOMAIN=%%b
    if "%%a"=="UAT_PROTOCOL" set UAT_PROTOCOL=%%b
)

REM Set default protocol if not specified
if "%UAT_PROTOCOL%"=="" set UAT_PROTOCOL=http

REM Determine site URL (domain takes priority over IP)
if not "%UAT_DOMAIN%"=="" (
    set SITE_URL=%UAT_PROTOCOL%://%UAT_DOMAIN%
    set WP_URL=%UAT_PROTOCOL%://%UAT_DOMAIN%
    set PMA_URL=%UAT_PROTOCOL%://%UAT_DOMAIN%:8081
) else (
    set SITE_URL=http://%UAT_SERVER_IP%:8080
    set WP_URL=http://%UAT_SERVER_IP%:8080
    set PMA_URL=http://%UAT_SERVER_IP%:8081
)

REM Check required variables
if "%DB_ROOT_PASSWORD%"=="" (
    echo Error: DB_ROOT_PASSWORD not set in .env file
    pause
    exit /b 1
)
if "%UAT_SERVER_IP%"=="" (
    echo Error: UAT_SERVER_IP not set in .env file
    pause
    exit /b 1
)

REM Check if local containers are running for database export
docker-compose ps | findstr "Up" >nul
if %ERRORLEVEL% neq 0 (
    echo Error: Local development containers not running
    echo Start local environment first: docker-compose up -d
    pause
    exit /b 1
)

REM Create backups directory if it doesn't exist
if not exist "backups" mkdir backups

REM Step 1: Export database from local environment
echo [1/5] Exporting database from local environment...
docker-compose exec -T db mysqldump -u root -p%DB_ROOT_PASSWORD% wordpress > backups\latest-db.sql
if %ERRORLEVEL% neq 0 (
    echo Failed to export database
    pause
    exit /b 1
)
echo Database exported successfully

REM Step 2: Build Docker image with latest changes
echo [2/5] Building Docker image with latest changes...
docker build -t %DOCKER_IMAGE% .
if %ERRORLEVEL% neq 0 (
    echo Failed to build Docker image
    pause
    exit /b 1
)
echo Docker image built successfully

REM Step 3: Push image to DockerHub
echo [3/5] Pushing image to DockerHub...
docker push %DOCKER_IMAGE%
if %ERRORLEVEL% neq 0 (
    echo Failed to push image to DockerHub
    pause
    exit /b 1
)
echo Image pushed to DockerHub successfully

REM Step 4: Deploy to real UAT using optimized SSH commands
echo [4/5] Deploying to Real UAT server (%UAT_SERVER_IP%)...

REM Fix PEM file permissions
icacls "%UAT_PEM_FILE%" /inheritance:r >nul 2>&1
icacls "%UAT_PEM_FILE%" /remove "NT AUTHORITY\Authenticated Users" >nul 2>&1
icacls "%UAT_PEM_FILE%" /remove "BUILTIN\Users" >nul 2>&1
icacls "%UAT_PEM_FILE%" /remove "Everyone" >nul 2>&1
icacls "%UAT_PEM_FILE%" /grant:r "%USERNAME%:(R)" >nul 2>&1

REM Copy database file to UAT server
scp -i "%UAT_PEM_FILE%" -o StrictHostKeyChecking=no backups\latest-db.sql %UAT_SERVER_USER%@%UAT_SERVER_IP%:/tmp/

REM Copy pearl_club theme to UAT server
scp -i "%UAT_PEM_FILE%" -o StrictHostKeyChecking=no -r wordpress\wp-content\themes\pearl_club %UAT_SERVER_USER%@%UAT_SERVER_IP%:/tmp/

REM Copy uploads directory to UAT server
ssh -i "%UAT_PEM_FILE%" -o StrictHostKeyChecking=no %UAT_SERVER_USER%@%UAT_SERVER_IP% "mkdir -p /tmp/uploads && rm -rf /tmp/uploads/*"
scp -i "%UAT_PEM_FILE%" -o StrictHostKeyChecking=no -r wordpress\wp-content\uploads\* %UAT_SERVER_USER%@%UAT_SERVER_IP%:/tmp/uploads/

REM Deploy containers via SSH
echo Cleaning and starting MySQL...
ssh -i "%UAT_PEM_FILE%" -o ConnectTimeout=60 -o StrictHostKeyChecking=no %UAT_SERVER_USER%@%UAT_SERVER_IP% "docker stop wp_uat_app wp_uat_db wp_uat_pma 2>/dev/null || true && docker rm wp_uat_app wp_uat_db wp_uat_pma 2>/dev/null || true && docker volume rm wp_uat_data 2>/dev/null || true && docker network create uat_network 2>/dev/null || true && docker run -d --name wp_uat_db --network uat_network -e MYSQL_DATABASE=wordpress -e MYSQL_USER=wordpress -e MYSQL_PASSWORD=%DB_PASSWORD% -e MYSQL_ROOT_PASSWORD=%DB_ROOT_PASSWORD% -v wp_uat_data:/var/lib/mysql -p 3306:3306 mysql:8.0 --default-authentication-plugin=mysql_native_password && sleep 30 && echo 'MySQL ready'"

echo Importing database...
ssh -i "%UAT_PEM_FILE%" -o ConnectTimeout=60 -o StrictHostKeyChecking=no %UAT_SERVER_USER%@%UAT_SERVER_IP% "echo 'Waiting for MySQL to be ready...' && for i in {1..30}; do if docker exec wp_uat_db mysql -u root -p%DB_ROOT_PASSWORD% -e 'SELECT 1' >/dev/null 2>&1; then echo 'MySQL is ready'; break; fi; echo 'Waiting...'; sleep 2; done && docker exec wp_uat_db mysql -u root -p%DB_ROOT_PASSWORD% -e 'DROP DATABASE IF EXISTS wordpress; CREATE DATABASE wordpress;' && docker cp /tmp/latest-db.sql wp_uat_db:/tmp/ && docker exec wp_uat_db mysql -u root -p%DB_ROOT_PASSWORD% wordpress -e 'source /tmp/latest-db.sql' && docker exec wp_uat_db mysql -u root -p%DB_ROOT_PASSWORD% wordpress -e \"UPDATE wp_options SET option_value = '%SITE_URL%' WHERE option_name IN ('home', 'siteurl');\" && echo 'Database imported and URLs updated to %SITE_URL%'"

echo Starting WordPress and phpMyAdmin...
ssh -i "%UAT_PEM_FILE%" -o ConnectTimeout=30 -o StrictHostKeyChecking=no %UAT_SERVER_USER%@%UAT_SERVER_IP% "docker run -d --name wp_uat_app --network uat_network -e WORDPRESS_DB_HOST=wp_uat_db -e WORDPRESS_DB_USER=wordpress -e WORDPRESS_DB_PASSWORD=%DB_PASSWORD% -e WORDPRESS_DB_NAME=wordpress -v wp_uat_uploads:/var/www/html/wp-content/uploads -p 8080:80 %DOCKER_IMAGE% && docker cp /tmp/pearl_club wp_uat_app:/var/www/html/wp-content/themes/ && docker exec wp_uat_app chown -R www-data:www-data /var/www/html/wp-content/themes/pearl_club && docker cp /tmp/uploads/. wp_uat_app:/var/www/html/wp-content/uploads/ && docker exec wp_uat_app chown -R www-data:www-data /var/www/html/wp-content/uploads/ && docker run -d --name wp_uat_pma --network uat_network -e PMA_HOST=wp_uat_db -e PMA_USER=wordpress -e PMA_PASSWORD=%DB_PASSWORD% -p 8081:80 phpmyadmin:latest && echo 'All containers started'"

echo Containers deployed successfully
echo Deployed to Real UAT successfully

REM Step 5: Verify deployment
echo [5/5] Verifying deployment...
timeout /t 10 /nobreak >nul

REM Test WordPress accessibility
curl -s -o nul -w "WordPress: %%{http_code}" %WP_URL%
echo.

echo.
echo Deployment completed successfully!
echo Real UAT URLs:
echo    WordPress: %WP_URL%
echo    phpMyAdmin: %PMA_URL%
echo.
echo Check deployment status:
echo    ssh -i "%UAT_PEM_FILE%" %UAT_SERVER_USER%@%UAT_SERVER_IP% "docker ps"
echo.
pause

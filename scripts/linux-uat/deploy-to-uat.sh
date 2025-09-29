#!/bin/bash
echo "=========================================="
echo "    WordPress Real UAT Deployment"
echo "=========================================="
echo

# Change to project root directory
cd "$(dirname "$0")/../.."

# Load environment variables
if [ ! -f ".env" ]; then
    echo "❌ Error: .env file not found. Please create it from .env.example"
    exit 1
fi

# Source environment variables
export $(grep -v '^#' .env | xargs)

# Set default protocol if not specified
UAT_PROTOCOL=${UAT_PROTOCOL:-http}

# Determine site URL (domain takes priority over IP)
if [ -n "$UAT_DOMAIN" ]; then
    SITE_URL="${UAT_PROTOCOL}://${UAT_DOMAIN}"
    WP_URL="${UAT_PROTOCOL}://${UAT_DOMAIN}"
    if [ "$UAT_PROTOCOL" = "https" ]; then
        PMA_URL="${UAT_PROTOCOL}://${UAT_DOMAIN}:8081"
    else
        PMA_URL="${UAT_PROTOCOL}://${UAT_DOMAIN}:8081"
    fi
else
    SITE_URL="http://${UAT_SERVER_IP}:8080"
    WP_URL="http://${UAT_SERVER_IP}:8080"
    PMA_URL="http://${UAT_SERVER_IP}:8081"
fi

# Check required variables
if [ -z "$DB_ROOT_PASSWORD" ]; then
    echo "❌ Error: DB_ROOT_PASSWORD not set in .env file"
    exit 1
fi

if [ -z "$UAT_SERVER_IP" ]; then
    echo "❌ Error: UAT_SERVER_IP not set in .env file"
    exit 1
fi

if [ -z "$UAT_SERVER_USER" ]; then
    echo "❌ Error: UAT_SERVER_USER not set in .env file"
    exit 1
fi

if [ -z "$UAT_PEM_FILE" ]; then
    echo "❌ Error: UAT_PEM_FILE not set in .env file"
    exit 1
fi

# Check if PEM file exists
if [ ! -f "$UAT_PEM_FILE" ]; then
    echo "❌ Error: PEM file not found: $UAT_PEM_FILE"
    exit 1
fi

# Fix PEM file permissions
chmod 600 "$UAT_PEM_FILE"

if [ -z "$DOCKER_IMAGE" ]; then
    echo "❌ Error: DOCKER_IMAGE not set in .env file"
    exit 1
fi

# Check if local containers are running for database export
if ! docker-compose ps | grep -q "Up"; then
    echo "❌ Error: Local development containers not running"
    echo "💡 Start local environment first: docker-compose up -d"
    exit 1
fi

# Create backups directory if it doesn't exist
mkdir -p backups

# Step 1: Export database from local environment
echo "[1/5] Exporting database from local environment..."
docker-compose exec -T db mysqldump -u root -p${DB_ROOT_PASSWORD} wordpress > backups/latest-db.sql
if [ $? -eq 0 ]; then
    echo "✅ Database exported successfully"
else
    echo "❌ Failed to export database"
    exit 1
fi

# Step 2: Build Docker image with latest changes
echo "[2/5] Building Docker image with latest changes..."
docker build -t ${DOCKER_IMAGE} .
if [ $? -eq 0 ]; then
    echo "✅ Docker image built successfully"
else
    echo "❌ Failed to build Docker image"
    exit 1
fi

# Step 3: Push image to DockerHub
echo "[3/5] Pushing image to DockerHub..."
docker push ${DOCKER_IMAGE}
if [ $? -eq 0 ]; then
    echo "✅ Image pushed to DockerHub successfully"
else
    echo "❌ Failed to push image to DockerHub"
    exit 1
fi

# Step 4: Deploy to real UAT using direct SSH commands
echo "[4/5] Deploying to Real UAT server (${UAT_SERVER_IP})..."

# Copy database file to UAT server
scp -i "$UAT_PEM_FILE" -o StrictHostKeyChecking=no backups/latest-db.sql ${UAT_SERVER_USER}@${UAT_SERVER_IP}:/tmp/

# Copy theme files to UAT server
echo "Copying pearl_club theme to UAT server..."
scp -i "$UAT_PEM_FILE" -o StrictHostKeyChecking=no -r wordpress/wp-content/themes/pearl_club ${UAT_SERVER_USER}@${UAT_SERVER_IP}:/tmp/

# Copy uploads directory to UAT server
echo "Copying uploads directory to UAT server..."
ssh -i "$UAT_PEM_FILE" -o StrictHostKeyChecking=no ${UAT_SERVER_USER}@${UAT_SERVER_IP} "mkdir -p /tmp/uploads && rm -rf /tmp/uploads/*"
scp -i "$UAT_PEM_FILE" -o StrictHostKeyChecking=no -r wordpress/wp-content/uploads/* ${UAT_SERVER_USER}@${UAT_SERVER_IP}:/tmp/uploads/

# Deploy containers via SSH
ssh -i "$UAT_PEM_FILE" -o StrictHostKeyChecking=no ${UAT_SERVER_USER}@${UAT_SERVER_IP} << EOF
# Stop existing containers
docker stop wp_uat_app wp_uat_db wp_uat_pma 2>/dev/null || true
docker rm wp_uat_app wp_uat_db wp_uat_pma 2>/dev/null || true
docker volume rm wp_uat_data 2>/dev/null || true

# Create network
docker network create uat_network 2>/dev/null || true

# Start MySQL container
docker run -d \
  --name wp_uat_db \
  --network uat_network \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wordpress \
  -e MYSQL_PASSWORD=${DB_PASSWORD} \
  -e MYSQL_ROOT_PASSWORD=${DB_ROOT_PASSWORD} \
  -v wp_uat_data:/var/lib/mysql \
  -p 3306:3306 \
  mysql:8.0 --default-authentication-plugin=mysql_native_password

# Wait for MySQL to be ready
sleep 30

# Import database
docker exec wp_uat_db mysql -u root -p${DB_ROOT_PASSWORD} -e "DROP DATABASE IF EXISTS wordpress; CREATE DATABASE wordpress;"
docker cp /tmp/latest-db.sql wp_uat_db:/tmp/
docker exec wp_uat_db mysql -u root -p${DB_ROOT_PASSWORD} wordpress -e "source /tmp/latest-db.sql"

# Update WordPress URLs in database
docker exec wp_uat_db mysql -u root -p${DB_ROOT_PASSWORD} wordpress -e "UPDATE wp_options SET option_value = '${SITE_URL}' WHERE option_name IN ('home', 'siteurl');"
echo "✅ Database imported and URLs updated to ${SITE_URL}"

# Start WordPress container
docker run -d \
  --name wp_uat_app \
  --network uat_network \
  -e WORDPRESS_DB_HOST=wp_uat_db \
  -e WORDPRESS_DB_USER=wordpress \
  -e WORDPRESS_DB_PASSWORD=${DB_PASSWORD} \
  -e WORDPRESS_DB_NAME=wordpress \
  -v wp_uat_uploads:/var/www/html/wp-content/uploads \
  -p 8080:80 \
  ${DOCKER_IMAGE}

# Copy pearl_club theme into container
docker cp /tmp/pearl_club wp_uat_app:/var/www/html/wp-content/themes/
docker exec wp_uat_app chown -R www-data:www-data /var/www/html/wp-content/themes/pearl_club

# Copy uploads into container
docker cp /tmp/uploads/. wp_uat_app:/var/www/html/wp-content/uploads/
docker exec wp_uat_app chown -R www-data:www-data /var/www/html/wp-content/uploads/

# Start phpMyAdmin container
docker run -d \
  --name wp_uat_pma \
  --network uat_network \
  -e PMA_HOST=wp_uat_db \
  -e PMA_USER=wordpress \
  -e PMA_PASSWORD=${DB_PASSWORD} \
  -p 8081:80 \
  phpmyadmin:latest

echo "✅ Containers deployed successfully"
EOF

if [ $? -eq 0 ]; then
    echo "✅ Deployed to Real UAT successfully"
else
    echo "❌ Failed to deploy to Real UAT"
    exit 1
fi

# Step 5: Verify deployment
echo "[5/5] Verifying deployment..."
sleep 10

# Test WordPress accessibility
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" ${WP_URL})
if [ "$HTTP_STATUS" = "200" ] || [ "$HTTP_STATUS" = "301" ]; then
    echo "✅ WordPress is accessible (HTTP $HTTP_STATUS)"
else
    echo "⚠️  WordPress returned HTTP $HTTP_STATUS"
fi

echo
echo "🎉 Deployment completed successfully!"
echo "🌐 Real UAT URLs:"
echo "   WordPress: ${WP_URL}"
echo "   phpMyAdmin: ${PMA_URL}"
echo
echo "📊 Check deployment status:"
echo "   ssh -i $UAT_PEM_FILE ${UAT_SERVER_USER}@${UAT_SERVER_IP} 'docker ps'"

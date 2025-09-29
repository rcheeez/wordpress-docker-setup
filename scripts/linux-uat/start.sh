#!/bin/bash
echo "==============================================="
echo "       WordPress Local Environment"
echo "==============================================="
echo

# Change to project root directory
cd "$(dirname "$0")/../.."

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    echo "❌ Error: Docker is not running. Please start Docker."
    exit 1
fi

echo "🏠 Starting LOCAL environment..."

# Check if .env file exists
if [ ! -f ".env" ]; then
    echo "Creating .env file from template..."
    cp ".env.example" ".env"
    echo "⚠️ Please edit .env file with your configuration before running again."
    exit 1
fi

echo "🚀 Building and starting containers..."
docker-compose up -d --build

echo
echo "⏳ Waiting for services to be ready..."
sleep 30

echo
echo "🎉 WordPress Local Environment Started!"
echo
echo "🌐 WordPress URL: http://localhost:8080"
echo "🗄️ phpMyAdmin URL: http://localhost:8081"
echo
echo "📊 Container Status:"
docker-compose ps

echo
echo "💡 Next Steps:"
echo "1. Open http://localhost:8080 to setup WordPress"
echo "2. Use phpMyAdmin at http://localhost:8081 for database management"
echo "3. Start developing your WordPress site!"
echo
echo "📋 Available Commands:"
echo "- scripts/linux-uat/stop.sh"
echo "- scripts/linux-uat/logs.sh"
echo "- scripts/linux-uat/backup.sh"
echo "- scripts/linux-uat/deploy-to-uat.sh"
echo

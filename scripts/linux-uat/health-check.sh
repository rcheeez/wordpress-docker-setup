#!/bin/bash
echo "=========================================="
echo "    WordPress Environment Health Check"
echo "=========================================="
echo

# Change to project root directory
cd "$(dirname "$0")/../.."

echo "🔍 Checking Docker status..."
if ! docker info >/dev/null 2>&1; then
    echo "❌ Docker is not running"
    exit 1
else
    echo "✅ Docker is running"
fi

echo
echo "📊 Container Status:"
if docker-compose ps | grep -q "Up"; then
    docker-compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"
    echo "✅ Containers are running"
else
    echo "❌ No containers running"
    echo "💡 Start with: scripts/linux-uat/start.sh"
    exit 1
fi

echo
echo "🌐 Service Health Check:"

# Test WordPress
echo -n "WordPress (http://localhost:8080): "
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8080 2>/dev/null)
if [ "$HTTP_STATUS" = "200" ] || [ "$HTTP_STATUS" = "301" ] || [ "$HTTP_STATUS" = "302" ]; then
    echo "✅ Healthy (HTTP $HTTP_STATUS)"
else
    echo "❌ Unhealthy (HTTP $HTTP_STATUS)"
fi

# Test phpMyAdmin
echo -n "phpMyAdmin (http://localhost:8081): "
PMA_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8081 2>/dev/null)
if [ "$PMA_STATUS" = "200" ]; then
    echo "✅ Healthy (HTTP $PMA_STATUS)"
else
    echo "❌ Unhealthy (HTTP $PMA_STATUS)"
fi

# Test Database Connection
echo -n "Database Connection: "
if docker-compose exec -T db mysql -u root -prootpassword123 -e "SELECT 1;" >/dev/null 2>&1; then
    echo "✅ Connected"
else
    echo "❌ Connection failed"
fi

echo
echo "💾 Storage Usage:"
echo "Docker volumes:"
docker system df -v | grep -E "(VOLUME NAME|wordpress-docker-setup)" || echo "No volumes found"

echo
echo "📈 Resource Usage:"
docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}"

echo
echo "🔧 Quick Actions:"
echo "- View logs: scripts/linux-uat/logs.sh"
echo "- Restart: docker-compose restart"
echo "- Stop: scripts/linux-uat/stop.sh"
echo

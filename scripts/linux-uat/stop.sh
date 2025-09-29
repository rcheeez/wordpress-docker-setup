#!/bin/bash
echo "=========================================="
echo "    Stopping WordPress Environment"
echo "=========================================="
echo

# Change to project root directory
cd "$(dirname "$0")/../.."

echo "🛑 Stopping WordPress containers..."
docker-compose down

echo
echo "✅ WordPress environment stopped successfully!"
echo
echo "💡 To start again: scripts/linux-uat/start.sh"
echo

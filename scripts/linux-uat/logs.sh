#!/bin/bash
echo "=========================================="
echo "    WordPress Container Logs"
echo "=========================================="
echo

# Change to project root directory
cd "$(dirname "$0")/../.."

echo "📋 Available containers:"
docker-compose ps --format "table {{.Name}}\t{{.Status}}"

echo
echo "Select container to view logs:"
echo "1. WordPress (app)"
echo "2. MySQL (database)"
echo "3. phpMyAdmin"
echo "4. All containers"
echo

read -p "Enter your choice (1-4): " choice

case $choice in
    1)
        echo "📄 WordPress logs (press Ctrl+C to exit):"
        docker-compose logs -f wordpress
        ;;
    2)
        echo "📄 MySQL logs (press Ctrl+C to exit):"
        docker-compose logs -f db
        ;;
    3)
        echo "📄 phpMyAdmin logs (press Ctrl+C to exit):"
        docker-compose logs -f phpmyadmin
        ;;
    4)
        echo "📄 All container logs (press Ctrl+C to exit):"
        docker-compose logs -f
        ;;
    *)
        echo "❌ Invalid choice: $choice"
        exit 1
        ;;
esac

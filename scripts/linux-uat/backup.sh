#!/bin/bash
echo "=========================================="
echo "    WordPress Backup Creator"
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

# Check required variables
if [ -z "$DB_ROOT_PASSWORD" ]; then
    echo "❌ Error: DB_ROOT_PASSWORD not set in .env file"
    exit 1
fi

# Create backups directory if it doesn't exist
mkdir -p backups

# Generate timestamp for backup filename
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_DIR="backups/backup_$TIMESTAMP"

echo "📦 Creating backup: $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"

# Check if containers are running
if ! docker-compose ps | grep -q "Up"; then
    echo "❌ Error: WordPress containers are not running"
    echo "💡 Start containers first: scripts/linux-uat/start.sh"
    exit 1
fi

echo "🗄️ Backing up database..."
docker-compose exec -T db mysqldump -u root -p${DB_ROOT_PASSWORD} wordpress > "$BACKUP_DIR/database.sql"

if [ $? -eq 0 ]; then
    echo "✅ Database backup completed"
else
    echo "❌ Database backup failed"
    exit 1
fi

echo "📁 Backing up WordPress files..."
cp -r wordpress/ "$BACKUP_DIR/"

if [ $? -eq 0 ]; then
    echo "✅ WordPress files backup completed"
else
    echo "❌ WordPress files backup failed"
    exit 1
fi

echo "📋 Creating backup info..."
cat > "$BACKUP_DIR/backup_info.txt" << EOF
WordPress Backup Information
============================
Backup Date: $(date)
Backup Type: Full (Database + Files)
WordPress Version: $(docker-compose exec -T wordpress wp core version --allow-root 2>/dev/null || echo "Unknown")
Database Size: $(du -h "$BACKUP_DIR/database.sql" | cut -f1)
Files Size: $(du -sh "$BACKUP_DIR/wordpress" | cut -f1)

Restore Instructions:
1. Import database.sql to your MySQL database
2. Copy wordpress/ folder contents to your web root
3. Update wp-config.php with your database credentials
EOF

echo
echo "🎉 Backup completed successfully!"
echo "📁 Backup location: $BACKUP_DIR"
echo "📊 Backup contents:"
ls -la "$BACKUP_DIR"
echo
echo "💡 To restore this backup, use the files in: $BACKUP_DIR"
echo

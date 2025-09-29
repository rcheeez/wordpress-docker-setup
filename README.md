# WordPress Docker Development Environment

A complete Docker-based WordPress development environment designed for professional WordPress development teams. Supports local development on Windows and UAT/production deployment on Linux servers.

## 🎯 Perfect For WordPress Development Teams

This setup is specifically designed for teams that:
- Develop WordPress sites locally on Windows machines
- Deploy to Linux-based UAT/production servers
- Need consistent development environments across team members
- Want streamlined deployment workflows

## 🏗️ Architecture Overview

### Platform-Specific Design
- **Windows (Local Development)**: Optimized scripts for local WordPress development
- **Linux (UAT/Production)**: Server deployment scripts for staging and production environments

### Services & Ports
| Service | Local Port | UAT Port | Purpose |
|---------|------------|----------|---------|
| WordPress | 8080 | 8080 | Main WordPress site |
| phpMyAdmin | 8081 | 8081 | Database management |
| MySQL | 3306 | 3306 | Database server |

## 📁 Project Structure

```
wordpress-docker-setup/
├── docker-compose.yml              # Main Docker configuration
├── .env                           # Environment variables (see .env.example)
├── .env.example                   # Environment template
├── uploads.ini                    # PHP 8.3 configuration
├── Dockerfile                     # Custom WordPress image
├── wordpress/                     # WordPress files (auto-generated)
├── mysql/
│   └── init/
│       └── 01-init.sql           # MySQL initialization
├── scripts/
│   ├── windows-local/            # Windows development scripts
│   │   ├── start.bat            # Start local environment
│   │   ├── stop.bat             # Stop environment
│   │   ├── backup.bat           # Create backups
│   │   ├── logs.bat             # View logs
│   │   ├── health-check.bat     # System health check
│   │   ├── deploy-to-uat.bat    # Deploy to UAT server
│   │   ├── export-for-shared-hosting.bat
│   │   └── export-for-vps.bat
│   └── linux-uat/               # Linux server scripts
│       ├── start.sh             # Start UAT environment
│       ├── stop.sh              # Stop environment
│       ├── backup.sh            # Server backups
│       ├── logs.sh              # View server logs
│       ├── health-check.sh      # Server health check
│       └── deploy-to-uat.sh     # UAT deployment
├── backups/                      # Local backups
└── exports/                      # Deployment packages
```

## 🚀 Quick Start

### Prerequisites
- **Windows**: Docker Desktop, Git (optional)
- **Linux Server**: Docker, Docker Compose

### Local Development Setup (Windows)
1. **Clone/Download** this repository
2. **Copy environment file**:
   ```cmd
   copy .env.example .env
   ```
3. **Edit .env file** with your preferred settings (see Configuration section)
4. **Start development environment**:
   ```cmd
   scripts\windows-local\start.bat
   ```
5. **Access your site**:
   - WordPress: http://localhost:8080
   - phpMyAdmin: http://localhost:8081

### UAT Server Setup (Linux)
1. **Upload project** to Linux server
2. **Make scripts executable**:
   ```bash
   chmod +x scripts/linux-uat/*.sh
   ```
3. **Configure environment**:
   ```bash
   cp .env.example .env
   # Edit .env with production settings
   ```
4. **Start UAT environment**:
   ```bash
   ./scripts/linux-uat/start.sh
   ```

## 🔧 Configuration

### Environment Variables (.env)
Copy `.env.example` to `.env` and customize:

```bash
# Database Configuration
DB_NAME=wordpress
DB_USER=wordpress
DB_PASSWORD=your_secure_password_here
DB_ROOT_PASSWORD=your_root_password_here

# WordPress Configuration
WP_PORT=8080
WP_DEBUG=false

# phpMyAdmin Configuration
PMA_PORT=8081

# Environment Type
ENVIRONMENT=development  # or staging, production
```

**Important**: Never commit `.env` file to version control. Always use strong passwords for production environments.

### PHP Configuration (uploads.ini)
- **PHP Version**: 8.3 (Latest Stable)
- **Memory Limit**: 512M
- **Upload Limit**: 128M
- **Execution Time**: 600s

## 🔄 Development Workflow

### Local Development (Windows)
```cmd
# Start development
scripts\windows-local\start.bat

# View logs
scripts\windows-local\logs.bat

# Create backup
scripts\windows-local\backup.bat

# Health check
scripts\windows-local\health-check.bat

# Stop environment
scripts\windows-local\stop.bat
```

### UAT Deployment (Linux)
```bash
# Start UAT environment
./scripts/linux-uat/start.sh

# Deploy from local to UAT
./scripts/linux-uat/deploy-to-uat.sh

# Monitor UAT
./scripts/linux-uat/health-check.sh

# View UAT logs
./scripts/linux-uat/logs.sh
```

## 🚀 Deployment Options

### Option 1: UAT Server Deployment
**Best for staging/testing environments**

1. **From Windows (Local)**:
   ```cmd
   scripts\windows-local\deploy-to-uat.bat
   ```
2. **On Linux Server**:
   ```bash
   ./scripts/linux-uat/deploy-to-uat.sh
   ```

### Option 2: VPS Production Deployment
**For Docker-enabled VPS servers**

1. **Export for VPS**:
   ```cmd
   scripts\windows-local\export-for-vps.bat
   ```
2. **Upload and deploy** on VPS with Docker support

### Option 3: Shared Hosting Deployment
**For traditional cPanel/shared hosting**

1. **Export for shared hosting**:
   ```cmd
   scripts\windows-local\export-for-shared-hosting.bat
   ```
2. **Upload files** via FTP/File Manager
3. **Import database** via phpMyAdmin
4. **Update wp-config.php** with hosting credentials

## 🔒 Security Best Practices

### Development Environment
- Default passwords for convenience
- Debug mode available for troubleshooting
- All ports accessible locally

### Production Environment
- **Change all default passwords** in `.env`
- **Disable debug mode** (`WP_DEBUG=false`)
- **Use HTTPS/SSL certificates**
- **Configure firewall rules**
- **Regular security updates**
- **Automated backups**

## 🛠️ Platform Differences

### Why Windows for Local Development?
- **Developer-friendly**: Most WordPress developers use Windows
- **Easy setup**: Docker Desktop provides GUI management
- **Batch scripts**: Familiar `.bat` files for Windows users
- **IDE integration**: Better integration with Windows-based IDEs

### Why Linux for UAT/Production?
- **Server standard**: Most web servers run Linux
- **Performance**: Better Docker performance on Linux
- **Security**: Enhanced security features
- **Cost-effective**: Linux servers are more affordable
- **Shell scripts**: Native bash scripting support

## 💾 Data Management

### Persistent Data
- **Database**: Docker volume `db_data`
- **WordPress Files**: `./wordpress/` directory
- **Uploads**: Accessible via WordPress admin

### Backup Strategy
- **Local**: Use Windows backup scripts
- **UAT**: Use Linux backup scripts
- **Automated**: Set up cron jobs for regular backups
- **Manual**: Export database + copy WordPress files

## 🐛 Troubleshooting

### Common Issues

**Docker not starting**
```cmd
# Windows: Check Docker Desktop is running
# Linux: Check Docker service
sudo systemctl status docker
```

**Port conflicts**
```bash
# Change ports in .env file
WP_PORT=8090
PMA_PORT=8091
```

**Database connection errors**
```bash
# Wait for MySQL initialization (30-60 seconds)
# Check credentials in .env file
# Restart containers
```

**Permission issues (Linux)**
```bash
# Fix script permissions
chmod +x scripts/linux-uat/*.sh

# Fix file ownership
sudo chown -R $USER:$USER wordpress/
```

## 👥 Team Collaboration

### New Developer Setup
1. **Clone repository**
2. **Copy `.env.example` to `.env`**
3. **Customize environment variables**
4. **Run `scripts\windows-local\start.bat`**
5. **Start developing**

### Version Control Best Practices
- **Include**: Project files, scripts, documentation
- **Exclude**: `.env`, `wordpress/wp-config.php`, `backups/`, `exports/`
- **Share**: `.env.example` for team reference

## 📊 Environment Comparison

| Feature | Local (Windows) | UAT (Linux) | Production |
|---------|----------------|-------------|------------|
| **Purpose** | Development | Testing | Live Site |
| **Platform** | Windows + Docker Desktop | Linux + Docker | Linux Server |
| **Scripts** | `.bat` files | `.sh` files | `.sh` files |
| **Debug Mode** | Enabled | Optional | Disabled |
| **Security** | Basic | Enhanced | Maximum |
| **Backups** | Manual | Automated | Automated |

## 🎉 Getting Started

### For Local Development:
1. **Run**: `scripts\windows-local\start.bat`
2. **Open**: http://localhost:8080
3. **Develop**: Your WordPress site

### For UAT Deployment:
1. **Setup**: Linux server with Docker
2. **Deploy**: Using deployment scripts
3. **Test**: Staging environment

### For Production:
1. **Export**: Using appropriate export script
2. **Deploy**: To your hosting environment
3. **Monitor**: Using health check scripts

**Happy WordPress Development! 🚀**

---

## 📚 Additional Resources

- [WordPress Documentation](https://wordpress.org/support/)
- [Docker Documentation](https://docs.docker.com/)
- [Docker Desktop for Windows](https://docs.docker.com/desktop/windows/)
- [Docker on Linux](https://docs.docker.com/engine/install/)

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

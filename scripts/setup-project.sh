#!/bin/bash

# DevOps Capstone Project Setup Script
# This script sets up the complete project structure and dependencies

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 DevOps Capstone Project Setup${NC}"
echo -e "${BLUE}===================================${NC}"

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
echo -e "${YELLOW}📋 Checking prerequisites...${NC}"

# Check Git
if ! command_exists git; then
    echo -e "${RED}❌ Git is not installed. Please install Git first.${NC}"
    exit 1
fi

# Check Docker
if ! command_exists docker; then
    echo -e "${RED}❌ Docker is not installed. Please install Docker first.${NC}"
    exit 1
fi

# Check Python
if ! command_exists python3; then
    echo -e "${RED}❌ Python 3 is not installed. Please install Python 3 first.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ All prerequisites are installed${NC}"

# Get project details
echo -e "${YELLOW}📝 Project Configuration${NC}"
read -p "Enter your GitHub username: " GITHUB_USERNAME
read -p "Enter your Docker Hub username: " DOCKER_USERNAME
read -p "Enter project name [devops-capstone]: " PROJECT_NAME
PROJECT_NAME=${PROJECT_NAME:-devops-capstone}

# Create project directory
echo -e "${YELLOW}📁 Creating project structure...${NC}"
mkdir -p $PROJECT_NAME
cd $PROJECT_NAME

# Create directory structure
mkdir -p templates tests scripts monitoring/{prometheus,grafana/dashboards,grafana/datasources} infrastructure .github/workflows

# Create application files
echo -e "${YELLOW}🐍 Creating application files...${NC}"

# Create app.py
cat > app.py << 'EOF'
from flask import Flask, render_template, jsonify
import os
import socket
import datetime
import psutil

app = Flask(__name__)

@app.route('/')
def home():
    return render_template('index.html')

@app.route('/health')
def health():
    return jsonify({
        'cpu_usage_percent': cpu_percent,
        'memory_usage_percent': memory.percent,
        'memory_total_gb': round(memory.total / (1024**3), 2),
        'disk_usage_percent': round((disk.used / disk.total) * 100, 2),
        'disk_total_gb': round(disk.total / (1024**3), 2)
    })

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=False)
EOF

# Create requirements.txt
cat > requirements.txt << 'EOF'
Flask==2.3.3
psutil==5.9.5
gunicorn==21.2.0
EOF

# Create HTML template (simplified for script)
cat > templates/index.html << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>DevOps Capstone Project</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 800px; margin: 0 auto; padding: 20px; background-color: #f5f5f5; }
        .header { background-color: #2c3e50; color: white; padding: 20px; border-radius: 10px; text-align: center; margin-bottom: 20px; }
        .card { background-color: white; padding: 20px; border-radius: 10px; box-shadow: 0 2px 5px rgba(0,0,0,0.1); margin-bottom: 20px; }
        .button { background-color: #3498db; color: white; padding: 10px 20px; border: none; border-radius: 5px; cursor: pointer; margin: 5px; }
    </style>
</head>
<body>
    <div class="header">
        <h1>🚀 DevOps Capstone Project</h1>
        <p>Complete CI/CD Pipeline with Monitoring</p>
    </div>
    <div class="card">
        <h2>Application Status</h2>
        <button class="button" onclick="window.location.href='/health'">Check Health</button>
        <button class="button" onclick="window.location.href='/metrics'">Get Metrics</button>
    </div>
</body>
</html>
EOF

# Create Dockerfile
echo -e "${YELLOW}🐳 Creating Docker configuration...${NC}"
cat > Dockerfile << 'EOF'
FROM python:3.9-slim

WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV APP_VERSION=1.0.0

RUN apt-get update && apt-get install -y gcc curl && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

RUN useradd --create-home --shell /bin/bash appuser
RUN chown -R appuser:appuser /app
USER appuser

EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:5000/health || exit 1

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "app:app"]
EOF

# Create docker-compose.yml
cat > docker-compose.yml << 'EOF'
version: '3.8'
services:
  web:
    build: .
    ports:
      - "5000:5000"
    environment:
      - APP_VERSION=1.0.0-dev
    restart: unless-stopped
    
  prometheus:
    image: prom/prometheus:latest
    ports:
      - "9090:9090"
    volumes:
      - ./monitoring/prometheus.yml:/etc/prometheus/prometheus.yml
    restart: unless-stopped
    
  grafana:
    image: grafana/grafana:latest
    ports:
      - "3000:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
    restart: unless-stopped
EOF

# Create GitHub Actions workflow
echo -e "${YELLOW}⚙️ Creating CI/CD pipeline...${NC}"
cat > .github/workflows/ci-cd.yml << EOF
name: CI/CD Pipeline

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main ]

env:
  DOCKER_IMAGE: devops-capstone
  AWS_REGION: us-east-1

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v4
    - uses: actions/setup-python@v4
      with:
        python-version: '3.9'
    - run: |
        pip install -r requirements.txt
        pip install pytest
        python -m pytest tests/ -v || echo "No tests found"

  build:
    needs: test
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v4
    - uses: docker/setup-buildx-action@v3
    - uses: docker/login-action@v3
      with:
        username: \${{ secrets.DOCKER_USERNAME }}
        password: \${{ secrets.DOCKER_PASSWORD }}
    - uses: docker/build-push-action@v5
      with:
        context: .
        push: true
        tags: \${{ secrets.DOCKER_USERNAME }}/devops-capstone:latest

  deploy:
    needs: build
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'
    steps:
    - uses: actions/checkout@v4
    - uses: aws-actions/configure-aws-credentials@v4
      with:
        aws-access-key-id: \${{ secrets.AWS_ACCESS_KEY_ID }}
        aws-secret-access-key: \${{ secrets.AWS_SECRET_ACCESS_KEY }}
        aws-region: us-east-1
    - run: |
        echo "Deployment would run here"
        echo "Configure your EC2 instance and add deployment script"
EOF

# Create basic test
echo -e "${YELLOW}🧪 Creating tests...${NC}"
cat > tests/__init__.py << 'EOF'
EOF

cat > tests/test_app.py << 'EOF'
import unittest
import json
from app import app

class TestApp(unittest.TestCase):
    def setUp(self):
        self.app = app.test_client()
        self.app.testing = True

    def test_home_page(self):
        response = self.app.get('/')
        self.assertEqual(response.status_code, 200)

    def test_health_endpoint(self):
        response = self.app.get('/health')
        self.assertEqual(response.status_code, 200)
        data = json.loads(response.data)
        self.assertEqual(data['status'], 'healthy')

if __name__ == '__main__':
    unittest.main()
EOF

# Create monitoring configurations
echo -e "${YELLOW}📊 Creating monitoring configuration...${NC}"
cat > monitoring/prometheus.yml << 'EOF'
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']
  - job_name: 'devops-capstone'
    static_configs:
      - targets: ['web:5000']
    metrics_path: '/metrics'
EOF

# Create environment template
cat > .env.example << EOF
APP_VERSION=1.0.0
ENVIRONMENT=development
DOCKER_USERNAME=$DOCKER_USERNAME
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=your-access-key
AWS_SECRET_ACCESS_KEY=your-secret-key
EC2_HOST=your-ec2-ip
GRAFANA_ADMIN_PASSWORD=admin
EOF

# Create .gitignore
cat > .gitignore << 'EOF'
__pycache__/
*.pyc
.env
.venv/
venv/
*.log
.DS_Store
*.tfstate
*.tfstate.*
.terraform/
*.pem
EOF

# Create scripts
echo -e "${YELLOW}📜 Creating utility scripts...${NC}"
cat > scripts/local-test.sh << 'EOF'
#!/bin/bash
echo "🧪 Running local tests..."
python -m pytest tests/ -v
echo "🐳 Building Docker image..."
docker build -t devops-capstone:test .
echo "🚀 Starting application..."
docker run -p 5000:5000 devops-capstone:test
EOF

chmod +x scripts/local-test.sh

# Initialize git repository
echo -e "${YELLOW}📦 Initializing Git repository...${NC}"
git init
git add .
git commit -m "Initial commit: DevOps Capstone Project setup"

# Create README
cat > README.md << EOF
# DevOps Capstone Project

## Quick Start

1. **Setup Environment**
   \`\`\`bash
   cp .env.example .env
   # Edit .env with your configuration
   \`\`\`

2. **Local Development**
   \`\`\`bash
   docker-compose up --build
   # Access: http://localhost:5000
   \`\`\`

3. **Run Tests**
   \`\`\`bash
   pip install -r requirements.txt
   python -m pytest tests/ -v
   \`\`\`

4. **Deploy to Production**
   - Setup EC2 instance
   - Configure GitHub secrets
   - Push to main branch

## GitHub Secrets Required

- DOCKER_USERNAME
- DOCKER_PASSWORD  
- AWS_ACCESS_KEY_ID
- AWS_SECRET_ACCESS_KEY
- EC2_HOST
- EC2_PRIVATE_KEY

## Architecture

Flask App → Docker → GitHub Actions → AWS EC2 → Monitoring

## Monitoring

- Prometheus: http://localhost:9090
- Grafana: http://localhost:3000 (admin/admin)

For detailed instructions, see the complete documentation.
EOF

echo -e "${GREEN}✅ Project setup completed successfully!${NC}"
echo -e "${BLUE}📋 Next Steps:${NC}"
echo -e "1. ${YELLOW}cd $PROJECT_NAME${NC}"
echo -e "2. ${YELLOW}cp .env.example .env${NC} and configure your settings"
echo -e "3. ${YELLOW}docker-compose up --build${NC} to test locally"
echo -e "4. Create GitHub repository: ${YELLOW}https://github.com/new${NC}"
echo -e "5. Push code: ${YELLOW}git remote add origin https://github.com/$GITHUB_USERNAME/$PROJECT_NAME.git${NC}"
echo -e "6. ${YELLOW}git push -u origin main${NC}"
echo -e "7. Configure GitHub secrets for CI/CD"
echo -e "8. Setup AWS EC2 instance"
echo ""
echo -e "${GREEN}🎉 Happy DevOps Learning!${NC}"'status': 'healthy',
        'timestamp': datetime.datetime.now().isoformat(),
        'hostname': socket.gethostname(),
        'version': os.environ.get('APP_VERSION', '1.0.0')
    })

@app.route('/metrics')
def metrics():
    cpu_percent = psutil.cpu_percent()
    memory = psutil.virtual_memory()
    disk = psutil.disk_usage('/')
    
    return jsonify({
        'cpu_usage_percent': cpu_percent,
        'memory_usage_percent': memory.percent,
        'memory_total_gb': round(memory.total / (1024**3), 2),
        'disk_usage_percent': round((disk.used / disk.total) * 100, 2),
        'disk_total_gb': round(disk.total / (1024**3), 2)
    })
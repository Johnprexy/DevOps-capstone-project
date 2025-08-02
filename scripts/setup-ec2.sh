#!/bin/bash

# EC2 Instance Setup Script for DevOps Capstone Project
# Run this script on a fresh Ubuntu 20.04 EC2 instance

set -e

echo "🚀 Starting EC2 setup for DevOps Capstone Project..."

# Update system
echo "📦 Updating system packages..."
sudo apt update && sudo apt upgrade -y

# Install Docker
echo "🐳 Installing Docker..."
sudo apt install -y apt-transport-https ca-certificates curl gnupg lsb-release
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io

# Add ubuntu user to docker group
sudo usermod -aG docker ubuntu

# Install Docker Compose
echo "🔧 Installing Docker Compose..."
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Install additional tools
echo "🛠️ Installing additional tools..."
sudo apt install -y htop curl wget unzip jq tree

# Install AWS CLI
echo "☁️ Installing AWS CLI..."
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
rm -rf awscliv2.zip aws/

# Configure firewall
echo "🔒 Configuring firewall..."
sudo ufw allow ssh
sudo ufw allow http
sudo ufw allow https
sudo ufw allow 3000  # Grafana
sudo ufw allow 9090  # Prometheus
sudo ufw --force enable

# Enable Docker service
echo "▶️ Enabling Docker service..."
sudo systemctl enable docker
sudo systemctl start docker

# Create application directory
echo "📁 Creating application directory..."
mkdir -p /home/ubuntu/app
sudo chown ubuntu:ubuntu /home/ubuntu/app

# Create log directory
sudo mkdir -p /var/log/devops-capstone
sudo chown ubuntu:ubuntu /var/log/devops-capstone

# Setup log rotation
sudo tee /etc/logrotate.d/devops-capstone > /dev/null <<EOF
/var/log/devops-capstone/*.log {
    daily
    missingok
    rotate 7
    compress
    notifempty
    create 644 ubuntu ubuntu
}
EOF

# Create systemd service for the application
sudo tee /etc/systemd/system/devops-capstone.service > /dev/null <<EOF
[Unit]
Description=DevOps Capstone Application
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/docker run -d --name devops-capstone --restart unless-stopped -p 80:5000 ubuntu/devops-capstone:latest
ExecStop=/usr/bin/docker stop devops-capstone
ExecStopPost=/usr/bin/docker rm devops-capstone
User=ubuntu

[Install]
WantedBy=multi-user.target
EOF

# Create monitoring directory
mkdir -p /home/ubuntu/monitoring
sudo chown ubuntu:ubuntu /home/ubuntu/monitoring

echo "✅ EC2 setup completed successfully!"
echo ""
echo "📋 Next steps:"
echo "1. Configure GitHub secrets with EC2 details"
echo "2. Push code to trigger CI/CD pipeline"
echo "3. Access application at http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)"
echo ""
echo "🔧 Useful commands:"
echo "- Check Docker: docker --version"
echo "- View logs: docker logs devops-capstone"
echo "- Restart app: sudo systemctl restart devops-capstone"
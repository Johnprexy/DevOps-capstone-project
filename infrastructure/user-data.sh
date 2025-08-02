#!/bin/bash

# User data script for EC2 instance initialization
# This script runs automatically when the instance starts

set -e

# Log everything
exec > >(tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1

echo "Starting user data script for ${project_name}..."

# Update system
apt-get update
apt-get upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
usermod -aG docker ubuntu

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Install additional tools
apt-get install -y htop curl wget unzip jq tree awscli

# Create application directory
mkdir -p /home/ubuntu/app
chown ubuntu:ubuntu /home/ubuntu/app

# Create monitoring directories
mkdir -p /home/ubuntu/monitoring/{prometheus,grafana}
chown -R ubuntu:ubuntu /home/ubuntu/monitoring

# Configure firewall
ufw allow ssh
ufw allow http
ufw allow https
ufw allow 3000
ufw allow 9090
ufw --force enable

# Enable Docker service
systemctl enable docker
systemctl start docker

echo "User data script completed successfully!"
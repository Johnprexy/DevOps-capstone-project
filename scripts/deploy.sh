#!/bin/bash

# Deployment script for DevOps Capstone Project
# This script deploys the application to the EC2 instance

set -e

# Configuration
PROJECT_NAME="devops-capstone"
DOCKER_IMAGE="${DOCKER_USERNAME}/${PROJECT_NAME}:latest"
CONTAINER_NAME="${PROJECT_NAME}"
APP_PORT="80"
HEALTH_CHECK_URL="http://localhost/health"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Starting deployment of ${PROJECT_NAME}...${NC}"

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
echo -e "${YELLOW}📋 Checking prerequisites...${NC}"
if ! command_exists docker; then
    echo -e "${RED}❌ Docker is not installed${NC}"
    exit 1
fi

if ! command_exists curl; then
    echo -e "${RED}❌ curl is not installed${NC}"
    exit 1
fi

# Pull latest image
echo -e "${YELLOW}📥 Pulling latest Docker image...${NC}"
docker pull $DOCKER_IMAGE || {
    echo -e "${RED}❌ Failed to pull Docker image${NC}"
    exit 1
}

# Stop existing container
echo -e "${YELLOW}🛑 Stopping existing container...${NC}"
if docker ps -q -f name=$CONTAINER_NAME | grep -q .; then
    docker stop $CONTAINER_NAME
    echo -e "${GREEN}✅ Container stopped${NC}"
else
    echo -e "${YELLOW}ℹ️ No running container found${NC}"
fi

# Remove existing container
echo -e "${YELLOW}🗑️ Removing existing container...${NC}"
if docker ps -aq -f name=$CONTAINER_NAME | grep -q .; then
    docker rm $CONTAINER_NAME
    echo -e "${GREEN}✅ Container removed${NC}"
else
    echo -e "${YELLOW}ℹ️ No container to remove${NC}"
fi

# Run new container
echo -e "${YELLOW}🏃 Starting new container...${NC}"
docker run -d \
    --name $CONTAINER_NAME \
    --restart unless-stopped \
    -p $APP_PORT:5000 \
    -e APP_VERSION="$(date +%Y%m%d-%H%M%S)" \
    -e ENVIRONMENT="production" \
    --log-driver json-file \
    --log-opt max-size=10m \
    --log-opt max-file=3 \
    $DOCKER_IMAGE

echo -e "${GREEN}✅ Container started successfully${NC}"

# Wait for application to start
echo -e "${YELLOW}⏳ Waiting for application to start...${NC}"
sleep 15

# Health check
echo -e "${YELLOW}🏥 Performing health check...${NC}"
for i in {1..5}; do
    if curl -f $HEALTH_CHECK_URL >/dev/null 2>&1; then
        echo -e "${GREEN}✅ Health check passed${NC}"
        break
    else
        echo -e "${YELLOW}⏳ Health check attempt $i/5 failed, retrying...${NC}"
        if [ $i -eq 5 ]; then
            echo -e "${RED}❌ Health check failed after 5 attempts${NC}"
            echo -e "${YELLOW}📝 Container logs:${NC}"
            docker logs --tail 20 $CONTAINER_NAME
            exit 1
        fi
        sleep 10
    fi
done

# Show deployment info
echo -e "${GREEN}🎉 Deployment completed successfully!${NC}"
echo -e "${GREEN}📊 Deployment Information:${NC}"
echo -e "  Application URL: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4 2>/dev/null || echo 'localhost')"
echo -e "  Container Name: $CONTAINER_NAME"
echo -e "  Image: $DOCKER_IMAGE"
echo -e "  Port: $APP_PORT"

# Show running containers
echo -e "${YELLOW}📋 Running containers:${NC}"
docker ps --filter name=$CONTAINER_NAME --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo -e "${GREEN}✅ Deployment script completed${NC}"
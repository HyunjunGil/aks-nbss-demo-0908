#!/bin/bash

# Contract Backend ACR Build and Push Script
# This script builds the Docker image and pushes it to Azure Container Registry

set -euo pipefail

# Configuration
ACR_NAME="acraz01sbox144"
IMAGE_NAME="backend-contract"
IMAGE_TAG="${1:-latest}"
PLATFORM="linux/amd64"  # Force AMD64 for AKS compatibility

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 Contract Backend ACR Build and Push Script${NC}"
echo "====================================================="
echo -e "ACR Name: ${GREEN}${ACR_NAME}${NC}"
echo -e "Image Name: ${GREEN}${IMAGE_NAME}${NC}"
echo -e "Image Tag: ${GREEN}${IMAGE_TAG}${NC}"
echo -e "Platform: ${GREEN}${PLATFORM}${NC}"
echo ""

# Check if we're in the correct directory
if [ ! -f "pom.xml" ]; then
    echo -e "${RED}❌ Error: pom.xml not found. Please run this script from the backend-contract directory.${NC}"
    exit 1
fi

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Docker is not running. Please start Docker and try again.${NC}"
    exit 1
fi

# Check if Azure CLI is installed and logged in
if ! command -v az &> /dev/null; then
    echo -e "${RED}❌ Error: Azure CLI is not installed. Please install Azure CLI and try again.${NC}"
    exit 1
fi

if ! az account show > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Not logged in to Azure. Please run 'az login' and try again.${NC}"
    exit 1
fi

echo -e "${YELLOW}📦 Step 1: Building Maven project locally (to avoid SSL issues)...${NC}"
if ! mvn clean package -DskipTests -q; then
    echo -e "${RED}❌ Error: Maven build failed.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Maven build completed successfully.${NC}"

# Check if JAR file exists
JAR_FILE="target/contract-1.0.0.jar"
if [ ! -f "$JAR_FILE" ]; then
    echo -e "${RED}❌ Error: JAR file not found at $JAR_FILE${NC}"
    exit 1
fi

echo -e "${YELLOW}🐳 Step 2: Building Docker image...${NC}"
if ! docker build --platform "$PLATFORM" -t "$ACR_NAME.azurecr.io/$IMAGE_NAME:$IMAGE_TAG" .; then
    echo -e "${RED}❌ Error: Docker build failed.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker image built successfully.${NC}"

echo -e "${YELLOW}🔐 Step 3: Logging in to Azure Container Registry...${NC}"
if ! az acr login --name "$ACR_NAME"; then
    echo -e "${RED}❌ Error: ACR login failed.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ ACR login successful.${NC}"

echo -e "${YELLOW}⬆️  Step 4: Pushing image to ACR...${NC}"
if ! docker push "$ACR_NAME.azurecr.io/$IMAGE_NAME:$IMAGE_TAG"; then
    echo -e "${RED}❌ Error: Docker push failed.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Image pushed successfully to ACR.${NC}"

echo -e "${YELLOW}🧹 Step 5: Cleaning up local image...${NC}"
docker rmi "$ACR_NAME.azurecr.io/$IMAGE_NAME:$IMAGE_TAG" || true
echo -e "${GREEN}✅ Local image cleanup completed.${NC}"

echo ""
echo -e "${GREEN}🎉 Build and push completed successfully!${NC}"
echo "====================================================="
echo -e "Image URL: ${BLUE}$ACR_NAME.azurecr.io/$IMAGE_NAME:$IMAGE_TAG${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Create ACR secret: ./create-acr-secret.sh"
echo "2. Deploy to AKS: cd ../gitops/k8s/backend-contract && ./deploy-to-aks.sh"
echo ""

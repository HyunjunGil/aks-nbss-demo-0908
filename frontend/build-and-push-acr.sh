#!/bin/bash

# Frontend Build and Push to Azure Container Registry (ACR) Script
# This script builds the Vue.js Frontend Docker image and pushes it to ACR

set -e

# Configuration
ACR_NAME="acraz01sbox144"
ACR_LOGIN_SERVER="${ACR_NAME}.azurecr.io"
IMAGE_NAME="frontend"
IMAGE_TAG="latest"
FULL_IMAGE_NAME="${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if Docker is installed and running
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed or not in PATH"
        exit 1
    fi
    
    if ! docker info &> /dev/null; then
        log_error "Docker daemon is not running"
        exit 1
    fi
    
    # Check if Azure CLI is installed
    if ! command -v az &> /dev/null; then
        log_error "Azure CLI is not installed or not in PATH"
        log_info "Please install Azure CLI: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Check Azure authentication
check_azure_auth() {
    log_info "Checking Azure authentication..."
    
    if ! az account show &> /dev/null; then
        log_error "Not logged in to Azure"
        log_info "Please run: az login"
        exit 1
    fi
    
    CURRENT_SUBSCRIPTION=$(az account show --query name -o tsv)
    log_info "Current Azure subscription: ${CURRENT_SUBSCRIPTION}"
    
    log_success "Azure authentication check passed"
}

# Login to ACR
acr_login() {
    log_info "Logging in to Azure Container Registry..."
    
    if az acr login --name ${ACR_NAME}; then
        log_success "Successfully logged in to ACR: ${ACR_LOGIN_SERVER}"
    else
        log_error "Failed to login to ACR: ${ACR_NAME}"
        log_info "Please check if the ACR exists and you have access permissions"
        exit 1
    fi
}

# Clean up previous builds
cleanup_previous_builds() {
    log_info "Cleaning up previous builds..."
    
    # Remove existing image if it exists
    if docker images ${FULL_IMAGE_NAME} --format "table {{.Repository}}:{{.Tag}}" | grep -q ${FULL_IMAGE_NAME}; then
        log_info "Removing existing image: ${FULL_IMAGE_NAME}"
        docker rmi ${FULL_IMAGE_NAME} || true
    fi
    
    # Clean up dangling images
    DANGLING_IMAGES=$(docker images -f "dangling=true" -q)
    if [ ! -z "${DANGLING_IMAGES}" ]; then
        log_info "Removing dangling images..."
        docker rmi ${DANGLING_IMAGES} || true
    fi
    
    log_success "Cleanup completed"
}

# Build Docker image
build_image() {
    log_info "Building Docker image..."
    log_info "Image name: ${FULL_IMAGE_NAME}"
    log_info "Build context: ${SCRIPT_DIR}"
    
    cd "${SCRIPT_DIR}"
    
    # Build with platform specification for AKS compatibility
    log_info "Building for platform: linux/amd64 (AKS compatibility)"
    log_info "Note: Dockerfile uses existing nginx user (UID 101) from nginx:alpine base image"
    
    if docker build \
        --platform linux/amd64 \
        --tag ${FULL_IMAGE_NAME} \
        --file Dockerfile \
        --no-cache \
        --progress=plain \
        .; then
        log_success "Docker image built successfully"
    else
        log_error "Docker build failed"
        exit 1
    fi
    
    # Show image information
    log_info "Image information:"
    docker images ${FULL_IMAGE_NAME} --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}\t{{.CreatedSince}}"
}

# Test image locally
test_image() {
    log_info "Testing image locally..."
    
    # Run a quick test container
    CONTAINER_ID=$(docker run -d -p 8081:80 ${FULL_IMAGE_NAME})
    
    # Wait a moment for the container to start
    sleep 5
    
    # Test health endpoint
    if curl -f http://localhost:8081/health > /dev/null 2>&1; then
        log_success "Local image test passed"
    else
        log_warning "Local image health check failed, but continuing..."
    fi
    
    # Clean up test container
    docker stop ${CONTAINER_ID} > /dev/null 2>&1 || true
    docker rm ${CONTAINER_ID} > /dev/null 2>&1 || true
    
    log_info "Local test completed"
}

# Push image to ACR
push_image() {
    log_info "Pushing image to Azure Container Registry..."
    log_info "Pushing: ${FULL_IMAGE_NAME}"
    
    if docker push ${FULL_IMAGE_NAME}; then
        log_success "Image pushed successfully to ACR"
    else
        log_error "Failed to push image to ACR"
        exit 1
    fi
    
    # Verify the image in ACR
    log_info "Verifying image in ACR..."
    if az acr repository show --name ${ACR_NAME} --image ${IMAGE_NAME}:${IMAGE_TAG} > /dev/null 2>&1; then
        log_success "Image verified in ACR"
    else
        log_warning "Could not verify image in ACR, but push appeared successful"
    fi
}

# Show image information
show_image_info() {
    log_info "Image Information:"
    echo "===================="
    echo "Registry: ${ACR_LOGIN_SERVER}"
    echo "Image: ${IMAGE_NAME}"
    echo "Tag: ${IMAGE_TAG}"
    echo "Full Name: ${FULL_IMAGE_NAME}"
    echo ""
    echo "ACR Repository: az acr repository show --name ${ACR_NAME} --repository ${IMAGE_NAME}"
    echo "List Tags: az acr repository show-tags --name ${ACR_NAME} --repository ${IMAGE_NAME}"
    echo "===================="
}

# Show next steps
show_next_steps() {
    log_info "Next Steps:"
    echo "===================="
    echo "1. Create ACR secret in AKS:"
    echo "   ./create-acr-secret.sh"
    echo ""
    echo "2. Deploy to AKS:"
    echo "   cd ../gitops/k8s/frontend"
    echo "   ./deploy-to-aks.sh"
    echo ""
    echo "3. Verify deployment:"
    echo "   kubectl get pods -n mini-nbss -l app=frontend"
    echo "   kubectl get services -n mini-nbss -l app=frontend"
    echo ""
    echo "4. Access application:"
    echo "   http://mini-nbss.20.249.154.255.nip.io/"
    echo "===================="
}

# Main execution
main() {
    log_info "Starting Frontend Build and Push to ACR"
    log_info "ACR: ${ACR_LOGIN_SERVER}"
    log_info "Image: ${FULL_IMAGE_NAME}"
    
    check_prerequisites
    check_azure_auth
    acr_login
    cleanup_previous_builds
    build_image
    test_image
    push_image
    show_image_info
    show_next_steps
    
    log_success "Frontend build and push completed successfully!"
}

# Handle script interruption
trap 'log_error "Script interrupted"; exit 1' INT TERM

# Run main function
main "$@"

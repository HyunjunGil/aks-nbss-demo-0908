#!/bin/bash

# Frontend Deploy to AKS Script
# This script combines build, push, and deployment operations for the Vue.js Frontend

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GITOPS_DIR="${SCRIPT_DIR}/../gitops/k8s/frontend"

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
    
    # Check if required scripts exist
    if [ ! -f "${SCRIPT_DIR}/build-and-push-acr.sh" ]; then
        log_error "build-and-push-acr.sh not found"
        exit 1
    fi
    
    if [ ! -f "${SCRIPT_DIR}/create-acr-secret.sh" ]; then
        log_error "create-acr-secret.sh not found"
        exit 1
    fi
    
    if [ ! -f "${GITOPS_DIR}/deploy-to-aks.sh" ]; then
        log_error "GitOps deploy-to-aks.sh not found at ${GITOPS_DIR}"
        exit 1
    fi
    
    # Make scripts executable
    chmod +x "${SCRIPT_DIR}/build-and-push-acr.sh"
    chmod +x "${SCRIPT_DIR}/create-acr-secret.sh"
    chmod +x "${GITOPS_DIR}/deploy-to-aks.sh"
    
    log_success "Prerequisites check passed"
}

# Step 1: Build and push to ACR
build_and_push() {
    log_info "Step 1: Building and pushing image to ACR..."
    
    cd "${SCRIPT_DIR}"
    if ./build-and-push-acr.sh; then
        log_success "Build and push completed"
    else
        log_error "Build and push failed"
        exit 1
    fi
}

# Step 2: Create ACR secret
create_acr_secret() {
    log_info "Step 2: Creating ACR secret..."
    
    cd "${SCRIPT_DIR}"
    if ./create-acr-secret.sh; then
        log_success "ACR secret creation completed"
    else
        log_error "ACR secret creation failed"
        exit 1
    fi
}

# Step 3: Deploy to AKS using GitOps
deploy_to_aks() {
    log_info "Step 3: Deploying to AKS using GitOps..."
    
    cd "${GITOPS_DIR}"
    if ./deploy-to-aks.sh; then
        log_success "GitOps deployment completed"
    else
        log_error "GitOps deployment failed"
        exit 1
    fi
}

# Show final status
show_final_status() {
    log_info "Final Deployment Status:"
    echo "===================="
    echo "Application: frontend"
    echo "Namespace: mini-nbss"
    echo ""
    echo "Access URLs:"
    echo "  External: http://mini-nbss.20.249.154.255.nip.io/"
    echo "  Health: http://mini-nbss.20.249.154.255.nip.io/health"
    echo ""
    echo "Verification Commands:"
    echo "  kubectl get pods -n mini-nbss -l app=frontend"
    echo "  kubectl get services -n mini-nbss -l app=frontend"
    echo "  kubectl get ingress -n mini-nbss -l app=frontend"
    echo ""
    echo "Port Forward (for testing):"
    echo "  kubectl port-forward -n mini-nbss svc/frontend 8080:80"
    echo "  Then access: http://localhost:8080"
    echo "===================="
}

# Main execution
main() {
    log_info "Starting Complete Frontend Deployment to AKS"
    log_info "This will perform: Build → Push → Secret → Deploy"
    
    check_prerequisites
    build_and_push
    create_acr_secret
    deploy_to_aks
    show_final_status
    
    log_success "Complete frontend deployment completed successfully!"
    log_info "Your Vue.js application should now be accessible at: http://mini-nbss.20.249.154.255.nip.io/"
}

# Handle script interruption
trap 'log_error "Deployment interrupted"; exit 1' INT TERM

# Run main function
main "$@"

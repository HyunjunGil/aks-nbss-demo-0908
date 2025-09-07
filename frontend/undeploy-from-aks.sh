#!/bin/bash

# Frontend Undeploy from AKS Script
# This script removes the Vue.js Frontend application from AKS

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
    
    # Check if GitOps undeploy script exists
    if [ ! -f "${GITOPS_DIR}/undeploy-from-aks.sh" ]; then
        log_error "GitOps undeploy-from-aks.sh not found at ${GITOPS_DIR}"
        exit 1
    fi
    
    # Make script executable
    chmod +x "${GITOPS_DIR}/undeploy-from-aks.sh"
    
    log_success "Prerequisites check passed"
}

# Confirm undeployment
confirm_undeployment() {
    log_warning "This will remove the Frontend application from AKS"
    log_warning "Are you sure you want to continue?"
    
    read -p "Type 'yes' to confirm: " -r
    if [[ ! $REPLY == "yes" ]]; then
        log_info "Undeployment cancelled"
        exit 0
    fi
}

# Undeploy from AKS using GitOps
undeploy_from_aks() {
    log_info "Undeploying from AKS using GitOps..."
    
    cd "${GITOPS_DIR}"
    if ./undeploy-from-aks.sh; then
        log_success "GitOps undeployment completed"
    else
        log_error "GitOps undeployment failed"
        exit 1
    fi
}

# Show final status
show_final_status() {
    log_info "Undeployment Status:"
    echo "===================="
    echo "Application: frontend"
    echo "Namespace: mini-nbss"
    echo "Status: Removed from AKS"
    echo ""
    echo "Verification Commands:"
    echo "  kubectl get pods -n mini-nbss -l app=frontend"
    echo "  kubectl get services -n mini-nbss -l app=frontend"
    echo "  kubectl get ingress -n mini-nbss -l app=frontend"
    echo ""
    echo "Note: ACR image and secret are preserved"
    echo "===================="
}

# Main execution
main() {
    log_info "Starting Frontend Undeployment from AKS"
    
    check_prerequisites
    confirm_undeployment
    undeploy_from_aks
    show_final_status
    
    log_success "Frontend undeployment completed successfully!"
}

# Handle script interruption
trap 'log_error "Undeployment interrupted"; exit 1' INT TERM

# Run main function
main "$@"

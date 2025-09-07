#!/bin/bash

# Frontend GitOps Deployment Script for Azure AKS
# This script deploys the Vue.js Frontend application using GitOps methodology

set -e

# Configuration
NAMESPACE="mini-nbss"
APP_NAME="frontend"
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
    
    # Check if kubectl is installed
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed or not in PATH"
        exit 1
    fi
    
    # Check if kustomize is available (kubectl 1.14+ has built-in kustomize)
    if ! kubectl kustomize --help &> /dev/null; then
        log_error "kustomize is not available in kubectl"
        exit 1
    fi
    
    # Check if we can connect to the cluster
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Create namespace if it doesn't exist
create_namespace() {
    log_info "Ensuring namespace '${NAMESPACE}' exists..."
    
    if kubectl get namespace ${NAMESPACE} &> /dev/null; then
        log_info "Namespace '${NAMESPACE}' already exists"
    else
        log_info "Creating namespace '${NAMESPACE}'"
        kubectl create namespace ${NAMESPACE}
        log_success "Namespace '${NAMESPACE}' created"
    fi
}

# Check ACR secret
check_acr_secret() {
    log_info "Checking ACR secret..."
    
    if kubectl get secret acr-secret -n ${NAMESPACE} &> /dev/null; then
        log_success "ACR secret exists"
    else
        log_warning "ACR secret 'acr-secret' not found in namespace '${NAMESPACE}'"
        log_warning "Please run the create-acr-secret.sh script first"
        log_warning "Or create the secret manually with:"
        log_warning "kubectl create secret docker-registry acr-secret \\"
        log_warning "  --docker-server=acraz01sbox144.azurecr.io \\"
        log_warning "  --docker-username=<username> \\"
        log_warning "  --docker-password=<password> \\"
        log_warning "  --namespace=${NAMESPACE}"
        
        read -p "Do you want to continue without the ACR secret? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_error "Deployment aborted"
            exit 1
        fi
    fi
}

# Deploy using Kustomize
deploy_application() {
    log_info "Deploying ${APP_NAME} application..."
    
    cd "${SCRIPT_DIR}"
    
    # Validate kustomization
    log_info "Validating Kustomization..."
    if ! kubectl kustomize . > /dev/null; then
        log_error "Kustomization validation failed"
        exit 1
    fi
    
    # Apply the manifests
    log_info "Applying Kubernetes manifests..."
    kubectl apply -k .
    
    log_success "Manifests applied successfully"
}

# Wait for deployment to be ready
wait_for_deployment() {
    log_info "Waiting for deployment to be ready..."
    
    # Wait for deployment to be available
    if kubectl wait --for=condition=available --timeout=300s deployment/${APP_NAME} -n ${NAMESPACE}; then
        log_success "Deployment is ready"
    else
        log_error "Deployment failed to become ready within 5 minutes"
        log_info "Checking deployment status..."
        kubectl describe deployment ${APP_NAME} -n ${NAMESPACE}
        log_info "Checking pod logs..."
        kubectl logs -l app=${APP_NAME} -n ${NAMESPACE} --tail=50
        exit 1
    fi
}

# Verify deployment
verify_deployment() {
    log_info "Verifying deployment..."
    
    # Check pods
    log_info "Checking pods..."
    kubectl get pods -l app=${APP_NAME} -n ${NAMESPACE}
    
    # Check services
    log_info "Checking services..."
    kubectl get services -l app=${APP_NAME} -n ${NAMESPACE}
    
    # Check ingress
    log_info "Checking ingress..."
    kubectl get ingress -l app=${APP_NAME} -n ${NAMESPACE}
    
    # Test health endpoint
    log_info "Testing health endpoint..."
    POD_NAME=$(kubectl get pods -l app=${APP_NAME} -n ${NAMESPACE} -o jsonpath='{.items[0].metadata.name}')
    if kubectl exec -n ${NAMESPACE} ${POD_NAME} -- curl -f http://localhost/health > /dev/null 2>&1; then
        log_success "Health check passed"
    else
        log_warning "Health check failed"
    fi
    
    log_success "Deployment verification completed"
}

# Show access information
show_access_info() {
    log_info "Access Information:"
    echo "===================="
    echo "External URL: http://mini-nbss.20.249.154.255.nip.io/"
    echo "Health Check: http://mini-nbss.20.249.154.255.nip.io/health"
    echo ""
    echo "Internal Service: http://frontend.${NAMESPACE}.svc.cluster.local"
    echo "Health Check: http://frontend.${NAMESPACE}.svc.cluster.local/health"
    echo ""
    echo "Port Forward (for testing): kubectl port-forward -n ${NAMESPACE} svc/${APP_NAME} 8080:80"
    echo "Then access: http://localhost:8080"
    echo "===================="
}

# Show useful commands
show_useful_commands() {
    log_info "Useful Commands:"
    echo "===================="
    echo "# Check deployment status"
    echo "kubectl get deployment ${APP_NAME} -n ${NAMESPACE}"
    echo ""
    echo "# Check pods"
    echo "kubectl get pods -l app=${APP_NAME} -n ${NAMESPACE}"
    echo ""
    echo "# Check logs"
    echo "kubectl logs -l app=${APP_NAME} -n ${NAMESPACE} -f"
    echo ""
    echo "# Describe deployment"
    echo "kubectl describe deployment ${APP_NAME} -n ${NAMESPACE}"
    echo ""
    echo "# Scale deployment"
    echo "kubectl scale deployment ${APP_NAME} --replicas=2 -n ${NAMESPACE}"
    echo "===================="
}

# Main execution
main() {
    log_info "Starting Frontend GitOps Deployment"
    log_info "Namespace: ${NAMESPACE}"
    log_info "Application: ${APP_NAME}"
    
    check_prerequisites
    create_namespace
    check_acr_secret
    deploy_application
    wait_for_deployment
    verify_deployment
    show_access_info
    show_useful_commands
    
    log_success "Frontend deployment completed successfully!"
}

# Run main function
main "$@"

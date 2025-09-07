#!/bin/bash

# Create ACR Secret for AKS Script
# This script creates a Docker registry secret for accessing Azure Container Registry from AKS

set -e

# Configuration
ACR_NAME="acraz01sbox144"
ACR_LOGIN_SERVER="${ACR_NAME}.azurecr.io"
SECRET_NAME="acr-secret"
NAMESPACE="mini-nbss"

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
    
    # Check if Azure CLI is installed
    if ! command -v az &> /dev/null; then
        log_error "Azure CLI is not installed or not in PATH"
        exit 1
    fi
    
    # Check if we can connect to the cluster
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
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

# Check if ACR exists and is accessible
check_acr_access() {
    log_info "Checking ACR access..."
    
    if az acr show --name ${ACR_NAME} &> /dev/null; then
        log_success "ACR '${ACR_NAME}' is accessible"
    else
        log_error "Cannot access ACR '${ACR_NAME}'"
        log_info "Please check if the ACR exists and you have access permissions"
        exit 1
    fi
}

# Get ACR credentials
get_acr_credentials() {
    log_info "Getting ACR credentials..."
    
    # Enable admin user if not already enabled
    log_info "Ensuring ACR admin user is enabled..."
    az acr update --name ${ACR_NAME} --admin-enabled true
    
    # Get credentials
    ACR_USERNAME=$(az acr credential show --name ${ACR_NAME} --query username -o tsv)
    ACR_PASSWORD=$(az acr credential show --name ${ACR_NAME} --query passwords[0].value -o tsv)
    
    if [ -z "${ACR_USERNAME}" ] || [ -z "${ACR_PASSWORD}" ]; then
        log_error "Failed to get ACR credentials"
        exit 1
    fi
    
    log_success "ACR credentials retrieved"
    log_info "Username: ${ACR_USERNAME}"
}

# Delete existing secret if it exists
delete_existing_secret() {
    log_info "Checking for existing secret..."
    
    if kubectl get secret ${SECRET_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_warning "Secret '${SECRET_NAME}' already exists in namespace '${NAMESPACE}'"
        log_info "Deleting existing secret..."
        kubectl delete secret ${SECRET_NAME} -n ${NAMESPACE}
        log_success "Existing secret deleted"
    else
        log_info "No existing secret found"
    fi
}

# Create Docker registry secret
create_secret() {
    log_info "Creating Docker registry secret..."
    
    kubectl create secret docker-registry ${SECRET_NAME} \
        --docker-server=${ACR_LOGIN_SERVER} \
        --docker-username=${ACR_USERNAME} \
        --docker-password=${ACR_PASSWORD} \
        --namespace=${NAMESPACE}
    
    if [ $? -eq 0 ]; then
        log_success "Secret '${SECRET_NAME}' created successfully"
    else
        log_error "Failed to create secret"
        exit 1
    fi
}

# Verify secret
verify_secret() {
    log_info "Verifying secret..."
    
    # Check if secret exists
    if kubectl get secret ${SECRET_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_success "Secret exists"
    else
        log_error "Secret verification failed"
        exit 1
    fi
    
    # Show secret information
    log_info "Secret information:"
    kubectl describe secret ${SECRET_NAME} -n ${NAMESPACE}
}

# Test secret with a test pod (optional)
test_secret() {
    log_info "Testing secret with a test pod..."
    
    # Create a test pod manifest
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: acr-test-pod
  namespace: ${NAMESPACE}
spec:
  containers:
  - name: test
    image: ${ACR_LOGIN_SERVER}/frontend:latest
    command: ["sleep", "30"]
  imagePullSecrets:
  - name: ${SECRET_NAME}
  restartPolicy: Never
EOF

    # Wait for pod to start or fail
    sleep 10
    
    # Check pod status
    POD_STATUS=$(kubectl get pod acr-test-pod -n ${NAMESPACE} -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")
    
    if [ "${POD_STATUS}" = "Running" ] || [ "${POD_STATUS}" = "Succeeded" ]; then
        log_success "ACR secret test passed - pod can pull images"
    elif [ "${POD_STATUS}" = "Pending" ]; then
        log_warning "ACR secret test pending - check if image exists in registry"
        kubectl describe pod acr-test-pod -n ${NAMESPACE}
    else
        log_warning "ACR secret test failed or image not found"
        kubectl describe pod acr-test-pod -n ${NAMESPACE}
    fi
    
    # Clean up test pod
    kubectl delete pod acr-test-pod -n ${NAMESPACE} --ignore-not-found=true
    
    log_info "ACR secret test completed"
}

# Show secret information
show_secret_info() {
    log_info "Secret Information:"
    echo "===================="
    echo "Secret Name: ${SECRET_NAME}"
    echo "Namespace: ${NAMESPACE}"
    echo "Registry: ${ACR_LOGIN_SERVER}"
    echo "Username: ${ACR_USERNAME}"
    echo ""
    echo "Usage in Deployment:"
    echo "  imagePullSecrets:"
    echo "  - name: ${SECRET_NAME}"
    echo ""
    echo "Verify Secret:"
    echo "  kubectl get secret ${SECRET_NAME} -n ${NAMESPACE}"
    echo "  kubectl describe secret ${SECRET_NAME} -n ${NAMESPACE}"
    echo "===================="
}

# Show useful commands
show_useful_commands() {
    log_info "Useful Commands:"
    echo "===================="
    echo "# View secret"
    echo "kubectl get secret ${SECRET_NAME} -n ${NAMESPACE}"
    echo ""
    echo "# Describe secret"
    echo "kubectl describe secret ${SECRET_NAME} -n ${NAMESPACE}"
    echo ""
    echo "# Delete secret (if needed)"
    echo "kubectl delete secret ${SECRET_NAME} -n ${NAMESPACE}"
    echo ""
    echo "# Test image pull"
    echo "kubectl run test-pod --image=${ACR_LOGIN_SERVER}/frontend:latest --overrides='{\"spec\":{\"imagePullSecrets\":[{\"name\":\"${SECRET_NAME}\"}]}}' -n ${NAMESPACE}"
    echo "===================="
}

# Main execution
main() {
    log_info "Starting ACR Secret Creation"
    log_info "ACR: ${ACR_LOGIN_SERVER}"
    log_info "Secret: ${SECRET_NAME}"
    log_info "Namespace: ${NAMESPACE}"
    
    check_prerequisites
    check_azure_auth
    create_namespace
    check_acr_access
    get_acr_credentials
    delete_existing_secret
    create_secret
    verify_secret
    test_secret
    show_secret_info
    show_useful_commands
    
    log_success "ACR secret creation completed successfully!"
}

# Handle script interruption
trap 'log_error "Script interrupted"; exit 1' INT TERM

# Run main function
main "$@"

#!/bin/bash

# Product Backend GitOps Deployment Script
# Deploy Product Backend microservice to Azure AKS using GitOps methodology

set -euo pipefail

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="backend-product"
NAMESPACE="mini-nbss"
IMAGE_NAME="acraz01sbox144.azurecr.io/backend-product:latest"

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

# Function to check if command exists
check_command() {
    if ! command -v "$1" &> /dev/null; then
        log_error "Command '$1' is not installed or not in PATH"
        exit 1
    fi
}

# Function to check kubectl context
check_kubectl_context() {
    local current_context
    current_context=$(kubectl config current-context 2>/dev/null || echo "none")
    
    if [[ "$current_context" == "none" ]]; then
        log_error "No kubectl context set. Please configure kubectl to connect to your AKS cluster."
        exit 1
    fi
    
    log_info "Current kubectl context: $current_context"
}

# Function to wait for deployment rollout
wait_for_rollout() {
    local deployment_name="$1"
    local namespace="$2"
    local timeout="${3:-300}"
    
    log_info "Waiting for deployment $deployment_name to be ready (timeout: ${timeout}s)..."
    
    if kubectl rollout status deployment/"$deployment_name" -n "$namespace" --timeout="${timeout}s"; then
        log_success "Deployment $deployment_name is ready"
    else
        log_error "Deployment $deployment_name failed to become ready within ${timeout}s"
        return 1
    fi
}

# Function to check pod health
check_pod_health() {
    local namespace="$1"
    local app_label="$2"
    
    log_info "Checking pod health for app=$app_label in namespace $namespace..."
    
    # Get pod status
    local pod_status
    pod_status=$(kubectl get pods -n "$namespace" -l "app=$app_label" -o jsonpath='{.items[0].status.phase}' 2>/dev/null || echo "NotFound")
    
    if [[ "$pod_status" == "Running" ]]; then
        log_success "Pod is running"
        
        # Check readiness
        local ready_status
        ready_status=$(kubectl get pods -n "$namespace" -l "app=$app_label" -o jsonpath='{.items[0].status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "Unknown")
        
        if [[ "$ready_status" == "True" ]]; then
            log_success "Pod is ready"
        else
            log_warning "Pod is running but not ready yet"
        fi
    else
        log_warning "Pod status: $pod_status"
    fi
}

# Function to test health endpoints
test_health_endpoints() {
    local namespace="$1"
    local service_name="$2"
    local port="$3"
    
    log_info "Testing health endpoints..."
    
    # Port forward in background
    kubectl port-forward -n "$namespace" "svc/$service_name" "$port:$port" &
    local pf_pid=$!
    
    # Wait for port forward to establish
    sleep 5
    
    # Test liveness endpoint
    if curl -f "http://localhost:$port/product/actuator/health/liveness" &>/dev/null; then
        log_success "Liveness endpoint is healthy"
    else
        log_warning "Liveness endpoint is not responding"
    fi
    
    # Test readiness endpoint
    if curl -f "http://localhost:$port/product/actuator/health/readiness" &>/dev/null; then
        log_success "Readiness endpoint is healthy"
    else
        log_warning "Readiness endpoint is not responding"
    fi
    
    # Clean up port forward
    kill $pf_pid 2>/dev/null || true
    wait $pf_pid 2>/dev/null || true
}

# Main deployment function
deploy_backend_product() {
    log_info "Starting GitOps deployment of $SERVICE_NAME..."
    
    # Change to script directory
    cd "$SCRIPT_DIR"
    
    # Apply manifests using Kustomize
    log_info "Applying Kubernetes manifests using Kustomize..."
    if kubectl apply -k .; then
        log_success "Manifests applied successfully"
    else
        log_error "Failed to apply manifests"
        exit 1
    fi
    
    # Wait for deployment to be ready
    if wait_for_rollout "$SERVICE_NAME" "$NAMESPACE" 300; then
        log_success "Deployment rollout completed"
    else
        log_error "Deployment rollout failed"
        
        # Show pod logs for debugging
        log_info "Showing pod logs for debugging..."
        kubectl logs -n "$NAMESPACE" -l "app=$SERVICE_NAME" --tail=50 || true
        exit 1
    fi
    
    # Check pod health
    check_pod_health "$NAMESPACE" "$SERVICE_NAME"
    
    # Test health endpoints (optional, comment out if not needed)
    # test_health_endpoints "$NAMESPACE" "$SERVICE_NAME" 8082
    
    # Show deployment status
    log_info "Deployment status:"
    kubectl get deployment "$SERVICE_NAME" -n "$NAMESPACE"
    
    log_info "Pod status:"
    kubectl get pods -n "$NAMESPACE" -l "app=$SERVICE_NAME"
    
    log_info "Service status:"
    kubectl get service "$SERVICE_NAME" -n "$NAMESPACE"
    
    log_success "GitOps deployment of $SERVICE_NAME completed successfully!"
    
    # Show useful commands
    echo
    log_info "Useful commands:"
    echo "  Check logs: kubectl logs -n $NAMESPACE -l app=$SERVICE_NAME -f"
    echo "  Port forward: kubectl port-forward -n $NAMESPACE svc/$SERVICE_NAME 8082:8082"
    echo "  Health check: curl http://localhost:8082/product/actuator/health"
    echo "  Swagger UI: http://localhost:8082/product/swagger-ui.html"
}

# Main script execution
main() {
    log_info "Product Backend GitOps Deployment Script"
    log_info "========================================"
    
    # Check prerequisites
    log_info "Checking prerequisites..."
    check_command "kubectl"
    check_command "curl"
    check_kubectl_context
    
    # Confirm deployment
    echo
    read -p "Deploy $SERVICE_NAME to $NAMESPACE namespace? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        deploy_backend_product
    else
        log_info "Deployment cancelled by user"
        exit 0
    fi
}

# Execute main function
main "$@"

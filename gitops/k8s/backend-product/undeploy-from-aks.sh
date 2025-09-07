#!/bin/bash

# Product Backend GitOps Cleanup Script
# Remove Product Backend microservice from Azure AKS

set -euo pipefail

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="backend-product"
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

# Function to check if resources exist
check_resources_exist() {
    local namespace="$1"
    local service_name="$2"
    
    # Check if deployment exists
    if kubectl get deployment "$service_name" -n "$namespace" &>/dev/null; then
        return 0
    else
        return 1
    fi
}

# Function to wait for resource deletion
wait_for_deletion() {
    local resource_type="$1"
    local resource_name="$2"
    local namespace="$3"
    local timeout="${4:-60}"
    
    log_info "Waiting for $resource_type/$resource_name to be deleted (timeout: ${timeout}s)..."
    
    local count=0
    while kubectl get "$resource_type" "$resource_name" -n "$namespace" &>/dev/null; do
        if [ $count -ge $timeout ]; then
            log_warning "$resource_type/$resource_name deletion timed out after ${timeout}s"
            return 1
        fi
        
        sleep 1
        ((count++))
    done
    
    log_success "$resource_type/$resource_name deleted successfully"
    return 0
}

# Function to force delete stuck resources
force_delete_resources() {
    local namespace="$1"
    local service_name="$2"
    
    log_warning "Attempting to force delete stuck resources..."
    
    # Force delete deployment
    kubectl delete deployment "$service_name" -n "$namespace" --force --grace-period=0 2>/dev/null || true
    
    # Force delete pods
    kubectl delete pods -n "$namespace" -l "app=$service_name" --force --grace-period=0 2>/dev/null || true
}

# Main cleanup function
undeploy_backend_product() {
    log_info "Starting cleanup of $SERVICE_NAME..."
    
    # Change to script directory
    cd "$SCRIPT_DIR"
    
    # Check if resources exist
    if ! check_resources_exist "$NAMESPACE" "$SERVICE_NAME"; then
        log_info "$SERVICE_NAME resources not found in namespace $NAMESPACE"
        log_success "Nothing to clean up"
        return 0
    fi
    
    # Show current resources before deletion
    log_info "Current resources to be deleted:"
    kubectl get all -n "$NAMESPACE" -l "app=$SERVICE_NAME" 2>/dev/null || true
    
    # Delete using Kustomize
    log_info "Deleting Kubernetes resources using Kustomize..."
    if kubectl delete -k . --timeout=60s; then
        log_success "Resources deleted successfully using Kustomize"
    else
        log_warning "Kustomize deletion failed or timed out, trying individual resource deletion..."
        
        # Try deleting individual resources
        log_info "Deleting individual resources..."
        
        # Delete in reverse dependency order
        kubectl delete service "$SERVICE_NAME" -n "$NAMESPACE" --timeout=30s 2>/dev/null || true
        kubectl delete deployment "$SERVICE_NAME" -n "$NAMESPACE" --timeout=60s 2>/dev/null || true
        kubectl delete configmap "${SERVICE_NAME}-config" -n "$NAMESPACE" --timeout=30s 2>/dev/null || true
        kubectl delete secret "${SERVICE_NAME}-secret" -n "$NAMESPACE" --timeout=30s 2>/dev/null || true
        kubectl delete serviceaccount "$SERVICE_NAME" -n "$NAMESPACE" --timeout=30s 2>/dev/null || true
        
        # Wait for deployment deletion
        if ! wait_for_deletion "deployment" "$SERVICE_NAME" "$NAMESPACE" 60; then
            force_delete_resources "$NAMESPACE" "$SERVICE_NAME"
        fi
    fi
    
    # Verify cleanup
    log_info "Verifying cleanup..."
    local remaining_resources
    remaining_resources=$(kubectl get all -n "$NAMESPACE" -l "app=$SERVICE_NAME" 2>/dev/null | grep -v "No resources found" | wc -l || echo "0")
    
    if [ "$remaining_resources" -eq 0 ]; then
        log_success "All $SERVICE_NAME resources have been cleaned up successfully"
    else
        log_warning "Some resources may still exist:"
        kubectl get all -n "$NAMESPACE" -l "app=$SERVICE_NAME" 2>/dev/null || true
    fi
    
    # Show remaining resources in namespace (for reference)
    log_info "Remaining resources in namespace $NAMESPACE:"
    kubectl get all -n "$NAMESPACE" 2>/dev/null || log_info "No resources found in namespace"
    
    log_success "Cleanup of $SERVICE_NAME completed!"
}

# Main script execution
main() {
    log_info "Product Backend GitOps Cleanup Script"
    log_info "====================================="
    
    # Check prerequisites
    log_info "Checking prerequisites..."
    check_command "kubectl"
    check_kubectl_context
    
    # Confirm cleanup
    echo
    log_warning "This will delete all $SERVICE_NAME resources from $NAMESPACE namespace"
    read -p "Are you sure you want to proceed? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        undeploy_backend_product
    else
        log_info "Cleanup cancelled by user"
        exit 0
    fi
}

# Execute main function
main "$@"

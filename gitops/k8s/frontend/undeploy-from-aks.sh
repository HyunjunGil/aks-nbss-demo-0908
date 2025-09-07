#!/bin/bash

# Frontend GitOps Undeployment Script for Azure AKS
# This script removes the Vue.js Frontend application from AKS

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
    
    # Check if we can connect to the cluster
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Confirm undeployment
confirm_undeployment() {
    log_warning "This will remove the ${APP_NAME} application from namespace '${NAMESPACE}'"
    log_warning "Are you sure you want to continue?"
    
    read -p "Type 'yes' to confirm: " -r
    if [[ ! $REPLY == "yes" ]]; then
        log_info "Undeployment cancelled"
        exit 0
    fi
}

# Check if resources exist
check_resources() {
    log_info "Checking existing resources..."
    
    # Check if namespace exists
    if ! kubectl get namespace ${NAMESPACE} &> /dev/null; then
        log_warning "Namespace '${NAMESPACE}' does not exist"
        exit 0
    fi
    
    # Check if deployment exists
    if ! kubectl get deployment ${APP_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_warning "Deployment '${APP_NAME}' does not exist in namespace '${NAMESPACE}'"
    else
        log_info "Found deployment '${APP_NAME}'"
    fi
    
    # Check if service exists
    if ! kubectl get service ${APP_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_warning "Service '${APP_NAME}' does not exist in namespace '${NAMESPACE}'"
    else
        log_info "Found service '${APP_NAME}'"
    fi
    
    # Check if ingress exists
    if ! kubectl get ingress ${APP_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_warning "Ingress '${APP_NAME}' does not exist in namespace '${NAMESPACE}'"
    else
        log_info "Found ingress '${APP_NAME}'"
    fi
}

# Remove application resources
remove_application() {
    log_info "Removing ${APP_NAME} application resources..."
    
    cd "${SCRIPT_DIR}"
    
    # Delete using Kustomize
    if kubectl kustomize . > /dev/null 2>&1; then
        log_info "Removing resources using Kustomize..."
        kubectl delete -k . --ignore-not-found=true
    else
        log_warning "Kustomize failed, removing resources individually..."
        
        # Remove individual resources
        kubectl delete ingress ${APP_NAME} -n ${NAMESPACE} --ignore-not-found=true
        kubectl delete service ${APP_NAME} -n ${NAMESPACE} --ignore-not-found=true
        kubectl delete deployment ${APP_NAME} -n ${NAMESPACE} --ignore-not-found=true
        kubectl delete configmap frontend-config -n ${NAMESPACE} --ignore-not-found=true
        kubectl delete serviceaccount ${APP_NAME} -n ${NAMESPACE} --ignore-not-found=true
    fi
    
    log_success "Application resources removed"
}

# Wait for resources to be deleted
wait_for_cleanup() {
    log_info "Waiting for resources to be cleaned up..."
    
    # Wait for pods to terminate
    log_info "Waiting for pods to terminate..."
    kubectl wait --for=delete pods -l app=${APP_NAME} -n ${NAMESPACE} --timeout=60s || true
    
    # Check if any resources remain
    REMAINING_PODS=$(kubectl get pods -l app=${APP_NAME} -n ${NAMESPACE} --no-headers 2>/dev/null | wc -l)
    if [ ${REMAINING_PODS} -gt 0 ]; then
        log_warning "Some pods are still terminating..."
        kubectl get pods -l app=${APP_NAME} -n ${NAMESPACE}
    else
        log_success "All pods terminated"
    fi
}

# Check for other resources in namespace
check_namespace_cleanup() {
    log_info "Checking if namespace can be cleaned up..."
    
    # Count remaining resources in namespace
    REMAINING_DEPLOYMENTS=$(kubectl get deployments -n ${NAMESPACE} --no-headers 2>/dev/null | wc -l)
    REMAINING_SERVICES=$(kubectl get services -n ${NAMESPACE} --no-headers 2>/dev/null | grep -v kubernetes | wc -l)
    REMAINING_PODS=$(kubectl get pods -n ${NAMESPACE} --no-headers 2>/dev/null | wc -l)
    
    if [ ${REMAINING_DEPLOYMENTS} -eq 0 ] && [ ${REMAINING_SERVICES} -eq 0 ] && [ ${REMAINING_PODS} -eq 0 ]; then
        log_info "Namespace '${NAMESPACE}' appears to be empty"
        log_warning "Do you want to delete the namespace '${NAMESPACE}'?"
        
        read -p "Type 'yes' to delete namespace: " -r
        if [[ $REPLY == "yes" ]]; then
            kubectl delete namespace ${NAMESPACE}
            log_success "Namespace '${NAMESPACE}' deleted"
        else
            log_info "Namespace '${NAMESPACE}' preserved"
        fi
    else
        log_info "Namespace '${NAMESPACE}' contains other resources:"
        log_info "  Deployments: ${REMAINING_DEPLOYMENTS}"
        log_info "  Services: ${REMAINING_SERVICES}"
        log_info "  Pods: ${REMAINING_PODS}"
        log_info "Namespace will be preserved"
    fi
}

# Verify cleanup
verify_cleanup() {
    log_info "Verifying cleanup..."
    
    # Check if deployment is gone
    if kubectl get deployment ${APP_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_warning "Deployment '${APP_NAME}' still exists"
    else
        log_success "Deployment '${APP_NAME}' removed"
    fi
    
    # Check if service is gone
    if kubectl get service ${APP_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_warning "Service '${APP_NAME}' still exists"
    else
        log_success "Service '${APP_NAME}' removed"
    fi
    
    # Check if ingress is gone
    if kubectl get ingress ${APP_NAME} -n ${NAMESPACE} &> /dev/null; then
        log_warning "Ingress '${APP_NAME}' still exists"
    else
        log_success "Ingress '${APP_NAME}' removed"
    fi
    
    # Check if pods are gone
    REMAINING_PODS=$(kubectl get pods -l app=${APP_NAME} -n ${NAMESPACE} --no-headers 2>/dev/null | wc -l)
    if [ ${REMAINING_PODS} -gt 0 ]; then
        log_warning "Some pods are still present:"
        kubectl get pods -l app=${APP_NAME} -n ${NAMESPACE}
    else
        log_success "All pods removed"
    fi
    
    log_success "Cleanup verification completed"
}

# Show cleanup summary
show_cleanup_summary() {
    log_info "Cleanup Summary:"
    echo "===================="
    echo "Application: ${APP_NAME}"
    echo "Namespace: ${NAMESPACE}"
    echo "Status: Removed"
    echo ""
    echo "Removed resources:"
    echo "  - Deployment: ${APP_NAME}"
    echo "  - Service: ${APP_NAME}"
    echo "  - Ingress: ${APP_NAME}"
    echo "  - ConfigMap: frontend-config"
    echo "  - ServiceAccount: ${APP_NAME}"
    echo "===================="
}

# Main execution
main() {
    log_info "Starting Frontend GitOps Undeployment"
    log_info "Namespace: ${NAMESPACE}"
    log_info "Application: ${APP_NAME}"
    
    check_prerequisites
    confirm_undeployment
    check_resources
    remove_application
    wait_for_cleanup
    verify_cleanup
    check_namespace_cleanup
    show_cleanup_summary
    
    log_success "Frontend undeployment completed successfully!"
}

# Run main function
main "$@"

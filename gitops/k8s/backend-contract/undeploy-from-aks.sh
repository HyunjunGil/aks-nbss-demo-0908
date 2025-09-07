#!/bin/bash

# Contract Backend GitOps Undeployment Script
# Purpose: Remove Contract Backend microservice from Azure AKS using GitOps methodology
# Author: Generated for mini-nbss project
# Version: 1.0.0

set -euo pipefail

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="mini-nbss"
SERVICE_NAME="backend-contract"
DEPLOYMENT_NAME="backend-contract"
KUSTOMIZE_DIR="."
TIMEOUT="300s"

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if kubectl is available and connected
check_kubectl() {
    print_status "Checking kubectl connectivity..."
    if ! kubectl cluster-info >/dev/null 2>&1; then
        print_error "kubectl is not connected to a Kubernetes cluster"
        print_error "Please ensure you are connected to the Azure AKS cluster"
        exit 1
    fi
    print_success "kubectl is connected to Kubernetes cluster"
}

# Function to check if deployment exists
check_deployment_exists() {
    print_status "Checking if Contract Backend deployment exists..."
    if kubectl get deployment "$DEPLOYMENT_NAME" -n "$NAMESPACE" >/dev/null 2>&1; then
        print_success "Contract Backend deployment found"
        return 0
    else
        print_warning "Contract Backend deployment not found in namespace '$NAMESPACE'"
        return 1
    fi
}

# Function to display current status before deletion
display_current_status() {
    print_status "=== Current Contract Backend Status ==="
    echo
    
    print_status "Pods:"
    kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" -o wide 2>/dev/null || echo "No pods found"
    echo
    
    print_status "Services:"
    kubectl get service "$SERVICE_NAME" -n "$NAMESPACE" -o wide 2>/dev/null || echo "No service found"
    echo
    
    print_status "Deployments:"
    kubectl get deployment "$DEPLOYMENT_NAME" -n "$NAMESPACE" -o wide 2>/dev/null || echo "No deployment found"
    echo
    
    print_status "ConfigMaps:"
    kubectl get configmap -n "$NAMESPACE" -l app="$SERVICE_NAME" 2>/dev/null || echo "No configmaps found"
    echo
    
    print_status "Secrets:"
    kubectl get secret -n "$NAMESPACE" -l app="$SERVICE_NAME" 2>/dev/null || echo "No secrets found"
    echo
}

# Function to gracefully scale down deployment
scale_down_deployment() {
    if kubectl get deployment "$DEPLOYMENT_NAME" -n "$NAMESPACE" >/dev/null 2>&1; then
        print_status "Scaling down deployment to 0 replicas..."
        kubectl scale deployment "$DEPLOYMENT_NAME" -n "$NAMESPACE" --replicas=0
        
        print_status "Waiting for pods to terminate..."
        kubectl wait --for=delete pods -n "$NAMESPACE" -l app="$SERVICE_NAME" --timeout="$TIMEOUT" || true
        print_success "Deployment scaled down successfully"
    else
        print_warning "Deployment '$DEPLOYMENT_NAME' not found, skipping scale down"
    fi
}

# Function to delete using kustomize
delete_resources() {
    print_status "Deleting Contract Backend resources using Kustomize..."
    
    if [ -f "kustomization.yaml" ]; then
        # Delete the kustomization
        kubectl delete -k "$KUSTOMIZE_DIR" --ignore-not-found=true
        print_success "Kustomization resources deleted"
    else
        print_warning "kustomization.yaml not found, attempting manual cleanup"
        manual_cleanup
    fi
}

# Function to manually cleanup resources if kustomization fails
manual_cleanup() {
    print_status "Performing manual cleanup..."
    
    # Delete deployment
    kubectl delete deployment "$DEPLOYMENT_NAME" -n "$NAMESPACE" --ignore-not-found=true
    
    # Delete service
    kubectl delete service "$SERVICE_NAME" -n "$NAMESPACE" --ignore-not-found=true
    
    # Delete configmap
    kubectl delete configmap backend-contract-config -n "$NAMESPACE" --ignore-not-found=true
    
    # Delete secret
    kubectl delete secret backend-contract-secret -n "$NAMESPACE" --ignore-not-found=true
    
    # Delete service account
    kubectl delete serviceaccount backend-contract -n "$NAMESPACE" --ignore-not-found=true
    
    print_success "Manual cleanup completed"
}

# Function to verify deletion
verify_deletion() {
    print_status "Verifying resource deletion..."
    
    # Check if any resources still exist
    local remaining_resources=false
    
    if kubectl get deployment "$DEPLOYMENT_NAME" -n "$NAMESPACE" >/dev/null 2>&1; then
        print_warning "Deployment '$DEPLOYMENT_NAME' still exists"
        remaining_resources=true
    fi
    
    if kubectl get service "$SERVICE_NAME" -n "$NAMESPACE" >/dev/null 2>&1; then
        print_warning "Service '$SERVICE_NAME' still exists"
        remaining_resources=true
    fi
    
    if kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" --no-headers 2>/dev/null | grep -q .; then
        print_warning "Some pods are still running"
        kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME"
        remaining_resources=true
    fi
    
    if [ "$remaining_resources" = true ]; then
        print_warning "Some resources may still be terminating"
        print_status "You can check the status with:"
        print_status "kubectl get all -n $NAMESPACE -l app=$SERVICE_NAME"
    else
        print_success "All Contract Backend resources have been successfully deleted"
    fi
}

# Function to clean up persistent volumes (if any)
cleanup_persistent_resources() {
    print_status "Checking for persistent resources..."
    
    # Check for any persistent volume claims
    if kubectl get pvc -n "$NAMESPACE" -l app="$SERVICE_NAME" --no-headers 2>/dev/null | grep -q .; then
        print_warning "Found persistent volume claims:"
        kubectl get pvc -n "$NAMESPACE" -l app="$SERVICE_NAME"
        read -p "Do you want to delete these PVCs? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            kubectl delete pvc -n "$NAMESPACE" -l app="$SERVICE_NAME"
            print_success "Persistent volume claims deleted"
        fi
    else
        print_success "No persistent volume claims found"
    fi
}

# Function to offer namespace cleanup
offer_namespace_cleanup() {
    # Check if namespace has other resources
    local other_resources=$(kubectl get all -n "$NAMESPACE" --no-headers 2>/dev/null | grep -v "service/kubernetes" | wc -l)
    
    if [ "$other_resources" -eq 0 ]; then
        print_status "Namespace '$NAMESPACE' appears to be empty"
        read -p "Do you want to delete the namespace '$NAMESPACE'? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            kubectl delete namespace "$NAMESPACE"
            print_success "Namespace '$NAMESPACE' deleted"
        fi
    else
        print_status "Namespace '$NAMESPACE' contains other resources, keeping it"
    fi
}

# Function to display final status
display_final_status() {
    echo
    print_success "=== Contract Backend Undeployment Summary ==="
    echo
    
    print_status "Checking remaining resources in namespace '$NAMESPACE':"
    kubectl get all -n "$NAMESPACE" -l app="$SERVICE_NAME" 2>/dev/null || print_success "No Contract Backend resources found"
    echo
    
    print_status "=== Useful Commands for Verification ==="
    echo "Check all resources: kubectl get all -n $NAMESPACE -l app=$SERVICE_NAME"
    echo "Check events:       kubectl get events -n $NAMESPACE --field-selector involvedObject.name=$SERVICE_NAME"
    echo "List namespaces:    kubectl get namespaces"
    echo
}

# Main undeployment function
main() {
    echo
    print_status "=== Contract Backend GitOps Undeployment ==="
    print_status "Removing from Azure AKS cluster..."
    echo
    
    # Confirmation prompt
    print_warning "This will delete the Contract Backend service and all its resources"
    read -p "Are you sure you want to continue? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_status "Undeployment cancelled"
        exit 0
    fi
    
    # Run all checks and undeployment steps
    check_kubectl
    
    if check_deployment_exists; then
        display_current_status
        scale_down_deployment
        delete_resources
        verify_deletion
        cleanup_persistent_resources
        offer_namespace_cleanup
        display_final_status
        
        echo
        print_success "=== Contract Backend Undeployment Completed Successfully ==="
    else
        print_success "Contract Backend is not deployed, nothing to undeploy"
    fi
    echo
}

# Handle script termination
cleanup() {
    print_warning "Undeployment interrupted"
    exit 1
}

trap cleanup SIGINT SIGTERM

# Run main function
main "$@"

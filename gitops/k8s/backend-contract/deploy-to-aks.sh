#!/bin/bash

# Contract Backend GitOps Deployment Script
# Purpose: Deploy Contract Backend microservice to Azure AKS using GitOps methodology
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
TIMEOUT="600s"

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

# Function to check if required tools are installed
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed"
        exit 1
    fi
    
    # Check kustomize (kubectl has built-in kustomize)
    if ! kubectl kustomize --help &> /dev/null; then
        print_error "kustomize is not available in kubectl"
        exit 1
    fi
    
    print_success "All prerequisites are available"
}

# Function to create namespace if it doesn't exist
ensure_namespace() {
    print_status "Ensuring namespace '$NAMESPACE' exists..."
    if kubectl get namespace "$NAMESPACE" >/dev/null 2>&1; then
        print_success "Namespace '$NAMESPACE' already exists"
    else
        print_status "Creating namespace '$NAMESPACE'..."
        kubectl create namespace "$NAMESPACE"
        print_success "Namespace '$NAMESPACE' created"
    fi
}

# Function to check if ACR secret exists
check_acr_secret() {
    print_status "Checking for ACR secret..."
    if kubectl get secret acr-secret -n "$NAMESPACE" >/dev/null 2>&1; then
        print_success "ACR secret 'acr-secret' exists"
    else
        print_warning "ACR secret 'acr-secret' not found"
        print_warning "Please run the create-acr-secret.sh script from backend-contract directory"
        print_warning "Or create the secret manually:"
        print_warning "kubectl create secret docker-registry acr-secret \\"
        print_warning "  --docker-server=acraz01sbox144.azurecr.io \\"
        print_warning "  --docker-username=\$ACR_USERNAME \\"
        print_warning "  --docker-password=\$ACR_PASSWORD \\"
        print_warning "  --namespace=$NAMESPACE"
        read -p "Do you want to continue without ACR secret? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_error "Deployment cancelled"
            exit 1
        fi
    fi
}

# Function to validate kustomization
validate_kustomization() {
    print_status "Validating Kustomization configuration..."
    if [ ! -f "kustomization.yaml" ]; then
        print_error "kustomization.yaml not found in current directory"
        exit 1
    fi
    
    # Test kustomization build
    if ! kubectl kustomize . > /dev/null; then
        print_error "Kustomization validation failed"
        exit 1
    fi
    
    print_success "Kustomization configuration is valid"
}

# Function to check external dependencies
check_dependencies() {
    print_status "Checking external dependencies..."
    
    # Check PostgreSQL service
    print_status "Checking PostgreSQL service availability..."
    if kubectl get service postgresql -n mini-nbss-postgresql >/dev/null 2>&1; then
        print_success "PostgreSQL service is available"
    else
        print_warning "PostgreSQL service not found in mini-nbss-postgresql namespace"
        print_warning "Contract service will fail to start without PostgreSQL"
    fi
    
    # Check Kafka service
    print_status "Checking Kafka service availability..."
    if kubectl get service kafka -n mini-nbss-kafka >/dev/null 2>&1; then
        print_success "Kafka service is available"
    else
        print_warning "Kafka service not found in mini-nbss-kafka namespace"
        print_warning "Contract service will fail to consume messages without Kafka"
    fi
}

# Function to deploy using kustomize
deploy_service() {
    print_status "Deploying Contract Backend service using Kustomize..."
    
    # Apply the kustomization
    kubectl apply -k "$KUSTOMIZE_DIR"
    
    print_success "Kustomization applied successfully"
}

# Function to wait for deployment to be ready
wait_for_deployment() {
    print_status "Waiting for deployment to be ready (timeout: $TIMEOUT)..."
    
    if kubectl rollout status deployment/"$DEPLOYMENT_NAME" -n "$NAMESPACE" --timeout="$TIMEOUT"; then
        print_success "Deployment '$DEPLOYMENT_NAME' is ready"
    else
        print_error "Deployment '$DEPLOYMENT_NAME' failed to become ready within $TIMEOUT"
        print_error "Check the deployment status and logs:"
        print_error "kubectl get pods -n $NAMESPACE -l app=$SERVICE_NAME"
        print_error "kubectl logs -n $NAMESPACE -l app=$SERVICE_NAME --tail=50"
        exit 1
    fi
}

# Function to verify deployment health
verify_deployment() {
    print_status "Verifying deployment health..."
    
    # Check pod status
    print_status "Checking pod status..."
    PODS=$(kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" -o jsonpath='{.items[*].metadata.name}')
    if [ -z "$PODS" ]; then
        print_error "No pods found for service '$SERVICE_NAME'"
        exit 1
    fi
    
    for POD in $PODS; do
        STATUS=$(kubectl get pod "$POD" -n "$NAMESPACE" -o jsonpath='{.status.phase}')
        if [ "$STATUS" = "Running" ]; then
            print_success "Pod '$POD' is running"
        else
            print_error "Pod '$POD' status: $STATUS"
            kubectl describe pod "$POD" -n "$NAMESPACE"
            exit 1
        fi
    done
    
    # Check service endpoints
    print_status "Checking service endpoints..."
    ENDPOINTS=$(kubectl get endpoints "$SERVICE_NAME" -n "$NAMESPACE" -o jsonpath='{.subsets[*].addresses[*].ip}')
    if [ -n "$ENDPOINTS" ]; then
        print_success "Service '$SERVICE_NAME' has endpoints: $ENDPOINTS"
    else
        print_warning "Service '$SERVICE_NAME' has no endpoints"
    fi
}

# Function to test health endpoints
test_health_endpoints() {
    print_status "Testing health endpoints..."
    
    # Get a pod name
    POD=$(kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" -o jsonpath='{.items[0].metadata.name}')
    if [ -z "$POD" ]; then
        print_error "No pods found for health check"
        return 1
    fi
    
    # Test liveness probe
    print_status "Testing liveness probe..."
    if kubectl exec -n "$NAMESPACE" "$POD" -- wget -q -O- http://localhost:8080/contract/actuator/health/liveness >/dev/null 2>&1; then
        print_success "Liveness probe is healthy"
    else
        print_warning "Liveness probe failed or not ready yet"
    fi
    
    # Test readiness probe
    print_status "Testing readiness probe..."
    if kubectl exec -n "$NAMESPACE" "$POD" -- wget -q -O- http://localhost:8080/contract/actuator/health/readiness >/dev/null 2>&1; then
        print_success "Readiness probe is healthy"
    else
        print_warning "Readiness probe failed or not ready yet"
    fi
    
    # Test general health
    print_status "Testing general health endpoint..."
    if kubectl exec -n "$NAMESPACE" "$POD" -- wget -q -O- http://localhost:8080/contract/actuator/health >/dev/null 2>&1; then
        print_success "Health endpoint is accessible"
    else
        print_warning "Health endpoint is not accessible"
    fi
}

# Function to display deployment information
display_info() {
    print_success "=== Contract Backend Deployment Information ==="
    echo
    print_status "Namespace: $NAMESPACE"
    print_status "Service: $SERVICE_NAME"
    print_status "Deployment: $DEPLOYMENT_NAME"
    echo
    
    print_status "=== Pod Status ==="
    kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" -o wide
    echo
    
    print_status "=== Service Information ==="
    kubectl get service "$SERVICE_NAME" -n "$NAMESPACE" -o wide
    echo
    
    print_status "=== Deployment Status ==="
    kubectl get deployment "$DEPLOYMENT_NAME" -n "$NAMESPACE" -o wide
    echo
    
    print_status "=== Health Endpoints ==="
    echo "Liveness:  http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health/liveness"
    echo "Readiness: http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health/readiness"
    echo "Health:    http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health"
    echo "Swagger:   http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/swagger-ui.html"
    echo
    
    print_status "=== Useful Commands ==="
    echo "View logs:       kubectl logs -n $NAMESPACE -l app=$SERVICE_NAME -f"
    echo "Port forward:    kubectl port-forward -n $NAMESPACE svc/$SERVICE_NAME 8080:8080"
    echo "Describe pod:    kubectl describe pod -n $NAMESPACE -l app=$SERVICE_NAME"
    echo "Shell access:    kubectl exec -it -n $NAMESPACE deployment/$DEPLOYMENT_NAME -- /bin/bash"
    echo
}

# Main deployment function
main() {
    echo
    print_status "=== Contract Backend GitOps Deployment ==="
    print_status "Deploying to Azure AKS cluster..."
    echo
    
    # Run all checks and deployment steps
    check_prerequisites
    check_kubectl
    ensure_namespace
    check_acr_secret
    validate_kustomization
    check_dependencies
    deploy_service
    wait_for_deployment
    verify_deployment
    test_health_endpoints
    display_info
    
    echo
    print_success "=== Contract Backend Deployment Completed Successfully ==="
    print_success "Service is now available at: http://backend-contract.mini-nbss.svc.cluster.local:8080/contract"
    echo
}

# Handle script termination
cleanup() {
    print_warning "Deployment interrupted"
    exit 1
}

trap cleanup SIGINT SIGTERM

# Run main function
main "$@"

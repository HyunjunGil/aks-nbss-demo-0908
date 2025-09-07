#!/bin/bash

# =============================================================================
# API Gateway GitOps Deployment Script for Azure AKS
# =============================================================================
# 목적: GitOps 방법론을 사용하여 API Gateway를 AKS에 배포
# 작성자: Mini NBSS Platform Team
# 버전: 1.0.0
# =============================================================================

set -euo pipefail

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 로깅 함수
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

# 스크립트 정보
echo "============================================================================="
echo "API Gateway GitOps Deployment to Azure AKS"
echo "============================================================================="
echo "Namespace: mini-nbss"
echo "Service: apigw"
echo "Deployment Method: Kustomize"
echo "============================================================================="

# 1. 현재 디렉토리 확인
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
log_info "Script directory: $SCRIPT_DIR"

if [[ ! -f "$SCRIPT_DIR/kustomization.yaml" ]]; then
    log_error "kustomization.yaml not found in current directory"
    log_error "Please run this script from the gitops/k8s/apigw directory"
    exit 1
fi

# 2. kubectl 연결 확인
log_info "Checking kubectl connection..."
if ! kubectl cluster-info &>/dev/null; then
    log_error "Cannot connect to Kubernetes cluster"
    log_error "Please ensure kubectl is configured and connected to AKS"
    exit 1
fi

CURRENT_CONTEXT=$(kubectl config current-context)
log_success "Connected to cluster: $CURRENT_CONTEXT"

# 3. 필수 시크릿 확인
log_info "Checking for required secrets..."
if ! kubectl get secret acr-secret -n mini-nbss &>/dev/null; then
    log_warning "ACR secret 'acr-secret' not found in namespace 'mini-nbss'"
    log_warning "Please create the ACR secret first:"
    log_warning "  cd ../../../apigw && ./create-acr-secret.sh"
    
    read -p "Do you want to continue without ACR secret? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Deployment cancelled. Please create ACR secret first."
        exit 1
    fi
fi

# 4. 네임스페이스 확인 및 생성
log_info "Ensuring namespace 'mini-nbss' exists..."
if ! kubectl get namespace mini-nbss &>/dev/null; then
    log_info "Creating namespace 'mini-nbss'..."
    kubectl apply -f namespace.yaml
    log_success "Namespace 'mini-nbss' created"
else
    log_success "Namespace 'mini-nbss' already exists"
fi

# 5. Kustomize 배포
log_info "Deploying API Gateway using Kustomize..."
echo "============================================================================="

# Dry-run으로 먼저 검증
log_info "Performing dry-run validation..."
if kubectl apply -k . --dry-run=client &>/dev/null; then
    log_success "Dry-run validation passed"
else
    log_error "Dry-run validation failed"
    log_error "Please check your Kubernetes manifests"
    exit 1
fi

# 실제 배포
log_info "Applying Kubernetes manifests..."
kubectl apply -k .

if [[ $? -eq 0 ]]; then
    log_success "API Gateway manifests applied successfully"
else
    log_error "Failed to apply API Gateway manifests"
    exit 1
fi

# 6. 배포 상태 확인
log_info "Waiting for deployment to be ready..."
echo "============================================================================="

# Deployment 롤아웃 대기
log_info "Waiting for deployment 'apigw' to be ready..."
if kubectl rollout status deployment/apigw -n mini-nbss --timeout=300s; then
    log_success "Deployment 'apigw' is ready"
else
    log_error "Deployment 'apigw' failed to become ready within 5 minutes"
    log_error "Check the pod logs for more details:"
    log_error "  kubectl logs -n mini-nbss -l app=apigw -f"
    exit 1
fi

# 7. 서비스 상태 확인
log_info "Checking service status..."
kubectl get service apigw -n mini-nbss

# 8. Pod 상태 확인
log_info "Checking pod status..."
kubectl get pods -n mini-nbss -l app=apigw

# 9. 헬스 체크 (선택적)
log_info "Performing health check..."
POD_NAME=$(kubectl get pods -n mini-nbss -l app=apigw -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

if [[ -n "$POD_NAME" ]]; then
    log_info "Testing health endpoint on pod: $POD_NAME"
    
    # Pod가 Ready 상태가 될 때까지 대기
    kubectl wait --for=condition=Ready pod/$POD_NAME -n mini-nbss --timeout=120s
    
    # 헬스 체크 실행
    if kubectl exec -n mini-nbss $POD_NAME -- curl -f -s http://localhost:8080/actuator/health > /dev/null; then
        log_success "Health check passed"
    else
        log_warning "Health check failed - service may still be starting up"
    fi
else
    log_warning "No pods found for health check"
fi

# 10. 배포 요약
echo "============================================================================="
log_success "API Gateway deployment completed successfully!"
echo "============================================================================="
echo "Deployment Summary:"
echo "  - Namespace: mini-nbss"
echo "  - Service: apigw"
echo "  - Replicas: 1"
echo "  - Image: acraz01sbox144.azurecr.io/apigw:latest"
echo "============================================================================="
echo "Useful Commands:"
echo "  # Check pod status:"
echo "    kubectl get pods -n mini-nbss -l app=apigw"
echo ""
echo "  # View logs:"
echo "    kubectl logs -n mini-nbss -l app=apigw -f"
echo ""
echo "  # Port forward for testing:"
echo "    kubectl port-forward -n mini-nbss svc/apigw 8080:8080"
echo ""
echo "  # Test health endpoint:"
echo "    curl http://localhost:8080/actuator/health"
echo ""
echo "  # Test gateway routes:"
echo "    curl http://localhost:8080/actuator/gateway/routes"
echo "============================================================================="

# 11. 라우팅 테스트 안내
echo "Gateway Routing Test Commands:"
echo "  # Customer service:"
echo "    curl http://localhost:8080/customer/actuator/health"
echo ""
echo "  # Product service:"
echo "    curl http://localhost:8080/product/actuator/health"
echo ""
echo "  # Order service:"
echo "    curl http://localhost:8080/order/actuator/health"
echo ""
echo "  # Contract service:"
echo "    curl http://localhost:8080/contract/actuator/health"
echo "============================================================================="

log_success "API Gateway is now running and ready to route traffic!"

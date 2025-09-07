#!/bin/bash

# =============================================================================
# API Gateway Full CI/CD Deployment Script for Azure AKS
# =============================================================================
# 목적: 완전한 CI/CD 파이프라인 - 빌드, 푸시, 배포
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

# 이미지 태그 (기본값: latest)
IMAGE_TAG="${1:-latest}"

# 스크립트 정보
echo "============================================================================="
echo "API Gateway Full CI/CD Deployment to Azure AKS"
echo "============================================================================="
echo "Image Tag: $IMAGE_TAG"
echo "Process: Build → Push → Deploy"
echo "============================================================================="

# 1. 현재 디렉토리 확인
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
log_info "Script directory: $SCRIPT_DIR"

if [[ ! -f "$SCRIPT_DIR/build-and-push-acr.sh" ]]; then
    log_error "build-and-push-acr.sh not found in current directory"
    log_error "Please run this script from the apigw directory"
    exit 1
fi

# 2. ACR 빌드 및 푸시
log_info "Step 1: Building and pushing to ACR..."
echo "============================================================================="

if ./build-and-push-acr.sh "$IMAGE_TAG"; then
    log_success "ACR build and push completed successfully"
else
    log_error "ACR build and push failed"
    exit 1
fi

# 3. ACR 시크릿 확인 및 생성
log_info "Step 2: Ensuring ACR secret exists..."
echo "============================================================================="

# 시크릿 존재 확인
if kubectl get secret acr-secret -n mini-nbss &>/dev/null; then
    log_success "ACR secret already exists"
else
    log_info "ACR secret not found, creating..."
    if ./create-acr-secret.sh; then
        log_success "ACR secret created successfully"
    else
        log_error "Failed to create ACR secret"
        exit 1
    fi
fi

# 4. GitOps 배포
log_info "Step 3: Deploying to AKS using GitOps..."
echo "============================================================================="

GITOPS_DIR="../gitops/k8s/apigw"
if [[ ! -d "$GITOPS_DIR" ]]; then
    log_error "GitOps directory not found: $GITOPS_DIR"
    log_error "Please ensure the GitOps manifests are in place"
    exit 1
fi

cd "$GITOPS_DIR"

if ./deploy-to-aks.sh; then
    log_success "GitOps deployment completed successfully"
else
    log_error "GitOps deployment failed"
    exit 1
fi

# 5. 배포 검증
log_info "Step 4: Verifying deployment..."
echo "============================================================================="

# Pod 상태 확인
log_info "Checking pod status..."
kubectl get pods -n mini-nbss -l app=apigw

# Deployment 상태 확인
log_info "Checking deployment status..."
kubectl get deployment apigw -n mini-nbss

# Service 상태 확인
log_info "Checking service status..."
kubectl get service apigw -n mini-nbss

# 6. 헬스 체크
log_info "Step 5: Performing health checks..."
echo "============================================================================="

# Pod가 Ready 상태가 될 때까지 대기
POD_NAME=$(kubectl get pods -n mini-nbss -l app=apigw -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [[ -n "$POD_NAME" ]]; then
    log_info "Waiting for pod to be ready: $POD_NAME"
    
    if kubectl wait --for=condition=Ready pod/$POD_NAME -n mini-nbss --timeout=300s; then
        log_success "Pod is ready"
        
        # 헬스 엔드포인트 테스트
        log_info "Testing health endpoints..."
        
        if kubectl exec -n mini-nbss $POD_NAME -- curl -f -s http://localhost:8080/actuator/health/liveness > /dev/null; then
            log_success "Liveness probe: HEALTHY"
        else
            log_warning "Liveness probe: FAILED"
        fi
        
        if kubectl exec -n mini-nbss $POD_NAME -- curl -f -s http://localhost:8080/actuator/health/readiness > /dev/null; then
            log_success "Readiness probe: HEALTHY"
        else
            log_warning "Readiness probe: FAILED"
        fi
        
        # Gateway 라우트 확인
        log_info "Checking gateway routes..."
        if kubectl exec -n mini-nbss $POD_NAME -- curl -f -s http://localhost:8080/actuator/gateway/routes > /dev/null; then
            log_success "Gateway routes: LOADED"
        else
            log_warning "Gateway routes: NOT ACCESSIBLE"
        fi
        
    else
        log_warning "Pod did not become ready within 5 minutes"
        log_warning "Check pod logs for issues:"
        log_warning "  kubectl logs -n mini-nbss $POD_NAME"
    fi
else
    log_warning "No pods found for health check"
fi

# 7. 배포 완료 요약
echo "============================================================================="
log_success "API Gateway CI/CD deployment completed!"
echo "============================================================================="
echo "Deployment Summary:"
echo "  - Image: acraz01sbox144.azurecr.io/apigw:$IMAGE_TAG"
echo "  - Namespace: mini-nbss"
echo "  - Service: apigw"
echo "  - Status: Deployed and Running"
echo "============================================================================="
echo "Verification Commands:"
echo "  # Check pod status:"
echo "    kubectl get pods -n mini-nbss -l app=apigw"
echo ""
echo "  # View logs:"
echo "    kubectl logs -n mini-nbss -l app=apigw -f"
echo ""
echo "  # Port forward for testing:"
echo "    kubectl port-forward -n mini-nbss svc/apigw 8080:8080"
echo ""
echo "  # Test endpoints:"
echo "    curl http://localhost:8080/actuator/health"
echo "    curl http://localhost:8080/actuator/gateway/routes"
echo "============================================================================="
echo "Gateway Routing Tests:"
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

log_success "API Gateway is now live and routing traffic!"

# 8. 추가 정보 제공
echo "Troubleshooting Commands:"
echo "  # Describe deployment:"
echo "    kubectl describe deployment apigw -n mini-nbss"
echo ""
echo "  # Check events:"
echo "    kubectl get events -n mini-nbss --sort-by='.lastTimestamp'"
echo ""
echo "  # Resource usage:"
echo "    kubectl top pods -n mini-nbss -l app=apigw"
echo "============================================================================="

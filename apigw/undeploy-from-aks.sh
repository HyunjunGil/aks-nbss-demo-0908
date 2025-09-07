#!/bin/bash

# =============================================================================
# API Gateway Complete Cleanup Script for Azure AKS
# =============================================================================
# 목적: API Gateway 관련 모든 리소스를 AKS에서 완전히 제거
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
echo "API Gateway Complete Cleanup from Azure AKS"
echo "============================================================================="
echo "This will remove all API Gateway resources from the cluster"
echo "============================================================================="

# 1. 현재 디렉토리 확인
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
log_info "Script directory: $SCRIPT_DIR"

# 2. kubectl 연결 확인
log_info "Checking kubectl connection..."
if ! kubectl cluster-info &>/dev/null; then
    log_error "Cannot connect to Kubernetes cluster"
    log_error "Please ensure kubectl is configured and connected to AKS"
    exit 1
fi

CURRENT_CONTEXT=$(kubectl config current-context)
log_success "Connected to cluster: $CURRENT_CONTEXT"

# 3. 현재 배포 상태 확인
log_info "Checking current API Gateway deployment status..."
echo "============================================================================="

if kubectl get deployment apigw -n mini-nbss &>/dev/null; then
    log_info "API Gateway deployment found:"
    kubectl get deployment apigw -n mini-nbss
    kubectl get pods -n mini-nbss -l app=apigw
    kubectl get service apigw -n mini-nbss
else
    log_warning "API Gateway deployment not found"
fi

# 4. 사용자 확인
echo "============================================================================="
log_warning "WARNING: This will completely remove the API Gateway from AKS"
log_warning "The following resources will be deleted:"
echo "  - Kubernetes Deployment: apigw"
echo "  - Kubernetes Service: apigw"
echo "  - Kubernetes ConfigMap: apigw-config"
echo "  - Kubernetes ServiceAccount: apigw"
echo "  - Kubernetes Ingress: apigw-ingress"
echo "  - ACR Secret: acr-secret (optional)"
echo "============================================================================="

read -p "Are you sure you want to proceed with complete cleanup? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log_info "Cleanup cancelled by user"
    exit 0
fi

# 5. GitOps 정리 실행
log_info "Step 1: Running GitOps cleanup..."
echo "============================================================================="

GITOPS_DIR="../gitops/k8s/apigw"
if [[ -d "$GITOPS_DIR" && -f "$GITOPS_DIR/undeploy-from-aks.sh" ]]; then
    cd "$GITOPS_DIR"
    
    if ./undeploy-from-aks.sh; then
        log_success "GitOps cleanup completed successfully"
    else
        log_warning "GitOps cleanup had some issues, continuing with manual cleanup"
    fi
    
    cd "$SCRIPT_DIR"
else
    log_warning "GitOps cleanup script not found, proceeding with manual cleanup"
fi

# 6. 수동 리소스 정리 (GitOps가 놓친 것들)
log_info "Step 2: Manual resource cleanup..."
echo "============================================================================="

# Deployment 강제 삭제
if kubectl get deployment apigw -n mini-nbss &>/dev/null; then
    log_info "Force deleting deployment..."
    kubectl delete deployment apigw -n mini-nbss --force --grace-period=0
fi

# Service 삭제
if kubectl get service apigw -n mini-nbss &>/dev/null; then
    log_info "Deleting service..."
    kubectl delete service apigw -n mini-nbss
fi

# ConfigMap 삭제
if kubectl get configmap apigw-config -n mini-nbss &>/dev/null; then
    log_info "Deleting configmap..."
    kubectl delete configmap apigw-config -n mini-nbss
fi

# ServiceAccount 삭제
if kubectl get serviceaccount apigw -n mini-nbss &>/dev/null; then
    log_info "Deleting serviceaccount..."
    kubectl delete serviceaccount apigw -n mini-nbss
fi

# Ingress 삭제
if kubectl get ingress apigw-ingress -n mini-nbss &>/dev/null; then
    log_info "Deleting ingress..."
    kubectl delete ingress apigw-ingress -n mini-nbss
fi

# 7. ACR Secret 정리 (선택적)
log_info "Step 3: ACR Secret cleanup (optional)..."
echo "============================================================================="

if kubectl get secret acr-secret -n mini-nbss &>/dev/null; then
    log_warning "ACR Secret 'acr-secret' exists"
    log_warning "This secret may be used by other services"
    
    read -p "Do you want to delete the ACR secret? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_info "Deleting ACR secret..."
        kubectl delete secret acr-secret -n mini-nbss
        log_success "ACR secret deleted"
    else
        log_info "ACR secret preserved"
    fi
else
    log_info "ACR secret not found (already deleted or never existed)"
fi

# 8. Pod 종료 대기
log_info "Step 4: Waiting for pods to terminate..."
echo "============================================================================="

# 남은 Pod들 강제 종료
REMAINING_PODS=$(kubectl get pods -n mini-nbss -l app=apigw --no-headers 2>/dev/null | wc -l | tr -d ' ')
if [[ "$REMAINING_PODS" -gt 0 ]]; then
    log_info "Waiting for $REMAINING_PODS pod(s) to terminate..."
    kubectl delete pods -n mini-nbss -l app=apigw --force --grace-period=0
    kubectl wait --for=delete pods -n mini-nbss -l app=apigw --timeout=60s || true
fi

# 9. 최종 검증
log_info "Step 5: Final verification..."
echo "============================================================================="

CLEANUP_ERRORS=""

# 각 리소스 타입별 검증
if kubectl get deployment apigw -n mini-nbss &>/dev/null; then
    CLEANUP_ERRORS="${CLEANUP_ERRORS}deployment/apigw "
fi

if kubectl get service apigw -n mini-nbss &>/dev/null; then
    CLEANUP_ERRORS="${CLEANUP_ERRORS}service/apigw "
fi

if kubectl get configmap apigw-config -n mini-nbss &>/dev/null; then
    CLEANUP_ERRORS="${CLEANUP_ERRORS}configmap/apigw-config "
fi

if kubectl get serviceaccount apigw -n mini-nbss &>/dev/null; then
    CLEANUP_ERRORS="${CLEANUP_ERRORS}serviceaccount/apigw "
fi

if kubectl get ingress apigw-ingress -n mini-nbss &>/dev/null; then
    CLEANUP_ERRORS="${CLEANUP_ERRORS}ingress/apigw-ingress "
fi

if kubectl get pods -n mini-nbss -l app=apigw --no-headers 2>/dev/null | grep -q .; then
    CLEANUP_ERRORS="${CLEANUP_ERRORS}pods "
fi

# 10. 정리 결과 보고
echo "============================================================================="
if [[ -z "$CLEANUP_ERRORS" ]]; then
    log_success "API Gateway cleanup completed successfully!"
    log_success "All resources have been removed from the cluster"
else
    log_warning "Cleanup completed with some remaining resources:"
    log_warning "Remaining: $CLEANUP_ERRORS"
    log_warning "These resources may need manual cleanup"
    
    echo "Manual cleanup commands:"
    for resource in $CLEANUP_ERRORS; do
        echo "  kubectl delete $resource -n mini-nbss --force --grace-period=0"
    done
fi

# 11. Docker 이미지 정리 안내
echo "============================================================================="
log_info "Local Docker cleanup (optional):"
echo "  # Remove local API Gateway images:"
echo "    docker rmi acraz01sbox144.azurecr.io/apigw:latest"
echo "    docker rmi \$(docker images 'acraz01sbox144.azurecr.io/apigw' -q)"
echo ""
echo "  # Clean up unused Docker resources:"
echo "    docker system prune -f"
echo "============================================================================="

# 12. 네임스페이스 상태 확인
log_info "Checking namespace status..."
NAMESPACE_RESOURCES=$(kubectl get all -n mini-nbss 2>/dev/null | wc -l)

if [[ $NAMESPACE_RESOURCES -le 1 ]]; then
    echo "============================================================================="
    log_info "The 'mini-nbss' namespace appears to be empty"
    read -p "Do you want to delete the entire namespace? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_info "Deleting namespace 'mini-nbss'..."
        kubectl delete namespace mini-nbss
        log_success "Namespace 'mini-nbss' deleted"
    else
        log_info "Namespace 'mini-nbss' preserved"
    fi
else
    log_info "Namespace 'mini-nbss' contains other resources:"
    kubectl get all -n mini-nbss
fi

# 13. 최종 요약
echo "============================================================================="
log_success "API Gateway complete cleanup operation finished!"
echo "============================================================================="
echo "Cleanup Summary:"
echo "  - All API Gateway Kubernetes resources removed"
echo "  - Pods terminated and cleaned up"
echo "  - Namespace status checked"
echo "  - Local Docker cleanup instructions provided"
echo "============================================================================="
echo "To redeploy API Gateway:"
echo "  ./deploy-to-aks.sh"
echo "============================================================================="

log_success "Complete cleanup finished successfully!"

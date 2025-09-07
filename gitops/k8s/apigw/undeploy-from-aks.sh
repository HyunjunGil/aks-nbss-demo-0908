#!/bin/bash

# =============================================================================
# API Gateway GitOps Cleanup Script for Azure AKS
# =============================================================================
# 목적: API Gateway 리소스를 AKS에서 안전하게 제거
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
echo "API Gateway GitOps Cleanup from Azure AKS"
echo "============================================================================="
echo "Namespace: mini-nbss"
echo "Service: apigw"
echo "Cleanup Method: Kustomize"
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

# 3. 현재 배포 상태 확인
log_info "Checking current deployment status..."
if kubectl get deployment apigw -n mini-nbss &>/dev/null; then
    log_info "API Gateway deployment found"
    kubectl get deployment apigw -n mini-nbss
    kubectl get pods -n mini-nbss -l app=apigw
else
    log_warning "API Gateway deployment not found"
fi

# 4. 사용자 확인
echo "============================================================================="
log_warning "This will remove all API Gateway resources from the cluster"
log_warning "The following resources will be deleted:"
echo "  - Deployment: apigw"
echo "  - Service: apigw"
echo "  - ConfigMap: apigw-config"
echo "  - ServiceAccount: apigw"
echo "  - Ingress: apigw-ingress"
echo "============================================================================="

read -p "Are you sure you want to proceed? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log_info "Cleanup cancelled by user"
    exit 0
fi

# 5. 리소스 제거
log_info "Removing API Gateway resources..."
echo "============================================================================="

# Kustomize를 사용한 리소스 제거
log_info "Deleting resources using Kustomize..."
if kubectl delete -k . --ignore-not-found=true; then
    log_success "API Gateway resources deleted successfully"
else
    log_warning "Some resources may not have been deleted (they might not exist)"
fi

# 6. 개별 리소스 확인 및 강제 삭제 (필요시)
log_info "Verifying resource deletion..."

# Deployment 확인
if kubectl get deployment apigw -n mini-nbss &>/dev/null; then
    log_warning "Deployment still exists, forcing deletion..."
    kubectl delete deployment apigw -n mini-nbss --force --grace-period=0
fi

# Service 확인
if kubectl get service apigw -n mini-nbss &>/dev/null; then
    log_warning "Service still exists, forcing deletion..."
    kubectl delete service apigw -n mini-nbss
fi

# ConfigMap 확인
if kubectl get configmap apigw-config -n mini-nbss &>/dev/null; then
    log_warning "ConfigMap still exists, forcing deletion..."
    kubectl delete configmap apigw-config -n mini-nbss
fi

# ServiceAccount 확인
if kubectl get serviceaccount apigw -n mini-nbss &>/dev/null; then
    log_warning "ServiceAccount still exists, forcing deletion..."
    kubectl delete serviceaccount apigw -n mini-nbss
fi

# Ingress 확인
if kubectl get ingress apigw-ingress -n mini-nbss &>/dev/null; then
    log_warning "Ingress still exists, forcing deletion..."
    kubectl delete ingress apigw-ingress -n mini-nbss
fi

# 7. Pod 종료 대기
log_info "Waiting for pods to terminate..."
kubectl wait --for=delete pods -n mini-nbss -l app=apigw --timeout=60s || true

# 8. 최종 상태 확인
log_info "Verifying cleanup completion..."
echo "============================================================================="

# 남은 리소스 확인
REMAINING_RESOURCES=""

if kubectl get deployment apigw -n mini-nbss &>/dev/null; then
    REMAINING_RESOURCES="${REMAINING_RESOURCES}deployment/apigw "
fi

if kubectl get service apigw -n mini-nbss &>/dev/null; then
    REMAINING_RESOURCES="${REMAINING_RESOURCES}service/apigw "
fi

if kubectl get configmap apigw-config -n mini-nbss &>/dev/null; then
    REMAINING_RESOURCES="${REMAINING_RESOURCES}configmap/apigw-config "
fi

if kubectl get serviceaccount apigw -n mini-nbss &>/dev/null; then
    REMAINING_RESOURCES="${REMAINING_RESOURCES}serviceaccount/apigw "
fi

if kubectl get ingress apigw-ingress -n mini-nbss &>/dev/null; then
    REMAINING_RESOURCES="${REMAINING_RESOURCES}ingress/apigw-ingress "
fi

if kubectl get pods -n mini-nbss -l app=apigw --no-headers 2>/dev/null | wc -l | grep -q "0"; then
    log_success "All pods terminated"
else
    REMAINING_RESOURCES="${REMAINING_RESOURCES}pods "
fi

# 9. 결과 보고
echo "============================================================================="
if [[ -z "$REMAINING_RESOURCES" ]]; then
    log_success "API Gateway cleanup completed successfully!"
    log_success "All resources have been removed from the cluster"
else
    log_warning "Cleanup completed with some remaining resources:"
    log_warning "Remaining: $REMAINING_RESOURCES"
    log_warning "These resources may need manual cleanup"
fi

# 10. 네임스페이스 상태 확인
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
    log_info "Namespace 'mini-nbss' contains other resources, preserving it"
    kubectl get all -n mini-nbss
fi

# 11. 정리 요약
echo "============================================================================="
log_success "API Gateway cleanup operation completed!"
echo "============================================================================="
echo "Cleanup Summary:"
echo "  - API Gateway deployment removed"
echo "  - All related Kubernetes resources cleaned up"
echo "  - Namespace status checked"
echo "============================================================================="
echo "If you need to redeploy:"
echo "  ./deploy-to-aks.sh"
echo "============================================================================="

log_success "Cleanup completed successfully!"

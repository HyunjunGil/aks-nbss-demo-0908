#!/bin/bash

# =============================================================================
# API Gateway ACR Secret Creation Script
# =============================================================================
# 목적: Azure Container Registry 접근을 위한 Kubernetes Secret 생성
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

# Azure 설정
SUBSCRIPTION_ID="sub-az01-co001501-sbox-poc-144"
RESOURCE_GROUP="rg-az01-co001501-sbox-poc-144"
ACR_NAME="acraz01sbox144"
ACR_LOGIN_SERVER="${ACR_NAME}.azurecr.io"

# Kubernetes 설정
NAMESPACE="mini-nbss"
SECRET_NAME="acr-secret"

# 스크립트 정보
echo "============================================================================="
echo "API Gateway ACR Secret Creation"
echo "============================================================================="
echo "Subscription: $SUBSCRIPTION_ID"
echo "Resource Group: $RESOURCE_GROUP"
echo "ACR Name: $ACR_NAME"
echo "Namespace: $NAMESPACE"
echo "Secret Name: $SECRET_NAME"
echo "============================================================================="

# 1. kubectl 연결 확인
log_info "Checking kubectl connection..."
if ! kubectl cluster-info &>/dev/null; then
    log_error "Cannot connect to Kubernetes cluster"
    log_error "Please ensure kubectl is configured and connected to AKS"
    exit 1
fi

CURRENT_CONTEXT=$(kubectl config current-context)
log_success "Connected to cluster: $CURRENT_CONTEXT"

# 2. Azure CLI 확인
log_info "Checking Azure CLI..."
if ! command -v az &> /dev/null; then
    log_error "Azure CLI is not installed"
    log_error "Please install Azure CLI: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    exit 1
fi

log_success "Azure CLI is available"

# 3. Azure 로그인 확인
log_info "Checking Azure authentication..."
if ! az account show &> /dev/null; then
    log_warning "Not logged in to Azure"
    log_info "Attempting to login..."
    az login
fi

# 구독 설정
log_info "Setting Azure subscription..."
az account set --subscription "$SUBSCRIPTION_ID"
CURRENT_SUB=$(az account show --query name -o tsv)
log_success "Using subscription: $CURRENT_SUB"

# 4. 네임스페이스 확인 및 생성
log_info "Ensuring namespace '$NAMESPACE' exists..."
if ! kubectl get namespace "$NAMESPACE" &>/dev/null; then
    log_info "Creating namespace '$NAMESPACE'..."
    kubectl create namespace "$NAMESPACE"
    log_success "Namespace '$NAMESPACE' created"
else
    log_success "Namespace '$NAMESPACE' already exists"
fi

# 5. 기존 시크릿 확인
log_info "Checking for existing ACR secret..."
if kubectl get secret "$SECRET_NAME" -n "$NAMESPACE" &>/dev/null; then
    log_warning "Secret '$SECRET_NAME' already exists in namespace '$NAMESPACE'"
    
    read -p "Do you want to recreate it? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_info "Deleting existing secret..."
        kubectl delete secret "$SECRET_NAME" -n "$NAMESPACE"
        log_success "Existing secret deleted"
    else
        log_info "Using existing secret"
        exit 0
    fi
fi

# 6. ACR 자격증명 가져오기
log_info "Retrieving ACR credentials..."

# Admin 사용자 활성화 확인
ACR_ADMIN_ENABLED=$(az acr show --name "$ACR_NAME" --query adminUserEnabled -o tsv)
if [[ "$ACR_ADMIN_ENABLED" != "true" ]]; then
    log_warning "ACR admin user is not enabled"
    log_info "Enabling ACR admin user..."
    az acr update --name "$ACR_NAME" --admin-enabled true
    log_success "ACR admin user enabled"
fi

# 자격증명 가져오기
log_info "Getting ACR credentials..."
ACR_USERNAME=$(az acr credential show --name "$ACR_NAME" --query username -o tsv)
ACR_PASSWORD=$(az acr credential show --name "$ACR_NAME" --query passwords[0].value -o tsv)

if [[ -z "$ACR_USERNAME" || -z "$ACR_PASSWORD" ]]; then
    log_error "Failed to retrieve ACR credentials"
    log_error "Please check your permissions and ACR configuration"
    exit 1
fi

log_success "ACR credentials retrieved successfully"
log_info "Username: $ACR_USERNAME"

# 7. Kubernetes Secret 생성
log_info "Creating Kubernetes docker-registry secret..."

if kubectl create secret docker-registry "$SECRET_NAME" \
    --docker-server="$ACR_LOGIN_SERVER" \
    --docker-username="$ACR_USERNAME" \
    --docker-password="$ACR_PASSWORD" \
    --docker-email="noreply@example.com" \
    --namespace="$NAMESPACE"; then
    log_success "ACR secret created successfully"
else
    log_error "Failed to create ACR secret"
    exit 1
fi

# 8. Secret 검증
log_info "Verifying secret creation..."
if kubectl get secret "$SECRET_NAME" -n "$NAMESPACE" &>/dev/null; then
    log_success "Secret verification passed"
    
    # Secret 상세 정보 (패스워드 제외)
    log_info "Secret details:"
    kubectl describe secret "$SECRET_NAME" -n "$NAMESPACE"
else
    log_error "Secret verification failed"
    exit 1
fi

# 9. 권한 테스트 (선택적)
log_info "Testing ACR access with created secret..."

# 테스트 Pod 생성을 위한 임시 매니페스트
TEST_POD_YAML=$(cat <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: acr-test-pod
  namespace: $NAMESPACE
spec:
  containers:
  - name: test
    image: $ACR_LOGIN_SERVER/apigw:latest
    command: ['sh', '-c', 'echo "ACR access test successful" && sleep 30']
  imagePullSecrets:
  - name: $SECRET_NAME
  restartPolicy: Never
EOF
)

# 테스트 실행 여부 확인
read -p "Do you want to test ACR access with a test pod? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    log_info "Creating test pod to verify ACR access..."
    
    echo "$TEST_POD_YAML" | kubectl apply -f -
    
    # Pod 상태 대기 (최대 60초)
    log_info "Waiting for test pod to start..."
    if kubectl wait --for=condition=Ready pod/acr-test-pod -n "$NAMESPACE" --timeout=60s; then
        log_success "ACR access test successful!"
        kubectl logs acr-test-pod -n "$NAMESPACE"
    else
        log_warning "Test pod failed to start - this may indicate ACR access issues"
        kubectl describe pod acr-test-pod -n "$NAMESPACE"
    fi
    
    # 테스트 Pod 정리
    log_info "Cleaning up test pod..."
    kubectl delete pod acr-test-pod -n "$NAMESPACE" --ignore-not-found=true
else
    log_info "Skipping ACR access test"
fi

# 10. 완료 요약
echo "============================================================================="
log_success "ACR secret creation completed successfully!"
echo "============================================================================="
echo "Secret Summary:"
echo "  - Secret Name: $SECRET_NAME"
echo "  - Namespace: $NAMESPACE"
echo "  - ACR Server: $ACR_LOGIN_SERVER"
echo "  - Status: Ready for use"
echo "============================================================================="
echo "Usage in Deployment:"
echo "  spec:"
echo "    imagePullSecrets:"
echo "    - name: $SECRET_NAME"
echo "============================================================================="
echo "Next Steps:"
echo "  1. Build and push image:"
echo "     ./build-and-push-acr.sh"
echo ""
echo "  2. Deploy to AKS:"
echo "     cd ../gitops/k8s/apigw"
echo "     ./deploy-to-aks.sh"
echo "============================================================================="

log_success "ACR secret is ready for use!"

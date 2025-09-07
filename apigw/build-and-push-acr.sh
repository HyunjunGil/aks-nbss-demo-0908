#!/bin/bash

# =============================================================================
# API Gateway ACR Build and Push Script
# =============================================================================
# 목적: API Gateway Docker 이미지를 빌드하고 Azure Container Registry에 푸시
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

# 이미지 설정
IMAGE_NAME="apigw"
IMAGE_TAG="${1:-latest}"
FULL_IMAGE_NAME="${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}"

# 스크립트 정보
echo "============================================================================="
echo "API Gateway ACR Build and Push"
echo "============================================================================="
echo "Subscription: $SUBSCRIPTION_ID"
echo "Resource Group: $RESOURCE_GROUP"
echo "ACR Name: $ACR_NAME"
echo "Image: $FULL_IMAGE_NAME"
echo "Platform: linux/amd64 (AKS compatible)"
echo "============================================================================="

# 1. 현재 디렉토리 확인
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
log_info "Script directory: $SCRIPT_DIR"

if [[ ! -f "$SCRIPT_DIR/Dockerfile" ]]; then
    log_error "Dockerfile not found in current directory"
    log_error "Please run this script from the apigw directory"
    exit 1
fi

if [[ ! -f "$SCRIPT_DIR/pom.xml" ]]; then
    log_error "pom.xml not found in current directory"
    log_error "Please run this script from the apigw directory"
    exit 1
fi

# 2. Docker 설치 확인
log_info "Checking Docker installation..."
if ! command -v docker &> /dev/null; then
    log_error "Docker is not installed or not in PATH"
    log_error "Please install Docker Desktop"
    exit 1
fi

if ! docker info &> /dev/null; then
    log_error "Docker daemon is not running"
    log_error "Please start Docker Desktop"
    exit 1
fi

log_success "Docker is available and running"

# 3. Azure CLI 확인
log_info "Checking Azure CLI..."
if ! command -v az &> /dev/null; then
    log_error "Azure CLI is not installed"
    log_error "Please install Azure CLI: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    exit 1
fi

log_success "Azure CLI is available"

# 4. Azure 로그인 확인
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

# 5. ACR 로그인
log_info "Logging in to Azure Container Registry..."
if az acr login --name "$ACR_NAME"; then
    log_success "Successfully logged in to ACR: $ACR_NAME"
else
    log_error "Failed to login to ACR"
    log_error "Please check your permissions and ACR configuration"
    exit 1
fi

# 6. Maven 빌드 (로컬 - SSL 문제 해결)
log_info "Building application with Maven..."
echo "============================================================================="

if command -v mvn &> /dev/null; then
    log_info "Using system Maven"
    MVN_CMD="mvn"
elif [[ -x "./mvnw" ]]; then
    log_info "Using Maven Wrapper"
    MVN_CMD="./mvnw"
else
    log_warning "Neither Maven nor Maven Wrapper found"
    log_warning "Docker build will handle Maven build (may have SSL issues)"
    MVN_CMD=""
fi

if [[ -n "$MVN_CMD" ]]; then
    log_info "Cleaning and building JAR file..."
    $MVN_CMD clean package -DskipTests -B
    
    if [[ $? -eq 0 ]]; then
        log_success "Maven build completed successfully"
        JAR_FILE=$(find target -name "*.jar" -not -name "*-sources.jar" | head -1)
        log_info "Generated JAR: $JAR_FILE"
    else
        log_error "Maven build failed"
        exit 1
    fi
else
    log_info "Skipping Maven build - will be handled in Docker"
fi

# 7. Docker 이미지 빌드
log_info "Building Docker image..."
echo "============================================================================="

# 플랫폼 지정 (AKS AMD64 호환성을 위해 중요!)
log_info "Building for platform: linux/amd64"
log_warning "This is crucial for AKS compatibility on Apple Silicon Macs"

BUILD_ARGS=""
if [[ -n "${BUILD_NUMBER:-}" ]]; then
    BUILD_ARGS="--build-arg BUILD_NUMBER=$BUILD_NUMBER"
fi

if docker build \
    --platform linux/amd64 \
    --tag "$FULL_IMAGE_NAME" \
    --tag "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:latest" \
    $BUILD_ARGS \
    .; then
    log_success "Docker image built successfully"
else
    log_error "Docker build failed"
    exit 1
fi

# 8. 이미지 정보 확인
log_info "Docker image information:"
docker images "$FULL_IMAGE_NAME"

# 9. ACR에 이미지 푸시
log_info "Pushing image to Azure Container Registry..."
echo "============================================================================="

# latest 태그 푸시
log_info "Pushing latest tag..."
if docker push "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:latest"; then
    log_success "Successfully pushed latest tag"
else
    log_error "Failed to push latest tag"
    exit 1
fi

# 특정 태그 푸시 (latest가 아닌 경우)
if [[ "$IMAGE_TAG" != "latest" ]]; then
    log_info "Pushing specific tag: $IMAGE_TAG"
    if docker push "$FULL_IMAGE_NAME"; then
        log_success "Successfully pushed tag: $IMAGE_TAG"
    else
        log_error "Failed to push tag: $IMAGE_TAG"
        exit 1
    fi
fi

# 10. ACR 이미지 확인
log_info "Verifying image in ACR..."
if az acr repository show --name "$ACR_NAME" --image "${IMAGE_NAME}:${IMAGE_TAG}" &> /dev/null; then
    log_success "Image verified in ACR"
else
    log_warning "Could not verify image in ACR (may still be processing)"
fi

# 11. 완료 요약
echo "============================================================================="
log_success "API Gateway build and push completed successfully!"
echo "============================================================================="
echo "Build Summary:"
echo "  - Image: $FULL_IMAGE_NAME"
echo "  - Platform: linux/amd64"
echo "  - Registry: $ACR_LOGIN_SERVER"
echo "  - Status: Ready for AKS deployment"
echo "============================================================================="
echo "Next Steps:"
echo "  1. Create ACR secret (if not exists):"
echo "     ./create-acr-secret.sh"
echo ""
echo "  2. Deploy to AKS:"
echo "     cd ../gitops/k8s/apigw"
echo "     ./deploy-to-aks.sh"
echo ""
echo "  3. Verify deployment:"
echo "     kubectl get pods -n mini-nbss -l app=apigw"
echo "============================================================================="

# 12. 선택적 로컬 테스트 안내
echo "Optional Local Testing:"
echo "  docker run --rm -p 8080:8080 $FULL_IMAGE_NAME"
echo "============================================================================="

log_success "Build and push operation completed successfully!"

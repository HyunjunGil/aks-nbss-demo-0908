#!/bin/bash

# ACR Secret Creation Script for Kubernetes
# This script creates a Docker registry secret for pulling images from ACR

set -euo pipefail

# Configuration
ACR_NAME="acraz01sbox144"
NAMESPACE="mini-nbss"
SECRET_NAME="acr-secret"
SUBSCRIPTION_ID="sub-az01-co001501-sbox-poc-144"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔐 ACR Secret Creation Script${NC}"
echo "================================="
echo -e "ACR Name: ${GREEN}${ACR_NAME}${NC}"
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Secret Name: ${GREEN}${SECRET_NAME}${NC}"
echo ""

# Check if Azure CLI is installed and logged in
if ! command -v az &> /dev/null; then
    echo -e "${RED}❌ Error: Azure CLI is not installed. Please install Azure CLI and try again.${NC}"
    exit 1
fi

if ! az account show > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Not logged in to Azure. Please run 'az login' and try again.${NC}"
    exit 1
fi

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ Error: kubectl is not installed. Please install kubectl and try again.${NC}"
    exit 1
fi

# Check if connected to correct Kubernetes cluster
CURRENT_CONTEXT=$(kubectl config current-context 2>/dev/null || echo "none")
if [[ "$CURRENT_CONTEXT" != *"aks-az01-sbox-poc-144"* ]]; then
    echo -e "${YELLOW}⚠️  Warning: Current kubectl context is '$CURRENT_CONTEXT'${NC}"
    echo -e "${YELLOW}   Expected context containing 'aks-az01-sbox-poc-144'${NC}"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}Aborted by user.${NC}"
        exit 0
    fi
fi

echo -e "${YELLOW}🔑 Step 1: Getting ACR credentials...${NC}"

# Get ACR login server
ACR_LOGIN_SERVER=$(az acr show --name "$ACR_NAME" --query loginServer --output tsv)
if [ -z "$ACR_LOGIN_SERVER" ]; then
    echo -e "${RED}❌ Error: Could not get ACR login server.${NC}"
    exit 1
fi

# Get ACR credentials
ACR_USERNAME=$(az acr credential show --name "$ACR_NAME" --query username --output tsv)
ACR_PASSWORD=$(az acr credential show --name "$ACR_NAME" --query passwords[0].value --output tsv)

if [ -z "$ACR_USERNAME" ] || [ -z "$ACR_PASSWORD" ]; then
    echo -e "${RED}❌ Error: Could not get ACR credentials.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ ACR credentials retrieved successfully.${NC}"
echo -e "Login Server: ${BLUE}${ACR_LOGIN_SERVER}${NC}"

echo -e "${YELLOW}📋 Step 2: Creating namespace if it doesn't exist...${NC}"
kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
echo -e "${GREEN}✅ Namespace '$NAMESPACE' ready.${NC}"

echo -e "${YELLOW}🗑️  Step 3: Removing existing secret if it exists...${NC}"
kubectl delete secret "$SECRET_NAME" -n "$NAMESPACE" --ignore-not-found=true
echo -e "${GREEN}✅ Existing secret removed (if any).${NC}"

echo -e "${YELLOW}🔐 Step 4: Creating new Docker registry secret...${NC}"
if kubectl create secret docker-registry "$SECRET_NAME" \
    --docker-server="$ACR_LOGIN_SERVER" \
    --docker-username="$ACR_USERNAME" \
    --docker-password="$ACR_PASSWORD" \
    --docker-email="admin@ktds.com" \
    --namespace="$NAMESPACE"; then
    echo -e "${GREEN}✅ Docker registry secret created successfully.${NC}"
else
    echo -e "${RED}❌ Error: Failed to create Docker registry secret.${NC}"
    exit 1
fi

echo -e "${YELLOW}🏷️  Step 5: Adding labels to secret...${NC}"
kubectl label secret "$SECRET_NAME" -n "$NAMESPACE" \
    app.kubernetes.io/name=acr-secret \
    app.kubernetes.io/component=secret \
    app.kubernetes.io/part-of=mini-nbss-platform \
    app.kubernetes.io/managed-by=kubectl \
    --overwrite
echo -e "${GREEN}✅ Labels added to secret.${NC}"

echo -e "${YELLOW}✅ Step 6: Verifying secret...${NC}"
if kubectl get secret "$SECRET_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Secret verification successful.${NC}"
    kubectl describe secret "$SECRET_NAME" -n "$NAMESPACE" | head -10
else
    echo -e "${RED}❌ Error: Secret verification failed.${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}🎉 ACR secret creation completed successfully!${NC}"
echo "=============================================="
echo -e "Secret Name: ${BLUE}${SECRET_NAME}${NC}"
echo -e "Namespace: ${BLUE}${NAMESPACE}${NC}"
echo -e "ACR Server: ${BLUE}${ACR_LOGIN_SERVER}${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Deploy application: cd ../gitops/k8s/backend-contract && ./deploy-to-aks.sh"
echo "2. Verify deployment: kubectl get pods -n $NAMESPACE -l app=backend-contract"
echo ""

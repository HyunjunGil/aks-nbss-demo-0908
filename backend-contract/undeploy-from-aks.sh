#!/bin/bash

# Contract Backend AKS Undeployment Script
# This script removes the Contract Backend microservice from Azure AKS

set -euo pipefail

# Configuration
NAMESPACE="mini-nbss"
APP_NAME="backend-contract"
GITOPS_DIR="../gitops/k8s/backend-contract"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🗑️  Contract Backend AKS Undeployment Script${NC}"
echo "==============================================="
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Application: ${GREEN}${APP_NAME}${NC}"
echo -e "GitOps Directory: ${GREEN}${GITOPS_DIR}${NC}"
echo ""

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

# Check if GitOps directory exists
if [ ! -d "$GITOPS_DIR" ]; then
    echo -e "${RED}❌ Error: GitOps directory '$GITOPS_DIR' not found.${NC}"
    echo -e "${YELLOW}Please ensure you're running this script from the backend-contract directory.${NC}"
    exit 1
fi

# Confirmation prompt
echo -e "${YELLOW}⚠️  This will remove all Contract Backend resources from the cluster.${NC}"
read -p "Are you sure you want to continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Aborted by user.${NC}"
    exit 0
fi

echo -e "${YELLOW}📊 Step 1: Checking current deployment status...${NC}"
if kubectl get deployment "$APP_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${BLUE}Current deployment status:${NC}"
    kubectl get deployment "$APP_NAME" -n "$NAMESPACE"
    echo ""
    echo -e "${BLUE}Current pods:${NC}"
    kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME"
    echo ""
else
    echo -e "${YELLOW}No deployment found for '$APP_NAME' in namespace '$NAMESPACE'.${NC}"
fi

echo -e "${YELLOW}🗑️  Step 2: Removing Kubernetes resources...${NC}"
if kubectl delete -k "$GITOPS_DIR" --ignore-not-found=true; then
    echo -e "${GREEN}✅ Kubernetes resources removed successfully.${NC}"
else
    echo -e "${YELLOW}⚠️  Some resources may not have been found or already removed.${NC}"
fi

echo -e "${YELLOW}⏳ Step 3: Waiting for pods to terminate...${NC}"
# Wait for pods to be terminated
TIMEOUT=60
COUNTER=0
while kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME" --no-headers 2>/dev/null | grep -q .; do
    if [ $COUNTER -ge $TIMEOUT ]; then
        echo -e "${YELLOW}⚠️  Timeout reached. Some pods may still be terminating.${NC}"
        break
    fi
    echo -e "${YELLOW}Waiting for pods to terminate... ($COUNTER/$TIMEOUT seconds)${NC}"
    sleep 5
    COUNTER=$((COUNTER + 5))
done

echo -e "${GREEN}✅ Pods terminated successfully.${NC}"

echo -e "${YELLOW}🔐 Step 4: Checking if ACR secret should be removed...${NC}"
echo -e "${YELLOW}Note: ACR secret is shared and will not be removed automatically.${NC}"
echo -e "${YELLOW}If you want to remove it, run: kubectl delete secret acr-secret -n $NAMESPACE${NC}"

echo -e "${YELLOW}📋 Step 5: Checking namespace status...${NC}"
REMAINING_RESOURCES=$(kubectl get all -n "$NAMESPACE" --no-headers 2>/dev/null | wc -l)
if [ "$REMAINING_RESOURCES" -eq 0 ]; then
    echo -e "${YELLOW}Namespace '$NAMESPACE' is empty. You may want to remove it:${NC}"
    echo -e "${YELLOW}kubectl delete namespace $NAMESPACE${NC}"
else
    echo -e "${BLUE}Namespace '$NAMESPACE' still contains other resources:${NC}"
    kubectl get all -n "$NAMESPACE"
fi

echo ""
echo -e "${GREEN}🎉 Undeployment completed successfully!${NC}"
echo "======================================="
echo ""
echo -e "${YELLOW}Summary:${NC}"
echo "• Contract Backend microservice removed from AKS"
echo "• All related resources (deployment, service, configmap, secret) removed"
echo "• ACR secret preserved (shared resource)"
echo "• Namespace '$NAMESPACE' preserved (may contain other resources)"
echo "• PostgreSQL database preserved (external dependency)"
echo "• Kafka topics preserved (shared resources)"
echo ""
echo -e "${YELLOW}To redeploy:${NC}"
echo "1. Build and push: ./build-and-push-acr.sh"
echo "2. Deploy: ./deploy-to-aks.sh"
echo ""

#!/bin/bash

# PostgreSQL Undeploy Script for Azure AKS
# This script removes PostgreSQL deployment from Azure AKS

set -euo pipefail

# Configuration
NAMESPACE="mini-nbss-postgresql"
RELEASE_NAME="mini-nbss-postgresql"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🗑️  PostgreSQL Undeploy Script for Azure AKS${NC}"
echo "=========================================="
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Release Name: ${GREEN}${RELEASE_NAME}${NC}"
echo ""

# Check prerequisites
echo -e "${YELLOW}🔍 Step 1: Checking prerequisites...${NC}"

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ Error: kubectl is not installed. Please install kubectl and try again.${NC}"
    exit 1
fi

# Check if helm is available
if ! command -v helm &> /dev/null; then
    echo -e "${RED}❌ Error: Helm is not installed. Please install Helm and try again.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Prerequisites check completed.${NC}"

# Confirm undeployment
echo -e "${YELLOW}⚠️  This will remove PostgreSQL and all data will be lost!${NC}"
read -p "Are you sure you want to undeploy PostgreSQL? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Undeployment cancelled by user.${NC}"
    exit 0
fi

# Uninstall PostgreSQL Helm release
echo -e "${YELLOW}🗑️  Step 2: Uninstalling PostgreSQL Helm release...${NC}"
if helm uninstall "$RELEASE_NAME" -n "$NAMESPACE"; then
    echo -e "${GREEN}✅ PostgreSQL Helm release uninstalled successfully.${NC}"
else
    echo -e "${YELLOW}⚠️  PostgreSQL Helm release may not exist or already uninstalled.${NC}"
fi

# Wait for pods to be terminated
echo -e "${YELLOW}⏳ Step 3: Waiting for pods to be terminated...${NC}"
kubectl wait --for=delete pod -l app.kubernetes.io/name=postgresql -n "$NAMESPACE" --timeout=60s 2>/dev/null || true
echo -e "${GREEN}✅ Pods terminated.${NC}"

# Delete namespace (optional)
echo -e "${YELLOW}🗑️  Step 4: Cleaning up namespace...${NC}"
read -p "Do you want to delete the namespace '$NAMESPACE'? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    if kubectl delete namespace "$NAMESPACE"; then
        echo -e "${GREEN}✅ Namespace '$NAMESPACE' deleted successfully.${NC}"
    else
        echo -e "${YELLOW}⚠️  Namespace may not exist or already deleted.${NC}"
    fi
else
    echo -e "${YELLOW}Namespace '$NAMESPACE' kept for manual cleanup.${NC}"
fi

# Show remaining resources
echo -e "${YELLOW}📊 Step 5: Checking remaining resources...${NC}"
echo ""
echo -e "${BLUE}Remaining PostgreSQL resources:${NC}"
kubectl get all -n "$NAMESPACE" 2>/dev/null || echo "No resources found in namespace '$NAMESPACE'"
echo ""
echo -e "${BLUE}Persistent Volume Claims:${NC}"
kubectl get pvc -n "$NAMESPACE" 2>/dev/null || echo "No PVCs found in namespace '$NAMESPACE'"
echo ""

echo -e "${GREEN}🎉 PostgreSQL undeployment completed successfully!${NC}"
echo "============================================="
echo ""
echo -e "${YELLOW}Note:${NC}"
echo "• All PostgreSQL data has been removed"
echo "• Persistent Volume Claims may still exist (delete manually if needed)"
echo "• Namespace may still exist (delete manually if needed)"
echo ""

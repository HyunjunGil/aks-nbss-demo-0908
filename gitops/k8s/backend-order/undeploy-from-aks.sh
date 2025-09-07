#!/bin/bash

# GitOps Order Backend AKS Undeployment Script
# This script removes the Order Backend microservice using GitOps methodology

set -euo pipefail

# Configuration
NAMESPACE="mini-nbss"
APP_NAME="backend-order"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🗑️  GitOps Order Backend AKS Undeployment${NC}"
echo "==============================================="
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Application: ${GREEN}${APP_NAME}${NC}"
echo -e "Script Directory: ${GREEN}${SCRIPT_DIR}${NC}"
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

# Change to script directory
cd "$SCRIPT_DIR"

# Confirmation prompt
echo -e "${YELLOW}⚠️  This will remove all Order Backend resources from the cluster.${NC}"
echo -e "${YELLOW}   This action follows GitOps principles and is reversible.${NC}"
echo -e "${YELLOW}   Kafka topics and data will be preserved.${NC}"
read -p "Are you sure you want to continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Aborted by user.${NC}"
    exit 0
fi

# Show current status
echo -e "${YELLOW}📊 Step 1: Current deployment status...${NC}"
if kubectl get deployment "$APP_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${BLUE}Current deployment:${NC}"
    kubectl get deployment "$APP_NAME" -n "$NAMESPACE" -o wide
    echo ""
    echo -e "${BLUE}Current pods:${NC}"
    kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME" -o wide
    echo ""
    echo -e "${BLUE}Current service:${NC}"
    kubectl get service "$APP_NAME" -n "$NAMESPACE" -o wide
    echo ""
else
    echo -e "${YELLOW}No deployment found for '$APP_NAME' in namespace '$NAMESPACE'.${NC}"
fi

# Graceful shutdown - scale down first to allow Kafka consumers to disconnect properly
echo -e "${YELLOW}⬇️  Step 2: Gracefully scaling down deployment...${NC}"
if kubectl get deployment "$APP_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    kubectl scale deployment "$APP_NAME" -n "$NAMESPACE" --replicas=0
    echo -e "${GREEN}✅ Deployment scaled to 0 replicas.${NC}"
    
    # Wait for pods to terminate gracefully (important for Kafka consumers)
    echo -e "${YELLOW}⏳ Waiting for pods to terminate gracefully (allowing Kafka consumers to disconnect)...${NC}"
    kubectl wait --for=delete pod -l app="$APP_NAME" -n "$NAMESPACE" --timeout=90s || true
    echo -e "${GREEN}✅ Pods terminated.${NC}"
else
    echo -e "${YELLOW}No deployment to scale down.${NC}"
fi

# Remove resources using GitOps approach
echo -e "${YELLOW}🗑️  Step 3: Removing GitOps resources...${NC}"
if kubectl delete -k . --ignore-not-found=true --wait=true; then
    echo -e "${GREEN}✅ GitOps resources removed successfully.${NC}"
else
    echo -e "${YELLOW}⚠️  Some resources may not have been found or already removed.${NC}"
fi

# Verify resource removal
echo -e "${YELLOW}✅ Step 4: Verifying resource removal...${NC}"

# Check deployment
if kubectl get deployment "$APP_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  Deployment still exists (may be terminating).${NC}"
else
    echo -e "${GREEN}✅ Deployment removed.${NC}"
fi

# Check pods
REMAINING_PODS=$(kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME" --no-headers 2>/dev/null | wc -l)
if [ "$REMAINING_PODS" -gt 0 ]; then
    echo -e "${YELLOW}⚠️  $REMAINING_PODS pod(s) still terminating.${NC}"
    kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME"
else
    echo -e "${GREEN}✅ All pods removed.${NC}"
fi

# Check service
if kubectl get service "$APP_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  Service still exists (may be terminating).${NC}"
else
    echo -e "${GREEN}✅ Service removed.${NC}"
fi

# Check configmap
if kubectl get configmap "$APP_NAME-config" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  ConfigMap still exists (may be terminating).${NC}"
else
    echo -e "${GREEN}✅ ConfigMap removed.${NC}"
fi

# Check secret (app-specific, not ACR secret)
if kubectl get secret "$APP_NAME-secret" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  Secret still exists (may be terminating).${NC}"
else
    echo -e "${GREEN}✅ Secret removed.${NC}"
fi

# Check serviceaccount
if kubectl get serviceaccount "$APP_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  ServiceAccount still exists (may be terminating).${NC}"
else
    echo -e "${GREEN}✅ ServiceAccount removed.${NC}"
fi

# ACR secret status
echo -e "${YELLOW}🔐 Step 5: ACR secret status...${NC}"
if kubectl get secret acr-secret -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${BLUE}✅ ACR secret preserved (shared resource).${NC}"
    echo -e "${YELLOW}   To remove: kubectl delete secret acr-secret -n $NAMESPACE${NC}"
else
    echo -e "${YELLOW}⚠️  ACR secret not found (may have been removed separately).${NC}"
fi

# Kafka status
echo -e "${YELLOW}📡 Step 6: Kafka integration status...${NC}"
if kubectl get pods -n mini-nbss-kafka | grep -q kafka; then
    echo -e "${BLUE}✅ Kafka cluster preserved (shared resource).${NC}"
    echo -e "${YELLOW}   Topic 'mininbss-orders-topic' and data preserved for other services.${NC}"
    # Check if topic still exists
    if kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh --bootstrap-server localhost:9092 --list | grep -q mininbss-orders-topic; then
        echo -e "${BLUE}✅ Kafka topic 'mininbss-orders-topic' preserved.${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Kafka not found (may not be deployed or removed separately).${NC}"
fi

# Namespace status
echo -e "${YELLOW}📋 Step 7: Namespace status...${NC}"
REMAINING_RESOURCES=$(kubectl get all -n "$NAMESPACE" --no-headers 2>/dev/null | wc -l)
if [ "$REMAINING_RESOURCES" -eq 0 ]; then
    echo -e "${YELLOW}Namespace '$NAMESPACE' is empty.${NC}"
    echo -e "${YELLOW}To remove namespace: kubectl delete namespace $NAMESPACE${NC}"
else
    echo -e "${BLUE}Namespace '$NAMESPACE' contains $REMAINING_RESOURCES other resource(s):${NC}"
    kubectl get all -n "$NAMESPACE" 2>/dev/null | head -10
    if [ "$REMAINING_RESOURCES" -gt 10 ]; then
        echo "... and $((REMAINING_RESOURCES - 10)) more resources"
    fi
fi

echo ""
echo -e "${GREEN}🎉 GitOps undeployment completed successfully!${NC}"
echo "================================================="
echo ""
echo -e "${YELLOW}GitOps Principles Applied:${NC}"
echo "• ✅ Declarative removal (kubectl delete -k)"
echo "• ✅ Graceful shutdown (scale to 0 first)"
echo "• ✅ Comprehensive verification"
echo "• ✅ Preserved shared resources (ACR secret, Kafka)"
echo "• ✅ Reproducible operations"
echo ""
echo -e "${YELLOW}Summary:${NC}"
echo "• Order Backend microservice removed from AKS"
echo "• All application-specific resources removed"
echo "• Shared resources preserved (ACR secret, namespace, Kafka)"
echo "• Event-driven architecture components preserved"
echo "• Deployment can be restored by running ./deploy-to-aks.sh"
echo ""
echo -e "${YELLOW}To redeploy the application:${NC}"
echo "1. Ensure image is available: cd ../../../backend-order && ./build-and-push-acr.sh"
echo "2. Deploy using GitOps: ./deploy-to-aks.sh"
echo ""
echo -e "${YELLOW}To completely clean up:${NC}"
echo "• Remove ACR secret: kubectl delete secret acr-secret -n $NAMESPACE"
echo "• Remove namespace: kubectl delete namespace $NAMESPACE"
echo "• Remove Kafka topic: kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh --bootstrap-server localhost:9092 --delete --topic mininbss-orders-topic"
echo ""

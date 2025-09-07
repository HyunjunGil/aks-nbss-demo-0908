#!/bin/bash

# Contract Backend AKS Deployment Script
# This script deploys the Contract Backend microservice to Azure AKS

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

echo -e "${BLUE}🚀 Contract Backend AKS Deployment Script${NC}"
echo "=============================================="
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

echo -e "${YELLOW}🔐 Step 1: Checking ACR secret...${NC}"
if ! kubectl get secret acr-secret -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: ACR secret not found in namespace '$NAMESPACE'.${NC}"
    echo -e "${YELLOW}Please run './create-acr-secret.sh' first.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ ACR secret found.${NC}"

echo -e "${YELLOW}📦 Step 2: Applying Kubernetes manifests...${NC}"
if ! kubectl apply -k "$GITOPS_DIR"; then
    echo -e "${RED}❌ Error: Failed to apply Kubernetes manifests.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Kubernetes manifests applied successfully.${NC}"

echo -e "${YELLOW}⏳ Step 3: Waiting for deployment to be ready...${NC}"
if ! kubectl wait --for=condition=available --timeout=420s deployment/"$APP_NAME" -n "$NAMESPACE"; then
    echo -e "${RED}❌ Error: Deployment did not become ready within 7 minutes.${NC}"
    echo -e "${YELLOW}Checking pod status...${NC}"
    kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME"
    echo -e "${YELLOW}Checking pod logs...${NC}"
    kubectl logs -n "$NAMESPACE" -l app="$APP_NAME" --tail=50
    exit 1
fi
echo -e "${GREEN}✅ Deployment is ready.${NC}"

echo -e "${YELLOW}🏥 Step 4: Checking health endpoints...${NC}"
sleep 15  # Give the application a moment to fully start

# Get pod name
POD_NAME=$(kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME" -o jsonpath='{.items[0].metadata.name}')
if [ -z "$POD_NAME" ]; then
    echo -e "${RED}❌ Error: Could not find pod for application '$APP_NAME'.${NC}"
    exit 1
fi

echo -e "Pod Name: ${BLUE}${POD_NAME}${NC}"

# Check liveness probe
echo -e "${YELLOW}Checking liveness probe...${NC}"
if kubectl exec -n "$NAMESPACE" "$POD_NAME" -- curl -f http://localhost:8080/contract/actuator/health/liveness > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Liveness probe is healthy.${NC}"
else
    echo -e "${RED}❌ Liveness probe failed.${NC}"
fi

# Check readiness probe
echo -e "${YELLOW}Checking readiness probe...${NC}"
if kubectl exec -n "$NAMESPACE" "$POD_NAME" -- curl -f http://localhost:8080/contract/actuator/health/readiness > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Readiness probe is healthy.${NC}"
else
    echo -e "${RED}❌ Readiness probe failed.${NC}"
fi

echo -e "${YELLOW}📊 Step 5: Deployment summary...${NC}"
echo ""
echo -e "${BLUE}Deployment Status:${NC}"
kubectl get deployment "$APP_NAME" -n "$NAMESPACE"
echo ""
echo -e "${BLUE}Pod Status:${NC}"
kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME"
echo ""
echo -e "${BLUE}Service Status:${NC}"
kubectl get service "$APP_NAME" -n "$NAMESPACE"
echo ""

echo -e "${GREEN}🎉 Deployment completed successfully!${NC}"
echo "====================================="
echo ""
echo -e "${YELLOW}Useful commands:${NC}"
echo "• View logs: kubectl logs -n $NAMESPACE -l app=$APP_NAME -f"
echo "• Port forward: kubectl port-forward -n $NAMESPACE svc/$APP_NAME 8080:8080"
echo "• Check health: curl http://localhost:8080/contract/actuator/health"
echo "• Swagger UI: http://localhost:8080/contract/swagger-ui.html"
echo ""
echo -e "${YELLOW}Health Endpoints:${NC}"
echo "• Liveness: http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health/liveness"
echo "• Readiness: http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health/readiness"
echo "• Health: http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health"
echo ""
echo -e "${YELLOW}PostgreSQL Integration:${NC}"
echo "• Database URL: postgresql.mini-nbss-postgresql.svc.cluster.local:5432/mininbss4"
echo "• Connection Status: Check health endpoint for database connectivity"
echo ""
echo -e "${YELLOW}Kafka Consumer Integration:${NC}"
echo "• Bootstrap Servers: kafka.mini-nbss-kafka.svc.cluster.local:9092"
echo "• Orders Topic: mininbss-orders-topic"
echo "• Consumer Group: contract-service-group"
echo ""

#!/bin/bash

# GitOps Order Backend AKS Deployment Script
# This script deploys the Order Backend microservice using GitOps methodology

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

echo -e "${BLUE}🚀 GitOps Order Backend AKS Deployment${NC}"
echo "==========================================="
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Application: ${GREEN}${APP_NAME}${NC}"
echo -e "Script Directory: ${GREEN}${SCRIPT_DIR}${NC}"
echo ""

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ Error: kubectl is not installed. Please install kubectl and try again.${NC}"
    exit 1
fi

# Check if kustomize is available (usually comes with kubectl)
if ! kubectl version --client | grep -q "kustomize"; then
    echo -e "${YELLOW}⚠️  Warning: kustomize not found in kubectl. Trying standalone kustomize...${NC}"
    if ! command -v kustomize &> /dev/null; then
        echo -e "${RED}❌ Error: Neither kubectl kustomize nor standalone kustomize found.${NC}"
        echo -e "${YELLOW}Please install kustomize or use a newer version of kubectl.${NC}"
        exit 1
    fi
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

# Validate Kubernetes manifests
echo -e "${YELLOW}✅ Step 1: Validating Kubernetes manifests...${NC}"
cd "$SCRIPT_DIR"

# Check if all required files exist
REQUIRED_FILES=("namespace.yaml" "serviceaccount.yaml" "secret.yaml" "configmap.yaml" "deployment.yaml" "service.yaml" "kustomization.yaml")
for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -f "$file" ]; then
        echo -e "${RED}❌ Error: Required file '$file' not found.${NC}"
        exit 1
    fi
done
echo -e "${GREEN}✅ All required manifest files found.${NC}"

# Validate kustomization
echo -e "${YELLOW}Validating kustomization...${NC}"
if ! kubectl kustomize . > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Kustomization validation failed.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Kustomization validation successful.${NC}"

# Check ACR secret
echo -e "${YELLOW}🔐 Step 2: Checking ACR secret...${NC}"
if ! kubectl get secret acr-secret -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: ACR secret 'acr-secret' not found in namespace '$NAMESPACE'.${NC}"
    echo -e "${YELLOW}Please create the ACR secret first:${NC}"
    echo -e "${YELLOW}cd ../../../backend-order && ./create-acr-secret.sh${NC}"
    exit 1
fi
echo -e "${GREEN}✅ ACR secret found.${NC}"

# Check Kafka dependency (optional)
echo -e "${YELLOW}📡 Step 3: Checking Kafka connectivity...${NC}"
if kubectl get pods -n mini-nbss-kafka | grep -q kafka; then
    echo -e "${GREEN}✅ Kafka pods found in mini-nbss-kafka namespace.${NC}"
    # Test if Kafka topic exists
    if kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh --bootstrap-server localhost:9092 --list | grep -q mininbss-orders-topic; then
        echo -e "${GREEN}✅ Kafka topic 'mininbss-orders-topic' exists.${NC}"
    else
        echo -e "${YELLOW}⚠️  Kafka topic 'mininbss-orders-topic' not found. It will be auto-created.${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Kafka not found. Order service will attempt to connect when Kafka is available.${NC}"
fi

# Apply manifests using GitOps approach
echo -e "${YELLOW}📦 Step 4: Applying GitOps manifests...${NC}"
if ! kubectl apply -k .; then
    echo -e "${RED}❌ Error: Failed to apply GitOps manifests.${NC}"
    exit 1
fi
echo -e "${GREEN}✅ GitOps manifests applied successfully.${NC}"

# Wait for deployment rollout
echo -e "${YELLOW}⏳ Step 5: Waiting for deployment rollout...${NC}"
if ! kubectl rollout status deployment/"$APP_NAME" -n "$NAMESPACE" --timeout=420s; then
    echo -e "${RED}❌ Error: Deployment rollout failed or timed out.${NC}"
    echo -e "${YELLOW}Checking deployment status...${NC}"
    kubectl describe deployment "$APP_NAME" -n "$NAMESPACE"
    echo -e "${YELLOW}Checking pod logs...${NC}"
    kubectl logs -n "$NAMESPACE" -l app="$APP_NAME" --tail=50
    exit 1
fi
echo -e "${GREEN}✅ Deployment rollout completed successfully.${NC}"

# Verify health probes
echo -e "${YELLOW}🏥 Step 6: Verifying health probes...${NC}"
sleep 20  # Give the application time to fully start and connect to Kafka

# Get pod name
POD_NAME=$(kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
if [ -z "$POD_NAME" ]; then
    echo -e "${RED}❌ Error: Could not find pod for application '$APP_NAME'.${NC}"
    exit 1
fi

echo -e "Pod Name: ${BLUE}${POD_NAME}${NC}"

# Check pod readiness
if kubectl get pod "$POD_NAME" -n "$NAMESPACE" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' | grep -q "True"; then
    echo -e "${GREEN}✅ Pod is ready.${NC}"
else
    echo -e "${RED}❌ Pod is not ready.${NC}"
    kubectl describe pod "$POD_NAME" -n "$NAMESPACE"
fi

# Test health endpoints
echo -e "${YELLOW}Testing health endpoints...${NC}"

# Liveness probe
if kubectl exec -n "$NAMESPACE" "$POD_NAME" -- curl -f -s http://localhost:8083/order/actuator/health/liveness > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Liveness probe is healthy.${NC}"
else
    echo -e "${YELLOW}⚠️  Liveness probe check failed (may still be starting up).${NC}"
fi

# Readiness probe
if kubectl exec -n "$NAMESPACE" "$POD_NAME" -- curl -f -s http://localhost:8083/order/actuator/health/readiness > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Readiness probe is healthy.${NC}"
else
    echo -e "${YELLOW}⚠️  Readiness probe check failed (may still be starting up).${NC}"
fi

# Display deployment summary
echo -e "${YELLOW}📊 Step 7: Deployment summary...${NC}"
echo ""
echo -e "${BLUE}Deployment Status:${NC}"
kubectl get deployment "$APP_NAME" -n "$NAMESPACE" -o wide
echo ""
echo -e "${BLUE}Pod Status:${NC}"
kubectl get pods -n "$NAMESPACE" -l app="$APP_NAME" -o wide
echo ""
echo -e "${BLUE}Service Status:${NC}"
kubectl get service "$APP_NAME" -n "$NAMESPACE" -o wide
echo ""
echo -e "${BLUE}ConfigMap Status:${NC}"
kubectl get configmap -n "$NAMESPACE" -l app="$APP_NAME"
echo ""
echo -e "${BLUE}Secret Status:${NC}"
kubectl get secret -n "$NAMESPACE" -l app="$APP_NAME"
echo ""

echo -e "${GREEN}🎉 GitOps deployment completed successfully!${NC}"
echo "=============================================="
echo ""
echo -e "${YELLOW}GitOps Principles Applied:${NC}"
echo "• ✅ Declarative configuration (Kubernetes YAML)"
echo "• ✅ Version controlled (stored in Git repository)"
echo "• ✅ Automated deployment (kubectl apply -k)"
echo "• ✅ Observable (comprehensive health checks)"
echo "• ✅ Reproducible (idempotent operations)"
echo ""
echo -e "${YELLOW}Useful Commands:${NC}"
echo "• View logs: kubectl logs -n $NAMESPACE -l app=$APP_NAME -f"
echo "• Port forward: kubectl port-forward -n $NAMESPACE svc/$APP_NAME 8083:8083"
echo "• Check health: curl http://localhost:8083/order/actuator/health"
echo "• Swagger UI: http://localhost:8083/order/swagger-ui.html"
echo "• Scale replicas: kubectl scale deployment $APP_NAME -n $NAMESPACE --replicas=2"
echo ""
echo -e "${YELLOW}Internal Service Endpoints:${NC}"
echo "• Service URL: http://backend-order.mini-nbss.svc.cluster.local:8083"
echo "• Health: http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/health"
echo "• Liveness: http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/health/liveness"
echo "• Readiness: http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/health/readiness"
echo ""
echo -e "${YELLOW}Kafka Integration:${NC}"
echo "• Bootstrap Servers: kafka.mini-nbss-kafka.svc.cluster.local:9092"
echo "• Orders Topic: mininbss-orders-topic"
echo "• Consumer Group: order-service-group"
echo ""

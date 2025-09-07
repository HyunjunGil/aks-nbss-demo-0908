#!/bin/bash

# Kafka GitOps Undeployment Script for Azure AKS
# This script removes Apache Kafka deployment from Azure AKS

set -euo pipefail

# Configuration
NAMESPACE="mini-nbss-kafka"
RELEASE_NAME="kafka"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🗑️  Kafka GitOps Undeployment for Azure AKS${NC}"
echo "============================================="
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

echo -e "${GREEN}✅ Prerequisites check completed.${NC}"

# Check if namespace exists
echo -e "${YELLOW}📋 Step 2: Checking namespace...${NC}"
if ! kubectl get namespace "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  Namespace '$NAMESPACE' does not exist. Nothing to undeploy.${NC}"
    exit 0
fi

# Show current deployment status
echo -e "${YELLOW}📊 Step 3: Current deployment status...${NC}"
if helm list -n "$NAMESPACE" | grep -q "$RELEASE_NAME"; then
    echo -e "${BLUE}Current Helm release:${NC}"
    helm list -n "$NAMESPACE"
    echo ""
    echo -e "${BLUE}Current pods:${NC}"
    kubectl get pods -n "$NAMESPACE" -o wide
    echo ""
    echo -e "${BLUE}Current services:${NC}"
    kubectl get services -n "$NAMESPACE"
    echo ""
    echo -e "${BLUE}Current PVCs:${NC}"
    kubectl get pvc -n "$NAMESPACE"
    echo ""
    
    # Show topics before deletion
    echo -e "${BLUE}Current topics (including mininbss-orders-topic):${NC}"
    KAFKA_POD=$(kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=kafka -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
    if [ -n "$KAFKA_POD" ]; then
        if kubectl get secret kafka-user-passwords -n "$NAMESPACE" > /dev/null 2>&1; then
            # With authentication
            CLIENT_PASSWORD=$(kubectl get secret kafka-user-passwords -n "$NAMESPACE" -o jsonpath='{.data.client-passwords}' | base64 -d | cut -d , -f 1 2>/dev/null || echo "")
            if [ -n "$CLIENT_PASSWORD" ]; then
                kubectl run temp-topic-lister --restart='Never' --image docker.io/bitnami/kafka:4.0.0-debian-12-r10 --namespace "$NAMESPACE" --command -- sleep 30 > /dev/null 2>&1
                kubectl wait --for=condition=ready pod/temp-topic-lister -n "$NAMESPACE" --timeout=30s > /dev/null 2>&1
                kubectl exec -n "$NAMESPACE" temp-topic-lister -- bash -c "cat > /tmp/client.properties << EOF
security.protocol=SASL_PLAINTEXT
sasl.mechanism=SCRAM-SHA-256
sasl.jaas.config=org.apache.kafka.common.security.scram.ScramLoginModule required username=\"user1\" password=\"$CLIENT_PASSWORD\";
EOF" > /dev/null 2>&1
                kubectl exec -n "$NAMESPACE" temp-topic-lister -- kafka-topics.sh --bootstrap-server kafka."$NAMESPACE".svc.cluster.local:9092 --command-config /tmp/client.properties --list 2>/dev/null || echo "Could not list topics"
                kubectl delete pod temp-topic-lister -n "$NAMESPACE" > /dev/null 2>&1 || true
            fi
        else
            # Without authentication
            kubectl exec -n "$NAMESPACE" "$KAFKA_POD" -- kafka-topics.sh --bootstrap-server localhost:9092 --list 2>/dev/null || echo "Could not list topics"
        fi
    fi
    echo ""
else
    echo -e "${YELLOW}⚠️  Kafka release '$RELEASE_NAME' not found in namespace '$NAMESPACE'.${NC}"
    echo -e "${YELLOW}Checking for any remaining resources...${NC}"
    kubectl get all -n "$NAMESPACE" 2>/dev/null || echo "No resources found."
fi

# Confirmation prompt
echo -e "${YELLOW}⚠️  This will remove all Kafka resources including persistent data.${NC}"
echo -e "${RED}   All Kafka topics (including mininbss-orders-topic) and messages will be permanently lost!${NC}"
read -p "Are you sure you want to continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Aborted by user.${NC}"
    exit 0
fi

# Uninstall Helm release
echo -e "${YELLOW}🗑️  Step 4: Uninstalling Helm release...${NC}"
if helm list -n "$NAMESPACE" | grep -q "$RELEASE_NAME"; then
    if helm uninstall "$RELEASE_NAME" -n "$NAMESPACE" --wait --timeout=5m; then
        echo -e "${GREEN}✅ Helm release uninstalled successfully.${NC}"
    else
        echo -e "${RED}❌ Error: Failed to uninstall Helm release.${NC}"
        echo -e "${YELLOW}Continuing with manual cleanup...${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Helm release not found, skipping.${NC}"
fi

# Wait for pods to terminate
echo -e "${YELLOW}⏳ Step 5: Waiting for pods to terminate...${NC}"
TIMEOUT=120
COUNTER=0
while kubectl get pods -n "$NAMESPACE" --no-headers 2>/dev/null | grep -q .; do
    if [ $COUNTER -ge $TIMEOUT ]; then
        echo -e "${YELLOW}⚠️  Timeout reached. Some pods may still be terminating.${NC}"
        kubectl get pods -n "$NAMESPACE"
        break
    fi
    echo -e "${YELLOW}Waiting for pods to terminate... ($COUNTER/$TIMEOUT seconds)${NC}"
    sleep 5
    COUNTER=$((COUNTER + 5))
done

echo -e "${GREEN}✅ Pods terminated.${NC}"

# Handle persistent volume claims
echo -e "${YELLOW}💾 Step 6: Handling persistent volume claims...${NC}"
PVC_COUNT=$(kubectl get pvc -n "$NAMESPACE" --no-headers 2>/dev/null | wc -l)
if [ "$PVC_COUNT" -gt 0 ]; then
    echo -e "${BLUE}Found $PVC_COUNT PVC(s):${NC}"
    kubectl get pvc -n "$NAMESPACE"
    echo ""
    echo -e "${YELLOW}⚠️  Persistent Volume Claims contain Kafka data including mininbss-orders-topic.${NC}"
    read -p "Do you want to delete PVCs and lose all data? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if kubectl delete pvc --all -n "$NAMESPACE" --wait=true --timeout=60s; then
            echo -e "${GREEN}✅ All PVCs deleted.${NC}"
        else
            echo -e "${YELLOW}⚠️  Some PVCs may still be deleting.${NC}"
        fi
    else
        echo -e "${BLUE}PVCs preserved. Data will be available if Kafka is redeployed.${NC}"
        echo -e "${BLUE}This includes the mininbss-orders-topic data.${NC}"
    fi
else
    echo -e "${BLUE}No PVCs found.${NC}"
fi

# Clean up any remaining resources
echo -e "${YELLOW}🧹 Step 7: Cleaning up remaining resources...${NC}"
# Delete any remaining services
kubectl delete services --all -n "$NAMESPACE" --ignore-not-found=true --wait=true --timeout=30s || true

# Delete any remaining configmaps
kubectl delete configmaps --all -n "$NAMESPACE" --ignore-not-found=true --wait=true --timeout=30s || true

# Delete any remaining secrets (except default service account token)
kubectl delete secrets -l "app.kubernetes.io/name=kafka" -n "$NAMESPACE" --ignore-not-found=true --wait=true --timeout=30s || true
kubectl delete secrets -l "app.kubernetes.io/name=zookeeper" -n "$NAMESPACE" --ignore-not-found=true --wait=true --timeout=30s || true

# Delete any remaining service accounts
kubectl delete serviceaccounts -l "app.kubernetes.io/name=kafka" -n "$NAMESPACE" --ignore-not-found=true --wait=true --timeout=30s || true
kubectl delete serviceaccounts -l "app.kubernetes.io/name=zookeeper" -n "$NAMESPACE" --ignore-not-found=true --wait=true --timeout=30s || true

echo -e "${GREEN}✅ Resource cleanup completed.${NC}"

# Handle namespace
echo -e "${YELLOW}📋 Step 8: Handling namespace...${NC}"
REMAINING_RESOURCES=$(kubectl get all -n "$NAMESPACE" --no-headers 2>/dev/null | wc -l)
if [ "$REMAINING_RESOURCES" -eq 0 ]; then
    echo -e "${YELLOW}Namespace '$NAMESPACE' is empty.${NC}"
    read -p "Do you want to delete the namespace? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if kubectl delete namespace "$NAMESPACE" --wait=true --timeout=60s; then
            echo -e "${GREEN}✅ Namespace deleted successfully.${NC}"
        else
            echo -e "${YELLOW}⚠️  Namespace deletion may still be in progress.${NC}"
        fi
    else
        echo -e "${BLUE}Namespace preserved.${NC}"
    fi
else
    echo -e "${BLUE}Namespace '$NAMESPACE' contains $REMAINING_RESOURCES other resource(s):${NC}"
    kubectl get all -n "$NAMESPACE" 2>/dev/null | head -10
    if [ "$REMAINING_RESOURCES" -gt 10 ]; then
        echo "... and $((REMAINING_RESOURCES - 10)) more resources"
    fi
    echo -e "${BLUE}Namespace preserved due to remaining resources.${NC}"
fi

# Remove Helm repository (optional)
echo -e "${YELLOW}📦 Step 9: Helm repository cleanup...${NC}"
read -p "Do you want to remove the Bitnami Helm repository? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    if helm repo remove bitnami; then
        echo -e "${GREEN}✅ Bitnami repository removed.${NC}"
    else
        echo -e "${YELLOW}⚠️  Repository removal failed or repository not found.${NC}"
    fi
else
    echo -e "${BLUE}Bitnami repository preserved.${NC}"
fi

echo ""
echo -e "${GREEN}🎉 Kafka undeployment completed!${NC}"
echo "====================================="
echo ""
echo -e "${YELLOW}Summary:${NC}"
echo "• Kafka Helm release uninstalled"
echo "• All pods and services removed"
echo "• mininbss-orders-topic removed (if PVCs were deleted)"
echo "• PVCs handled according to user choice"
echo "• Namespace handled according to user choice"
echo ""
echo -e "${YELLOW}To redeploy Kafka:${NC}"
echo "./deploy-kafka.sh"
echo ""
echo -e "${YELLOW}Note:${NC}"
echo "If PVCs were preserved, redeploying Kafka will restore previous data including mininbss-orders-topic."
echo "If PVCs were deleted, redeploying will start with a fresh Kafka installation and recreate mininbss-orders-topic."
echo ""
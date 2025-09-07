#!/bin/bash

# Kafka GitOps Deployment Script for Azure AKS
# This script deploys Apache Kafka using Helm Chart with minimal educational resources
# and creates the required mininbss-orders-topic

set -euo pipefail

# Configuration
NAMESPACE="mini-nbss-kafka"
RELEASE_NAME="kafka"
CHART_NAME="oci://registry-1.docker.io/bitnamicharts/kafka"
VALUES_FILE="kafka-values.yaml"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REQUIRED_TOPIC="mininbss-orders-topic"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 Kafka GitOps Deployment for Azure AKS${NC}"
echo "=========================================="
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Release Name: ${GREEN}${RELEASE_NAME}${NC}"
echo -e "Chart: ${GREEN}${CHART_NAME}${NC}"
echo -e "Values File: ${GREEN}${VALUES_FILE}${NC}"
echo -e "Required Topic: ${GREEN}${REQUIRED_TOPIC}${NC}"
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

# Check if values file exists
if [ ! -f "$SCRIPT_DIR/$VALUES_FILE" ]; then
    echo -e "${RED}❌ Error: Values file '$VALUES_FILE' not found in $SCRIPT_DIR${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Prerequisites check completed.${NC}"

# Change to script directory
cd "$SCRIPT_DIR"

# Create namespace
echo -e "${YELLOW}📋 Step 2: Creating namespace...${NC}"
if kubectl apply -f namespace.yaml; then
    echo -e "${GREEN}✅ Namespace created/updated successfully.${NC}"
else
    echo -e "${RED}❌ Error: Failed to create namespace.${NC}"
    exit 1
fi

# Add Bitnami Helm repository
echo -e "${YELLOW}📦 Step 3: Adding Bitnami Helm repository...${NC}"
if helm repo add bitnami https://charts.bitnami.com/bitnami; then
    echo -e "${GREEN}✅ Bitnami repository added.${NC}"
else
    echo -e "${YELLOW}⚠️  Repository may already exist, continuing...${NC}"
fi

# Update Helm repositories
echo -e "${YELLOW}🔄 Step 4: Updating Helm repositories...${NC}"
if helm repo update; then
    echo -e "${GREEN}✅ Helm repositories updated.${NC}"
else
    echo -e "${RED}❌ Error: Failed to update Helm repositories.${NC}"
    exit 1
fi

# Check if Kafka release already exists
echo -e "${YELLOW}🔍 Step 5: Checking existing Kafka release...${NC}"
if helm list -n "$NAMESPACE" | grep -q "$RELEASE_NAME"; then
    echo -e "${YELLOW}⚠️  Kafka release '$RELEASE_NAME' already exists.${NC}"
    read -p "Do you want to upgrade it? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        ACTION="upgrade"
        echo -e "${BLUE}Will upgrade existing release.${NC}"
    else
        echo -e "${YELLOW}Skipping deployment.${NC}"
        exit 0
    fi
else
    ACTION="install"
    echo -e "${BLUE}Will install new release.${NC}"
fi

# Deploy or upgrade Kafka
if [ "$ACTION" = "install" ]; then
    echo -e "${YELLOW}🚀 Step 6: Installing Kafka...${NC}"
else
    echo -e "${YELLOW}🚀 Step 6: Upgrading Kafka...${NC}"
fi

if [ "$ACTION" = "install" ]; then
    if helm install "$RELEASE_NAME" bitnami/kafka \
        --namespace "$NAMESPACE" \
        --values "$VALUES_FILE" \
        --wait \
        --timeout=10m; then
        echo -e "${GREEN}✅ Kafka installed successfully.${NC}"
    else
        echo -e "${RED}❌ Error: Kafka installation failed.${NC}"
        exit 1
    fi
else
    if helm upgrade "$RELEASE_NAME" bitnami/kafka \
        --namespace "$NAMESPACE" \
        --values "$VALUES_FILE" \
        --wait \
        --timeout=10m; then
        echo -e "${GREEN}✅ Kafka upgraded successfully.${NC}"
    else
        echo -e "${RED}❌ Error: Kafka upgrade failed.${NC}"
        exit 1
    fi
fi

# Wait for pods to be ready
echo -e "${YELLOW}⏳ Step 7: Waiting for Kafka pods to be ready...${NC}"
if kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=kafka -n "$NAMESPACE" --timeout=300s; then
    echo -e "${GREEN}✅ Kafka pods are ready.${NC}"
else
    echo -e "${RED}❌ Error: Kafka pods did not become ready within 5 minutes.${NC}"
    echo -e "${YELLOW}Checking pod status...${NC}"
    kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=kafka
    exit 1
fi

# Check Kafka architecture (KRaft vs Zookeeper)
echo -e "${YELLOW}🏗️  Step 8: Checking Kafka architecture...${NC}"
if kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=zookeeper --no-headers 2>/dev/null | grep -q .; then
    echo -e "${BLUE}✅ Kafka is running with Zookeeper (traditional mode).${NC}"
    KAFKA_MODE="zookeeper"
    # Verify Zookeeper pods
    if kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=zookeeper -n "$NAMESPACE" --timeout=180s; then
        echo -e "${GREEN}✅ Zookeeper pods are ready.${NC}"
    else
        echo -e "${RED}❌ Error: Zookeeper pods did not become ready.${NC}"
        kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=zookeeper
    fi
else
    echo -e "${BLUE}✅ Kafka is running in KRaft mode (no Zookeeper required).${NC}"
    KAFKA_MODE="kraft"
fi

# Display deployment status
echo -e "${YELLOW}📊 Step 9: Deployment status...${NC}"
echo ""
echo -e "${BLUE}Helm Release Status:${NC}"
helm status "$RELEASE_NAME" -n "$NAMESPACE"
echo ""
echo -e "${BLUE}Kafka Pods:${NC}"
kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=kafka -o wide
echo ""

if [ "$KAFKA_MODE" = "zookeeper" ]; then
    echo -e "${BLUE}Zookeeper Pods:${NC}"
    kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=zookeeper -o wide
    echo ""
else
    echo -e "${BLUE}Kafka Controllers (KRaft mode):${NC}"
    kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/component=kafka -o wide
    echo ""
fi

echo -e "${BLUE}Services:${NC}"
kubectl get services -n "$NAMESPACE"
echo ""
echo -e "${BLUE}Persistent Volume Claims:${NC}"
kubectl get pvc -n "$NAMESPACE"
echo ""

# Create required topic: mininbss-orders-topic
echo -e "${YELLOW}📝 Step 10: Creating required topic '${REQUIRED_TOPIC}'...${NC}"

# Get Kafka pod for topic management
KAFKA_POD=$(kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=kafka -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
if [ -z "$KAFKA_POD" ]; then
    # Try alternative label for KRaft mode
    KAFKA_POD=$(kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/component=kafka -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
fi
if [ -z "$KAFKA_POD" ]; then
    # Try controller label for newer charts
    KAFKA_POD=$(kubectl get pods -n "$NAMESPACE" | grep kafka-controller | head -1 | awk '{print $1}')
fi

if [ -n "$KAFKA_POD" ]; then
    echo -e "Using Kafka pod: ${BLUE}$KAFKA_POD${NC}"
    
    # Check if authentication is enabled
    if kubectl get secret kafka-user-passwords -n "$NAMESPACE" > /dev/null 2>&1; then
        echo -e "${YELLOW}SASL authentication detected, creating authenticated client...${NC}"
        
        # Get client password
        CLIENT_PASSWORD=$(kubectl get secret kafka-user-passwords -n "$NAMESPACE" -o jsonpath='{.data.client-passwords}' | base64 -d | cut -d , -f 1)
        
        # Create temporary client pod for topic management
        kubectl run kafka-topic-manager --restart='Never' --image docker.io/bitnami/kafka:4.0.0-debian-12-r10 --namespace "$NAMESPACE" --command -- sleep 60 > /dev/null 2>&1
        
        # Wait for pod to be ready
        kubectl wait --for=condition=ready pod/kafka-topic-manager -n "$NAMESPACE" --timeout=30s > /dev/null 2>&1
        
        # Create client configuration
        kubectl exec -n "$NAMESPACE" kafka-topic-manager -- bash -c "cat > /tmp/client.properties << EOF
security.protocol=SASL_PLAINTEXT
sasl.mechanism=SCRAM-SHA-256
sasl.jaas.config=org.apache.kafka.common.security.scram.ScramLoginModule required username=\"user1\" password=\"$CLIENT_PASSWORD\";
EOF"
        
        # Create the required topic
        if kubectl exec -n "$NAMESPACE" kafka-topic-manager -- kafka-topics.sh \
            --bootstrap-server kafka."$NAMESPACE".svc.cluster.local:9092 \
            --command-config /tmp/client.properties \
            --create \
            --topic "$REQUIRED_TOPIC" \
            --partitions 1 \
            --replication-factor 1 \
            --if-not-exists; then
            echo -e "${GREEN}✅ Topic '$REQUIRED_TOPIC' created successfully.${NC}"
        else
            echo -e "${YELLOW}⚠️  Topic creation failed or topic already exists.${NC}"
        fi
        
        # List all topics to verify
        echo -e "${YELLOW}📋 Current topics:${NC}"
        kubectl exec -n "$NAMESPACE" kafka-topic-manager -- kafka-topics.sh \
            --bootstrap-server kafka."$NAMESPACE".svc.cluster.local:9092 \
            --command-config /tmp/client.properties \
            --list || echo -e "${YELLOW}⚠️  Could not list topics${NC}"
        
        # Clean up topic manager pod
        kubectl delete pod kafka-topic-manager -n "$NAMESPACE" > /dev/null 2>&1 || true
        
    else
        echo -e "${YELLOW}No authentication detected, using direct connection...${NC}"
        
        # Create topic without authentication
        if kubectl exec -n "$NAMESPACE" "$KAFKA_POD" -- kafka-topics.sh \
            --bootstrap-server localhost:9092 \
            --create \
            --topic "$REQUIRED_TOPIC" \
            --partitions 1 \
            --replication-factor 1 \
            --if-not-exists; then
            echo -e "${GREEN}✅ Topic '$REQUIRED_TOPIC' created successfully.${NC}"
        else
            echo -e "${YELLOW}⚠️  Topic creation failed or topic already exists.${NC}"
        fi
        
        # List all topics to verify
        echo -e "${YELLOW}📋 Current topics:${NC}"
        kubectl exec -n "$NAMESPACE" "$KAFKA_POD" -- kafka-topics.sh \
            --bootstrap-server localhost:9092 \
            --list || echo -e "${YELLOW}⚠️  Could not list topics${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Could not find Kafka pod for topic creation.${NC}"
fi

echo ""
echo -e "${GREEN}🎉 Kafka deployment completed successfully!${NC}"
echo "============================================="
echo ""
echo -e "${YELLOW}Connection Information:${NC}"
echo "• Kafka Service: kafka.mini-nbss-kafka.svc.cluster.local:9092"
if [ "$KAFKA_MODE" = "zookeeper" ]; then
    echo "• Zookeeper Service: kafka-zookeeper.mini-nbss-kafka.svc.cluster.local:2181"
fi
echo ""
echo -e "${YELLOW}Created Topics:${NC}"
echo "• ${REQUIRED_TOPIC} (partitions: 1, replication-factor: 1)"
echo ""
echo -e "${YELLOW}Useful Commands:${NC}"
echo "• View Kafka logs: kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=kafka -f"
if [ "$KAFKA_MODE" = "zookeeper" ]; then
    echo "• View Zookeeper logs: kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=zookeeper -f"
fi
echo "• Port forward Kafka: kubectl port-forward -n $NAMESPACE svc/kafka 9092:9092"
echo "• Exec into Kafka pod: kubectl exec -it -n $NAMESPACE $KAFKA_POD -- /bin/bash"
echo ""
echo -e "${YELLOW}Test Kafka (with authentication if enabled):${NC}"
if kubectl get secret kafka-user-passwords -n "$NAMESPACE" > /dev/null 2>&1; then
    echo "# Create client pod with authentication"
    echo "kubectl run kafka-client --restart='Never' --image docker.io/bitnami/kafka:4.0.0-debian-12-r10 --namespace $NAMESPACE --command -- sleep infinity"
    echo ""
    echo "# Get password and create client.properties"
    echo "CLIENT_PASSWORD=\$(kubectl get secret kafka-user-passwords -n $NAMESPACE -o jsonpath='{.data.client-passwords}' | base64 -d | cut -d , -f 1)"
    echo "kubectl exec -n $NAMESPACE kafka-client -- bash -c \"cat > /tmp/client.properties << EOF"
    echo "security.protocol=SASL_PLAINTEXT"
    echo "sasl.mechanism=SCRAM-SHA-256"
    echo "sasl.jaas.config=org.apache.kafka.common.security.scram.ScramLoginModule required username=\\\"user1\\\" password=\\\"\$CLIENT_PASSWORD\\\";"
    echo "EOF\""
    echo ""
    echo "# Test topics"
    echo "kubectl exec -n $NAMESPACE kafka-client -- kafka-topics.sh --bootstrap-server kafka.$NAMESPACE.svc.cluster.local:9092 --command-config /tmp/client.properties --list"
else
    echo "kubectl exec -n $NAMESPACE $KAFKA_POD -- kafka-topics.sh --bootstrap-server localhost:9092 --list"
fi
echo ""
echo -e "${YELLOW}To undeploy:${NC}"
echo "./undeploy-kafka.sh"
echo ""
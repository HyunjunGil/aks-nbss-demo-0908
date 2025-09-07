#!/bin/bash

# Azure Event Hub Connectivity Test Script for AKS
# This script helps test connectivity from AKS to Azure Event Hub

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Azure Event Hub Connectivity Test ===${NC}"
echo ""

# Event Hub details
EVENT_HUB_NAMESPACE="eh-az01-sbox-poc-144.servicebus.windows.net"
EVENT_HUB_PORT="9093"
TOPIC_NAME="mininbss-orders-topic"

# Function to test DNS resolution
test_dns() {
    echo -e "${YELLOW}Testing DNS resolution for $EVENT_HUB_NAMESPACE...${NC}"
    if nslookup $EVENT_HUB_NAMESPACE > /dev/null 2>&1; then
        echo -e "${GREEN}✓ DNS resolution successful${NC}"
        return 0
    else
        echo -e "${RED}✗ DNS resolution failed${NC}"
        return 1
    fi
}

# Function to test network connectivity
test_connectivity() {
    echo -e "${YELLOW}Testing network connectivity to $EVENT_HUB_NAMESPACE:$EVENT_HUB_PORT...${NC}"
    if timeout 10 bash -c "cat < /dev/null > /dev/tcp/$EVENT_HUB_NAMESPACE/$EVENT_HUB_PORT" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Network connectivity successful${NC}"
        return 0
    else
        echo -e "${RED}✗ Network connectivity failed${NC}"
        echo "  This could be due to:"
        echo "  - Firewall restrictions"
        echo "  - Network security group rules"
        echo "  - AKS outbound connectivity issues"
        return 1
    fi
}

# Function to create a test pod for connectivity testing
create_test_pod() {
    echo -e "${YELLOW}Creating test pod for connectivity testing...${NC}"
    
    cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: eventhub-connectivity-test
  namespace: mini-nbss
  labels:
    app: connectivity-test
spec:
  restartPolicy: Never
  containers:
  - name: test
    image: busybox:latest
    command: ['sh', '-c']
    args:
    - |
      echo "Testing DNS resolution..."
      nslookup $EVENT_HUB_NAMESPACE
      echo ""
      echo "Testing port connectivity..."
      timeout 10 sh -c 'cat < /dev/null > /dev/tcp/$EVENT_HUB_NAMESPACE/$EVENT_HUB_PORT' && echo "Port $EVENT_HUB_PORT is open" || echo "Port $EVENT_HUB_PORT is closed or filtered"
      echo ""
      echo "Connectivity test completed"
      sleep 30
    env:
    - name: EVENT_HUB_NAMESPACE
      value: "$EVENT_HUB_NAMESPACE"
    - name: EVENT_HUB_PORT
      value: "$EVENT_HUB_PORT"
EOF
    
    echo -e "${GREEN}✓ Test pod created${NC}"
}

# Function to check test pod results
check_test_results() {
    echo -e "${YELLOW}Waiting for test pod to complete...${NC}"
    
    # Wait for pod to be ready
    kubectl wait --for=condition=Ready pod/eventhub-connectivity-test -n mini-nbss --timeout=60s
    
    # Wait a bit for the test to run
    sleep 5
    
    echo -e "${YELLOW}Test pod logs:${NC}"
    echo "----------------------------------------"
    kubectl logs eventhub-connectivity-test -n mini-nbss
    echo "----------------------------------------"
}

# Function to cleanup test pod
cleanup_test_pod() {
    echo -e "${YELLOW}Cleaning up test pod...${NC}"
    kubectl delete pod eventhub-connectivity-test -n mini-nbss --ignore-not-found=true
    echo -e "${GREEN}✓ Cleanup completed${NC}"
}

# Function to check backend-contract pod status
check_backend_contract_status() {
    echo -e "${YELLOW}Checking backend-contract pod status...${NC}"
    
    if kubectl get pods -n mini-nbss -l app=backend-contract &> /dev/null; then
        echo -e "${GREEN}Backend contract pods:${NC}"
        kubectl get pods -n mini-nbss -l app=backend-contract
        echo ""
        
        # Check logs for Kafka connection
        echo -e "${YELLOW}Recent logs (last 20 lines):${NC}"
        kubectl logs -n mini-nbss -l app=backend-contract --tail=20 | grep -i -E "(kafka|event|connection)" || echo "No Kafka-related logs found"
    else
        echo -e "${RED}✗ No backend-contract pods found${NC}"
    fi
}

# Main test execution
main() {
    echo "Event Hub Namespace: $EVENT_HUB_NAMESPACE"
    echo "Port: $EVENT_HUB_PORT"
    echo "Topic: $TOPIC_NAME"
    echo ""
    
    # Run local tests if not in Kubernetes
    if [[ -z "$KUBERNETES_SERVICE_HOST" ]]; then
        echo -e "${BLUE}Running local connectivity tests...${NC}"
        test_dns
        test_connectivity
        echo ""
    fi
    
    # Check if kubectl is available
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}kubectl not found. Skipping Kubernetes tests.${NC}"
        exit 1
    fi
    
    # Check if namespace exists
    if ! kubectl get namespace mini-nbss &> /dev/null; then
        echo -e "${RED}Namespace 'mini-nbss' not found. Please create it first.${NC}"
        exit 1
    fi
    
    echo -e "${BLUE}Running Kubernetes connectivity tests...${NC}"
    
    # Cleanup any existing test pod
    cleanup_test_pod
    
    # Create and run test pod
    create_test_pod
    check_test_results
    
    echo ""
    echo -e "${BLUE}Checking application status...${NC}"
    check_backend_contract_status
    
    echo ""
    echo -e "${GREEN}=== Test Summary ===${NC}"
    echo -e "${YELLOW}If connectivity tests pass but application fails:${NC}"
    echo "1. Check Event Hub connection string in secret"
    echo "2. Verify Event Hub topic exists: $TOPIC_NAME"
    echo "3. Check Event Hub access policies"
    echo "4. Review application logs for authentication errors"
    echo ""
    echo -e "${YELLOW}Common issues:${NC}"
    echo "• Event Hub firewall blocking AKS IP ranges"
    echo "• Invalid connection string format"
    echo "• Missing or incorrect SharedAccessKey"
    echo "• Topic does not exist in Event Hub"
    
    # Cleanup
    cleanup_test_pod
}

# Trap to ensure cleanup on exit
trap cleanup_test_pod EXIT

# Run main function
main "$@"

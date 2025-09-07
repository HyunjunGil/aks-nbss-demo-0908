#!/bin/bash

# Azure Event Hub Comprehensive Diagnostic Script
# This script performs a complete diagnosis of Event Hub connectivity issues

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔍 Azure Event Hub Comprehensive Diagnostic${NC}"
echo "============================================="
echo ""

# Configuration
EVENT_HUB_NAMESPACE="eh-az01-sbox-poc-144.servicebus.windows.net"
EVENT_HUB_PORT="9093"
TOPIC_NAME="mininbss-orders-topic"
CONSUMER_GROUP="contract-service-group"
SECRET_NAME="backend-contract-secret"
NAMESPACE="mini-nbss"
APP_NAME="backend-contract"

echo -e "${YELLOW}Event Hub Configuration:${NC}"
echo "• Namespace: $EVENT_HUB_NAMESPACE"
echo "• Port: $EVENT_HUB_PORT"
echo "• Topic: $TOPIC_NAME"
echo "• Consumer Group: $CONSUMER_GROUP"
echo ""

# Function to check step
check_step() {
    local step_name="$1"
    local command="$2"
    local success_msg="$3"
    local failure_msg="$4"
    
    echo -e "${YELLOW}Checking: $step_name${NC}"
    if eval "$command" &> /dev/null; then
        echo -e "${GREEN}✓ $success_msg${NC}"
        return 0
    else
        echo -e "${RED}✗ $failure_msg${NC}"
        return 1
    fi
}

echo -e "${BLUE}=== 1. Prerequisites Check ===${NC}"
echo ""

# Check kubectl
check_step "kubectl availability" "command -v kubectl" "kubectl is available" "kubectl not found - install kubectl"

# Check cluster connection
check_step "Kubernetes cluster connection" "kubectl cluster-info" "Connected to cluster" "Not connected to cluster - check kubeconfig"

# Check namespace
check_step "Namespace exists" "kubectl get namespace $NAMESPACE" "Namespace '$NAMESPACE' exists" "Namespace '$NAMESPACE' not found"

echo ""
echo -e "${BLUE}=== 2. Secret Analysis ===${NC}"
echo ""

if kubectl get secret $SECRET_NAME -n $NAMESPACE &> /dev/null; then
    echo -e "${GREEN}✓ Secret '$SECRET_NAME' exists${NC}"
    
    # Check PostgreSQL credentials
    PG_USER=$(kubectl get secret $SECRET_NAME -n $NAMESPACE -o jsonpath='{.data.SPRING_DATASOURCE_USERNAME}' | base64 -d 2>/dev/null || echo "")
    PG_PASS=$(kubectl get secret $SECRET_NAME -n $NAMESPACE -o jsonpath='{.data.SPRING_DATASOURCE_PASSWORD}' | base64 -d 2>/dev/null || echo "")
    
    if [ -n "$PG_USER" ] && [ -n "$PG_PASS" ]; then
        echo -e "${GREEN}✓ PostgreSQL credentials present${NC}"
    else
        echo -e "${RED}✗ PostgreSQL credentials missing or invalid${NC}"
    fi
    
    # Check Event Hub JAAS config
    JAAS_CONFIG=$(kubectl get secret $SECRET_NAME -n $NAMESPACE -o jsonpath='{.data.SPRING_KAFKA_SASL_JAAS_CONFIG}' | base64 -d 2>/dev/null || echo "")
    
    if [ -n "$JAAS_CONFIG" ]; then
        echo -e "${GREEN}✓ Event Hub JAAS config present${NC}"
        
        # Analyze JAAS config content
        if [[ "$JAAS_CONFIG" == *"YOUR_KEY_HERE"* ]]; then
            echo -e "${RED}✗ JAAS config contains placeholder 'YOUR_KEY_HERE'${NC}"
            echo -e "${YELLOW}  → This is the root cause of authentication failure!${NC}"
        elif [[ "$JAAS_CONFIG" == *"Endpoint=sb://"* ]]; then
            echo -e "${GREEN}✓ JAAS config contains Event Hub connection string${NC}"
            
            # Extract connection string for analysis
            CONN_STR=$(echo "$JAAS_CONFIG" | sed -n 's/.*password="\([^"]*\)".*/\1/p')
            if [ -n "$CONN_STR" ]; then
                # Validate connection string components
                if [[ "$CONN_STR" == *"SharedAccessKey="* ]]; then
                    KEY_PART=$(echo "$CONN_STR" | sed -n 's/.*SharedAccessKey=\([^;]*\).*/\1/p')
                    KEY_LENGTH=${#KEY_PART}
                    if [ $KEY_LENGTH -gt 40 ]; then
                        echo -e "${GREEN}✓ SharedAccessKey length: $KEY_LENGTH characters (valid)${NC}"
                    else
                        echo -e "${RED}✗ SharedAccessKey too short: $KEY_LENGTH characters${NC}"
                    fi
                else
                    echo -e "${RED}✗ SharedAccessKey not found in connection string${NC}"
                fi
                
                if [[ "$CONN_STR" == *"eh-az01-sbox-poc-144.servicebus.windows.net"* ]]; then
                    echo -e "${GREEN}✓ Correct Event Hub namespace in connection string${NC}"
                else
                    echo -e "${RED}✗ Wrong Event Hub namespace in connection string${NC}"
                fi
            fi
        else
            echo -e "${RED}✗ JAAS config doesn't contain valid Event Hub connection string${NC}"
        fi
    else
        echo -e "${RED}✗ Event Hub JAAS config missing${NC}"
    fi
else
    echo -e "${RED}✗ Secret '$SECRET_NAME' not found${NC}"
fi

echo ""
echo -e "${BLUE}=== 3. ConfigMap Analysis ===${NC}"
echo ""

if kubectl get configmap backend-contract-config -n $NAMESPACE &> /dev/null; then
    echo -e "${GREEN}✓ ConfigMap exists${NC}"
    
    # Check Event Hub bootstrap servers
    BOOTSTRAP_SERVERS=$(kubectl get configmap backend-contract-config -n $NAMESPACE -o jsonpath='{.data.SPRING_KAFKA_BOOTSTRAP_SERVERS}' 2>/dev/null || echo "")
    if [[ "$BOOTSTRAP_SERVERS" == "eh-az01-sbox-poc-144.servicebus.windows.net:9093" ]]; then
        echo -e "${GREEN}✓ Correct bootstrap servers: $BOOTSTRAP_SERVERS${NC}"
    else
        echo -e "${RED}✗ Wrong bootstrap servers: $BOOTSTRAP_SERVERS${NC}"
    fi
    
    # Check security protocol
    SECURITY_PROTOCOL=$(kubectl get configmap backend-contract-config -n $NAMESPACE -o jsonpath='{.data.SPRING_KAFKA_SECURITY_PROTOCOL}' 2>/dev/null || echo "")
    if [[ "$SECURITY_PROTOCOL" == "SASL_SSL" ]]; then
        echo -e "${GREEN}✓ Correct security protocol: $SECURITY_PROTOCOL${NC}"
    else
        echo -e "${RED}✗ Wrong security protocol: $SECURITY_PROTOCOL (should be SASL_SSL)${NC}"
    fi
    
    # Check SASL mechanism
    SASL_MECHANISM=$(kubectl get configmap backend-contract-config -n $NAMESPACE -o jsonpath='{.data.SPRING_KAFKA_SASL_MECHANISM}' 2>/dev/null || echo "")
    if [[ "$SASL_MECHANISM" == "PLAIN" ]]; then
        echo -e "${GREEN}✓ Correct SASL mechanism: $SASL_MECHANISM${NC}"
    else
        echo -e "${RED}✗ Wrong SASL mechanism: $SASL_MECHANISM (should be PLAIN)${NC}"
    fi
    
else
    echo -e "${RED}✗ ConfigMap not found${NC}"
fi

echo ""
echo -e "${BLUE}=== 4. Network Connectivity ===${NC}"
echo ""

# Test DNS resolution
echo -e "${YELLOW}Testing DNS resolution...${NC}"
if nslookup $EVENT_HUB_NAMESPACE &> /dev/null; then
    echo -e "${GREEN}✓ DNS resolution successful${NC}"
    IP_ADDRESS=$(nslookup $EVENT_HUB_NAMESPACE | grep -A1 "Name:" | grep "Address:" | awk '{print $2}' | head -1)
    if [ -n "$IP_ADDRESS" ]; then
        echo -e "${GREEN}  → Resolved to: $IP_ADDRESS${NC}"
    fi
else
    echo -e "${RED}✗ DNS resolution failed${NC}"
fi

# Test network connectivity
echo -e "${YELLOW}Testing network connectivity...${NC}"
if timeout 10 bash -c "cat < /dev/null > /dev/tcp/$EVENT_HUB_NAMESPACE/$EVENT_HUB_PORT" 2>/dev/null; then
    echo -e "${GREEN}✓ Network connectivity successful${NC}"
else
    echo -e "${RED}✗ Network connectivity failed${NC}"
    echo -e "${YELLOW}  → Check firewall/NSG rules for outbound *.servicebus.windows.net:9093${NC}"
fi

echo ""
echo -e "${BLUE}=== 5. Application Status ===${NC}"
echo ""

# Check deployment
if kubectl get deployment $APP_NAME -n $NAMESPACE &> /dev/null; then
    echo -e "${GREEN}✓ Deployment exists${NC}"
    
    # Check pod status
    POD_STATUS=$(kubectl get pods -n $NAMESPACE -l app=$APP_NAME -o jsonpath='{.items[0].status.phase}' 2>/dev/null || echo "")
    if [[ "$POD_STATUS" == "Running" ]]; then
        echo -e "${GREEN}✓ Pod is running${NC}"
    else
        echo -e "${RED}✗ Pod status: $POD_STATUS${NC}"
    fi
    
    # Check recent logs for Kafka errors
    echo -e "${YELLOW}Checking recent logs for Kafka errors...${NC}"
    KAFKA_ERRORS=$(kubectl logs -n $NAMESPACE -l app=$APP_NAME --tail=50 2>/dev/null | grep -i -E "(kafka|auth|connection|error)" | tail -3 || echo "No logs available")
    if [ -n "$KAFKA_ERRORS" ]; then
        echo -e "${YELLOW}Recent Kafka-related logs:${NC}"
        echo "$KAFKA_ERRORS"
    fi
else
    echo -e "${RED}✗ Deployment not found${NC}"
fi

echo ""
echo -e "${BLUE}=== 6. Azure Resources Check ===${NC}"
echo ""

if command -v az &> /dev/null && az account show &> /dev/null 2>&1; then
    echo -e "${GREEN}✓ Azure CLI available and logged in${NC}"
    
    # Check Event Hub namespace
    echo -e "${YELLOW}Checking Event Hub namespace...${NC}"
    if az eventhubs namespace show --name eh-az01-sbox-poc-144 --resource-group rg-az01-co001501-sbox-poc-144 &> /dev/null; then
        echo -e "${GREEN}✓ Event Hub namespace exists${NC}"
        
        # Check Event Hub topic
        echo -e "${YELLOW}Checking Event Hub topic...${NC}"
        if az eventhubs eventhub show --name $TOPIC_NAME --namespace-name eh-az01-sbox-poc-144 --resource-group rg-az01-co001501-sbox-poc-144 &> /dev/null; then
            echo -e "${GREEN}✓ Event Hub topic '$TOPIC_NAME' exists${NC}"
        else
            echo -e "${RED}✗ Event Hub topic '$TOPIC_NAME' not found${NC}"
        fi
        
        # Check access policy
        echo -e "${YELLOW}Checking access policy...${NC}"
        if az eventhubs namespace authorization-rule show --name RootManageSharedAccessKey --namespace-name eh-az01-sbox-poc-144 --resource-group rg-az01-co001501-sbox-poc-144 &> /dev/null; then
            echo -e "${GREEN}✓ RootManageSharedAccessKey policy exists${NC}"
        else
            echo -e "${RED}✗ RootManageSharedAccessKey policy not found${NC}"
        fi
    else
        echo -e "${RED}✗ Event Hub namespace not found${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Azure CLI not available - skipping Azure resource checks${NC}"
fi

echo ""
echo -e "${BLUE}=== Diagnosis Summary ===${NC}"
echo ""

# Provide specific recommendations based on findings
if [ -n "$JAAS_CONFIG" ] && [[ "$JAAS_CONFIG" == *"YOUR_KEY_HERE"* ]]; then
    echo -e "${RED}🚨 PRIMARY ISSUE: Placeholder connection string detected${NC}"
    echo ""
    echo -e "${YELLOW}SOLUTION:${NC}"
    echo "1. Get real Event Hub connection string:"
    echo "   az eventhubs namespace authorization-rule keys list \\"
    echo "     --resource-group rg-az01-co001501-sbox-poc-144 \\"
    echo "     --namespace-name eh-az01-sbox-poc-144 \\"
    echo "     --name RootManageSharedAccessKey \\"
    echo "     --query primaryConnectionString -o tsv"
    echo ""
    echo "2. Update secret:"
    echo "   ./setup-eventhub-secret.sh"
    echo ""
    echo "3. Restart application:"
    echo "   kubectl rollout restart deployment/$APP_NAME -n $NAMESPACE"
    
elif [ -z "$JAAS_CONFIG" ]; then
    echo -e "${RED}🚨 PRIMARY ISSUE: Missing Event Hub configuration${NC}"
    echo ""
    echo -e "${YELLOW}SOLUTION:${NC}"
    echo "1. Set up Event Hub secret:"
    echo "   ./setup-eventhub-secret.sh"
    
else
    echo -e "${GREEN}✓ Configuration appears correct${NC}"
    echo ""
    echo -e "${YELLOW}If still experiencing issues, check:${NC}"
    echo "• Network connectivity (firewall/NSG rules)"
    echo "• Event Hub topic exists"
    echo "• Connection string permissions"
    echo "• Application logs for detailed errors"
fi

echo ""
echo -e "${BLUE}=== Quick Fix Commands ===${NC}"
echo ""
echo "# Run automatic fix (if Azure CLI available):"
echo "./fix-eventhub-auth.sh"
echo ""
echo "# Manual setup:"
echo "./setup-eventhub-secret.sh"
echo ""
echo "# Test connectivity:"
echo "./test-eventhub-connectivity.sh"
echo ""
echo "# Monitor logs:"
echo "kubectl logs -n $NAMESPACE -l app=$APP_NAME -f | grep -i 'kafka\\|auth\\|event'"
echo ""

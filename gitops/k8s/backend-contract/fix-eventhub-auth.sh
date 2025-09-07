#!/bin/bash

# Azure Event Hub Authentication Fix Script
# This script helps diagnose and fix Event Hub authentication issues

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${RED}🚨 Azure Event Hub Authentication Issue Detected${NC}"
echo "=============================================================="
echo ""
echo -e "${YELLOW}Common symptoms:${NC}"
echo "• non-nullable field authBytes was serialized as null"
echo "• Connection terminated during authentication"
echo "• Bootstrap broker disconnected"
echo ""

# Check current secret
echo -e "${BLUE}=== Current Secret Analysis ===${NC}"
echo ""

if kubectl get secret backend-contract-secret -n mini-nbss &> /dev/null; then
    echo -e "${GREEN}✓ Secret exists${NC}"
    
    # Decode and analyze current JAAS config
    CURRENT_JAAS=$(kubectl get secret backend-contract-secret -n mini-nbss -o jsonpath='{.data.SPRING_KAFKA_SASL_JAAS_CONFIG}' | base64 -d)
    echo -e "${YELLOW}Current JAAS Config:${NC}"
    echo "$CURRENT_JAAS"
    echo ""
    
    if [[ "$CURRENT_JAAS" == *"YOUR_KEY_HERE"* ]]; then
        echo -e "${RED}❌ PROBLEM IDENTIFIED: Placeholder connection string detected!${NC}"
        echo -e "${YELLOW}The Event Hub connection string contains 'YOUR_KEY_HERE' which is invalid.${NC}"
        echo ""
    else
        echo -e "${GREEN}✓ Connection string appears to have real credentials${NC}"
    fi
else
    echo -e "${RED}❌ Secret not found${NC}"
    exit 1
fi

echo -e "${BLUE}=== Solution Steps ===${NC}"
echo ""
echo -e "${YELLOW}1. Get your actual Azure Event Hub connection string:${NC}"
echo "   az eventhubs namespace authorization-rule keys list \\"
echo "     --resource-group rg-az01-co001501-sbox-poc-144 \\"
echo "     --namespace-name eh-az01-sbox-poc-144 \\"
echo "     --name RootManageSharedAccessKey \\"
echo "     --query primaryConnectionString -o tsv"
echo ""

echo -e "${YELLOW}2. Run the Event Hub secret setup script:${NC}"
echo "   ./setup-eventhub-secret.sh"
echo ""

echo -e "${YELLOW}3. Test connectivity:${NC}"
echo "   ./test-eventhub-connectivity.sh"
echo ""

echo -e "${YELLOW}4. Restart the contract service:${NC}"
echo "   kubectl rollout restart deployment/backend-contract -n mini-nbss"
echo ""

echo -e "${BLUE}=== Event Hub Requirements ===${NC}"
echo ""
echo -e "${YELLOW}Your connection string should look like:${NC}"
echo "Endpoint=sb://eh-az01-sbox-poc-144.servicebus.windows.net/;"
echo "SharedAccessKeyName=RootManageSharedAccessKey;"
echo "SharedAccessKey=<actual-64-character-key>"
echo ""

echo -e "${YELLOW}Required Event Hub resources:${NC}"
echo "• Event Hub namespace: eh-az01-sbox-poc-144"
echo "• Event Hub topic: mininbss-orders-topic"
echo "• Access policy: RootManageSharedAccessKey (or custom policy with Send/Listen)"
echo ""

# Check if we can get the connection string automatically
echo -e "${BLUE}=== Attempting Automatic Fix ===${NC}"
echo ""

if command -v az &> /dev/null && az account show &> /dev/null 2>&1; then
    echo -e "${GREEN}✓ Azure CLI available and logged in${NC}"
    
    echo -e "${YELLOW}Attempting to retrieve Event Hub connection string...${NC}"
    
    CONNECTION_STRING=$(az eventhubs namespace authorization-rule keys list \
        --resource-group rg-az01-co001501-sbox-poc-144 \
        --namespace-name eh-az01-sbox-poc-144 \
        --name RootManageSharedAccessKey \
        --query primaryConnectionString -o tsv 2>/dev/null || echo "")
    
    if [ -n "$CONNECTION_STRING" ] && [[ "$CONNECTION_STRING" != *"ERROR"* ]]; then
        echo -e "${GREEN}✓ Retrieved Event Hub connection string${NC}"
        
        # Create SASL JAAS config
        SASL_JAAS_CONFIG="org.apache.kafka.common.security.plain.PlainLoginModule required username=\"\$ConnectionString\" password=\"$CONNECTION_STRING\";"
        
        # Encode for Kubernetes secret
        ENCODED_JAAS_CONFIG=$(echo -n "$SASL_JAAS_CONFIG" | base64 | tr -d '\n')
        
        # Update the secret
        echo -e "${YELLOW}Updating Kubernetes secret...${NC}"
        
        kubectl patch secret backend-contract-secret -n mini-nbss --type='json' -p="[{\"op\": \"replace\", \"path\": \"/data/SPRING_KAFKA_SASL_JAAS_CONFIG\", \"value\":\"$ENCODED_JAAS_CONFIG\"}]"
        
        echo -e "${GREEN}✅ Secret updated successfully!${NC}"
        
        # Restart deployment
        echo -e "${YELLOW}Restarting contract service...${NC}"
        kubectl rollout restart deployment/backend-contract -n mini-nbss
        
        echo -e "${GREEN}✅ Service restarted. Monitor logs with:${NC}"
        echo "kubectl logs -n mini-nbss -l app=backend-contract -f"
        
    else
        echo -e "${RED}❌ Could not retrieve connection string automatically${NC}"
        echo -e "${YELLOW}Please run ./setup-eventhub-secret.sh manually${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Azure CLI not available or not logged in${NC}"
    echo -e "${YELLOW}Please run ./setup-eventhub-secret.sh manually${NC}"
fi

echo ""
echo -e "${BLUE}=== Verification Commands ===${NC}"
echo ""
echo "# Check secret content:"
echo "kubectl get secret backend-contract-secret -n mini-nbss -o jsonpath='{.data.SPRING_KAFKA_SASL_JAAS_CONFIG}' | base64 -d"
echo ""
echo "# Monitor application logs:"
echo "kubectl logs -n mini-nbss -l app=backend-contract -f | grep -i 'kafka\\|event\\|auth'"
echo ""
echo "# Check pod status:"
echo "kubectl get pods -n mini-nbss -l app=backend-contract"
echo ""

echo -e "${GREEN}=== Next Steps ===${NC}"
echo "1. Verify the connection string is real (not placeholder)"
echo "2. Ensure Event Hub topic 'mininbss-orders-topic' exists"
echo "3. Check firewall/network security group rules"
echo "4. Monitor application logs for successful connection"
echo ""

#!/bin/bash

# Azure Event Hub Secret Setup Script for Backend Contract Service
# This script helps configure the Azure Event Hub connection string secret for AKS deployment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Azure Event Hub Secret Setup for Backend Contract ===${NC}"
echo ""

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}Error: kubectl is not installed or not in PATH${NC}"
    exit 1
fi

# Function to encode base64
encode_base64() {
    echo -n "$1" | base64 | tr -d '\n'
}

# Function to validate Event Hub connection string format
validate_connection_string() {
    local conn_str="$1"
    if [[ ! "$conn_str" =~ ^Endpoint=sb://.*\.servicebus\.windows\.net/;SharedAccessKeyName=.*;SharedAccessKey=.* ]]; then
        echo -e "${RED}Error: Invalid Event Hub connection string format${NC}"
        echo "Expected format: Endpoint=sb://<namespace>.servicebus.windows.net/;SharedAccessKeyName=<keyname>;SharedAccessKey=<key>"
        return 1
    fi
    
    # Check for placeholder values
    if [[ "$conn_str" == *"YOUR_KEY_HERE"* ]] || [[ "$conn_str" == *"<key>"* ]] || [[ "$conn_str" == *"<keyname>"* ]]; then
        echo -e "${RED}Error: Connection string contains placeholder values${NC}"
        echo "Please replace placeholders with actual values from Azure Portal"
        return 1
    fi
    
    # Validate key length (Azure Event Hub keys are typically 44+ characters)
    local key_part=$(echo "$conn_str" | sed -n 's/.*SharedAccessKey=\([^;]*\).*/\1/p')
    if [ ${#key_part} -lt 40 ]; then
        echo -e "${RED}Error: SharedAccessKey appears to be too short (${#key_part} characters)${NC}"
        echo "Azure Event Hub keys are typically 44+ characters long"
        return 1
    fi
    
    return 0
}

# Get Event Hub connection string
echo -e "${YELLOW}Please provide your Azure Event Hub connection string:${NC}"
echo "Format: Endpoint=sb://eh-az01-sbox-poc-144.servicebus.windows.net/;SharedAccessKeyName=<keyname>;SharedAccessKey=<key>"
echo ""
read -r -s -p "Connection String: " EVENT_HUB_CONNECTION_STRING
echo ""

# Validate connection string
if ! validate_connection_string "$EVENT_HUB_CONNECTION_STRING"; then
    exit 1
fi

# Create SASL JAAS config
SASL_JAAS_CONFIG="org.apache.kafka.common.security.plain.PlainLoginModule required username=\"\$ConnectionString\" password=\"$EVENT_HUB_CONNECTION_STRING\";"

# Encode values
ENCODED_JAAS_CONFIG=$(encode_base64 "$SASL_JAAS_CONFIG")

echo -e "${GREEN}✓ Connection string validated${NC}"
echo -e "${GREEN}✓ SASL JAAS config generated${NC}"

# Create the secret YAML content
cat > /tmp/eventhub-secret-patch.yaml << EOF
data:
  SPRING_KAFKA_SASL_JAAS_CONFIG: $ENCODED_JAAS_CONFIG
EOF

echo ""
echo -e "${BLUE}=== Updating Kubernetes Secret ===${NC}"

# Check if secret exists
if kubectl get secret backend-contract-secret -n mini-nbss &> /dev/null; then
    echo -e "${YELLOW}Updating existing secret...${NC}"
    kubectl patch secret backend-contract-secret -n mini-nbss --patch-file=/tmp/eventhub-secret-patch.yaml
else
    echo -e "${YELLOW}Secret not found. Please apply the secret.yaml first:${NC}"
    echo "kubectl apply -f secret.yaml"
    exit 1
fi

# Clean up temporary file
rm -f /tmp/eventhub-secret-patch.yaml

echo ""
echo -e "${GREEN}=== Setup Complete! ===${NC}"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Verify the secret: kubectl get secret backend-contract-secret -n mini-nbss -o yaml"
echo "2. Deploy the application: kubectl apply -k ."
echo "3. Check pod logs: kubectl logs -n mini-nbss -l app=backend-contract -f"
echo ""
echo -e "${YELLOW}Event Hub Configuration:${NC}"
echo "• Bootstrap Servers: eh-az01-sbox-poc-144.servicebus.windows.net:9093"
echo "• Security Protocol: SASL_SSL"
echo "• SASL Mechanism: PLAIN"
echo "• Topic: mininbss-orders-topic (ensure this exists in Event Hub)"
echo ""
echo -e "${YELLOW}Important Notes:${NC}"
echo "• Make sure the Event Hub topic 'mininbss-orders-topic' exists"
echo "• Ensure AKS has outbound internet access to *.servicebus.windows.net:9093"
echo "• Check Azure Event Hub firewall settings if connection fails"
echo ""
echo -e "${YELLOW}Troubleshooting Authentication Errors:${NC}"
echo "• 'non-nullable field authBytes was serialized as null' = Invalid connection string"
echo "• 'Connection terminated during authentication' = Wrong credentials or firewall"
echo "• 'Bootstrap broker disconnected' = Network connectivity issue"
echo ""
echo -e "${YELLOW}To get your connection string from Azure CLI:${NC}"
echo "az eventhubs namespace authorization-rule keys list \\"
echo "  --resource-group rg-az01-co001501-sbox-poc-144 \\"
echo "  --namespace-name eh-az01-sbox-poc-144 \\"
echo "  --name RootManageSharedAccessKey \\"
echo "  --query primaryConnectionString -o tsv"

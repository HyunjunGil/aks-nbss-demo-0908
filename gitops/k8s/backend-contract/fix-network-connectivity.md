# Azure Event Hub Network Connectivity Fix

## 🚨 Issue Identified

**Problem**: Port 9093 is being blocked at the network level, preventing connection to Azure Event Hub.

**Evidence**:
- DNS resolution: ✅ Working
- Network connectivity test: ❌ Port 9093 closed/filtered
- Authentication: ✅ Credentials are correct
- Event Hub configuration: ✅ Public access enabled

## 🔧 Root Cause

The AKS cluster's Network Security Group (NSG) or Azure Firewall is blocking outbound traffic to port 9093.

## 🛠️ Solutions (Choose appropriate method)

### Solution 1: Configure AKS NSG Rules (Recommended)

```bash
# Get AKS node resource group
AKS_NODE_RG=$(az aks show --resource-group rg-az01-co001501-sbox-poc-144 --name aks-az01-sbox-poc-144 --query nodeResourceGroup -o tsv)

# Get the NSG name for AKS nodes
NSG_NAME=$(az network nsg list --resource-group $AKS_NODE_RG --query "[0].name" -o tsv)

# Add outbound rule for Event Hub port 9093
az network nsg rule create \
  --resource-group $AKS_NODE_RG \
  --nsg-name $NSG_NAME \
  --name AllowEventHubOutbound \
  --protocol Tcp \
  --direction Outbound \
  --source-address-prefix '*' \
  --source-port-range '*' \
  --destination-address-prefix 'ServiceBus' \
  --destination-port-range 9093 \
  --access Allow \
  --priority 1000 \
  --description "Allow outbound traffic to Azure Event Hub on port 9093"
```

### Solution 2: Use Azure Service Tag in NSG

```bash
# Alternative: Use EventHub service tag (more specific)
az network nsg rule create \
  --resource-group $AKS_NODE_RG \
  --nsg-name $NSG_NAME \
  --name AllowEventHubService \
  --protocol Tcp \
  --direction Outbound \
  --source-address-prefix '*' \
  --source-port-range '*' \
  --destination-address-prefix 'EventHub.KoreaCentral' \
  --destination-port-range 9093 \
  --access Allow \
  --priority 1001
```

### Solution 3: Check Azure Firewall (if applicable)

```bash
# If using Azure Firewall, add application rule
az extension add --name azure-firewall

# Get firewall name (if exists)
FIREWALL_NAME=$(az network firewall list --resource-group rg-az01-co001501-sbox-poc-144 --query "[0].name" -o tsv)

if [ -n "$FIREWALL_NAME" ]; then
  az network firewall application-rule create \
    --collection-name EventHubRules \
    --firewall-name $FIREWALL_NAME \
    --name AllowEventHub \
    --protocols Https=443 \
    --resource-group rg-az01-co001501-sbox-poc-144 \
    --target-fqdns "*.servicebus.windows.net" \
    --source-addresses "*" \
    --priority 200 \
    --action Allow
fi
```

### Solution 4: Verify AKS Outbound Configuration

```bash
# Check AKS outbound configuration
az aks show --resource-group rg-az01-co001501-sbox-poc-144 --name aks-az01-sbox-poc-144 --query "{outboundType: outboundType, networkProfile: networkProfile.outboundType}"
```

## 🧪 Testing Steps

### 1. Apply NSG Rule (Run Solution 1)

```bash
# Execute the NSG rule creation commands above
```

### 2. Test Connectivity

```bash
# Wait 2-3 minutes for NSG changes to propagate
sleep 180

# Test from AKS
cd /Users/kbj/Documents/workspace/mini-nbss/gitops/k8s/backend-contract
./test-eventhub-connectivity.sh
```

### 3. Restart Application

```bash
# Restart pods to retry connection
kubectl rollout restart deployment/backend-contract -n mini-nbss

# Monitor logs
kubectl logs -n mini-nbss -l app=backend-contract -f | grep -i "kafka\|event\|consumer"
```

## 📋 Expected Results After Fix

✅ **Network connectivity test passes**:
```
Testing port connectivity...
Port 9093 is open
```

✅ **Application logs show successful connection**:
```
INFO  o.a.k.c.consumer.internals.ConsumerCoordinator - Successfully joined group with generation Generation{...}
INFO  o.s.k.l.KafkaMessageListenerContainer - contract-service-group: partitions assigned: [mininbss-orders-topic-0]
```

## 🔍 Verification Commands

```bash
# 1. Test network connectivity
kubectl run network-test --rm -i --tty --image=busybox -- sh -c "
  echo 'Testing Event Hub connectivity...'
  timeout 10 sh -c 'cat < /dev/null > /dev/tcp/eh-az01-sbox-poc-144.servicebus.windows.net/9093' && echo 'Port 9093 is open' || echo 'Port 9093 is closed'
"

# 2. Check NSG rules
az network nsg rule list --resource-group $AKS_NODE_RG --nsg-name $NSG_NAME --query "[?name=='AllowEventHubOutbound']" -o table

# 3. Monitor application logs
kubectl logs -n mini-nbss -l app=backend-contract --tail=50 | grep -E "(Successfully|joined group|partitions assigned)"
```

## 🚨 Alternative Workaround: Use HTTPS/443

If NSG rules cannot be modified, consider using Event Hub's HTTPS endpoint:

```yaml
# Update ConfigMap to use HTTPS (port 443)
SPRING_KAFKA_BOOTSTRAP_SERVERS: "eh-az01-sbox-poc-144.servicebus.windows.net:443"
```

But this requires additional SSL configuration in the application.

## 📞 Next Steps

1. **Immediate**: Apply NSG rule for port 9093 outbound access
2. **Test**: Verify connectivity using test scripts
3. **Monitor**: Check application logs for successful Event Hub connection
4. **Validate**: Send test messages to verify end-to-end functionality

The network connectivity issue is the root cause of the authentication failures. Once port 9093 access is allowed, the Event Hub connection should work correctly with the valid credentials we've already configured.

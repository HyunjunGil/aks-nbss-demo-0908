# Azure Event Hub Migration Guide for Backend Contract Service

## 📋 Overview

This document outlines the migration from Kafka to Azure Event Hub for the backend-contract service in the mini-nbss project. The migration maintains Kafka API compatibility while leveraging Azure Event Hub's managed service capabilities.

## 🔄 Changes Made

### 1. Configuration Updates

#### ConfigMap Changes (`configmap.yaml`)
- Updated `SPRING_KAFKA_BOOTSTRAP_SERVERS` to `eh-az01-sbox-poc-144.servicebus.windows.net:9093`
- Changed `SPRING_KAFKA_SECURITY_PROTOCOL` to `SASL_SSL`
- Added `SPRING_KAFKA_SASL_MECHANISM` as `PLAIN`

#### Secret Updates (`secret.yaml`)
- Added `SPRING_KAFKA_SASL_JAAS_CONFIG` for Event Hub authentication
- Format: `org.apache.kafka.common.security.plain.PlainLoginModule required username="$ConnectionString" password="<Event-Hub-Connection-String>";`

#### Application Configuration (`application.yml`)
- Updated default bootstrap servers to Event Hub endpoint
- Added SASL configuration section
- Updated security protocol defaults

### 2. New Scripts Added

#### `setup-eventhub-secret.sh`
- Interactive script to configure Event Hub connection string
- Validates connection string format
- Updates Kubernetes secret with proper base64 encoding
- Provides setup guidance and next steps

#### `test-eventhub-connectivity.sh`
- Comprehensive connectivity testing from AKS to Event Hub
- DNS resolution testing
- Network connectivity verification
- Creates test pods for in-cluster testing
- Provides troubleshooting guidance

### 3. Documentation Updates

#### README.md
- Updated prerequisites to include Event Hub requirements
- Added Event Hub setup section
- Updated architecture diagrams
- Modified deployment workflow

#### PROMPT_44_gitops_backend_contract.md
- Updated dependency information
- Added Event Hub troubleshooting sections
- Modified verification checklists
- Updated test commands for Event Hub

## 🚀 Migration Steps

### Prerequisites
1. **Azure Event Hub Namespace**: `eh-az01-sbox-poc-144.servicebus.windows.net`
2. **Event Hub Topic**: `mininbss-orders-topic` must be created
3. **Connection String**: With appropriate permissions (Listen, Send, Manage)
4. **AKS Network Access**: Outbound access to `*.servicebus.windows.net:9093`

### Step-by-Step Migration

#### 1. Prepare Event Hub
```bash
# Create Event Hub namespace (if not exists)
az eventhubs namespace create \
  --resource-group rg-az01-co001501-sbox-poc-144 \
  --name eh-az01-sbox-poc-144 \
  --location koreacentral \
  --sku Standard

# Create Event Hub (topic)
az eventhubs eventhub create \
  --resource-group rg-az01-co001501-sbox-poc-144 \
  --namespace-name eh-az01-sbox-poc-144 \
  --name mininbss-orders-topic \
  --partition-count 4 \
  --message-retention 1

# Create consumer group
az eventhubs consumergroup create \
  --resource-group rg-az01-co001501-sbox-poc-144 \
  --namespace-name eh-az01-sbox-poc-144 \
  --eventhub-name mininbss-orders-topic \
  --name contract-service-group
```

#### 2. Configure Secrets
```bash
cd gitops/k8s/backend-contract
./setup-eventhub-secret.sh
```

#### 3. Test Connectivity
```bash
./test-eventhub-connectivity.sh
```

#### 4. Deploy Application
```bash
./deploy-to-aks.sh
```

#### 5. Verify Deployment
```bash
# Check pod status
kubectl get pods -n mini-nbss -l app=backend-contract

# Check logs for Event Hub connection
kubectl logs -n mini-nbss -l app=backend-contract -f | grep -i event

# Verify health endpoints
kubectl port-forward -n mini-nbss svc/backend-contract 8080:8080
curl http://localhost:8080/contract/actuator/health
```

## 🔧 Configuration Details

### Event Hub Connection String Format
```
Endpoint=sb://eh-az01-sbox-poc-144.servicebus.windows.net/;SharedAccessKeyName=<KeyName>;SharedAccessKey=<Key>
```

### SASL Configuration
```yaml
spring:
  kafka:
    bootstrap-servers: eh-az01-sbox-poc-144.servicebus.windows.net:9093
    security:
      protocol: SASL_SSL
    sasl:
      mechanism: PLAIN
      jaas:
        config: org.apache.kafka.common.security.plain.PlainLoginModule required username="$ConnectionString" password="<Connection-String>";
```

### Consumer Configuration
```yaml
spring:
  kafka:
    consumer:
      group-id: contract-service-group
      auto-offset-reset: latest
      properties:
        security.protocol: SASL_SSL
```

## 🚨 Troubleshooting

### Common Issues

#### 1. Connection Timeout
**Symptoms**: Connection timeouts to Event Hub
**Solutions**:
- Check AKS outbound connectivity
- Verify Event Hub firewall settings
- Ensure correct port (9093) is accessible

#### 2. Authentication Failures
**Symptoms**: SASL authentication errors
**Solutions**:
- Verify connection string format
- Check SharedAccessKey permissions
- Ensure secret is properly base64 encoded

#### 3. Consumer Group Issues
**Symptoms**: Consumer not receiving messages
**Solutions**:
- Verify consumer group exists in Event Hub
- Check topic name matches exactly
- Review consumer offset settings

### Debugging Commands

```bash
# Test network connectivity
./test-eventhub-connectivity.sh

# Check secret configuration
kubectl get secret backend-contract-secret -n mini-nbss -o yaml

# Monitor application logs
kubectl logs -n mini-nbss -l app=backend-contract -f

# Check Event Hub metrics
az monitor metrics list \
  --resource /subscriptions/sub-az01-co001501-sbox-poc-144/resourceGroups/rg-az01-co001501-sbox-poc-144/providers/Microsoft.EventHub/namespaces/eh-az01-sbox-poc-144/eventhubs/mininbss-orders-topic \
  --metric IncomingMessages,OutgoingMessages
```

## 📊 Monitoring and Metrics

### Azure Portal Monitoring
1. Navigate to Event Hub namespace
2. Select "mininbss-orders-topic"
3. Monitor:
   - Incoming Messages
   - Outgoing Messages
   - Consumer Lag
   - Active Connections

### Application Health Checks
- Liveness: `/contract/actuator/health/liveness`
- Readiness: `/contract/actuator/health/readiness`
- Health: `/contract/actuator/health`

## 🔄 Rollback Plan

If rollback to Kafka is needed:

1. **Update ConfigMap**:
   ```bash
   kubectl patch configmap backend-contract-config -n mini-nbss --patch '
   data:
     SPRING_KAFKA_BOOTSTRAP_SERVERS: "kafka.mini-nbss-kafka.svc.cluster.local:9092"
     SPRING_KAFKA_SECURITY_PROTOCOL: "PLAINTEXT"
   '
   ```

2. **Remove SASL Configuration**:
   ```bash
   kubectl patch secret backend-contract-secret -n mini-nbss --patch '
   data:
     SPRING_KAFKA_SASL_JAAS_CONFIG: null
   '
   ```

3. **Restart Deployment**:
   ```bash
   kubectl rollout restart deployment backend-contract -n mini-nbss
   ```

## 📈 Benefits of Event Hub Migration

1. **Managed Service**: No need to maintain Kafka infrastructure
2. **Scalability**: Automatic scaling based on throughput
3. **Security**: Built-in authentication and encryption
4. **Monitoring**: Integrated with Azure Monitor
5. **Compliance**: Azure compliance certifications
6. **Cost Optimization**: Pay-per-use model

## 📝 Notes

- Event Hub is fully compatible with Kafka API 2.0+
- Consumer groups work the same way as Kafka
- Topic partitioning is supported
- Message retention policies are configurable
- All existing Kafka client libraries work without modification

---

*This migration maintains full compatibility with existing Kafka-based code while providing the benefits of a managed Azure service.*

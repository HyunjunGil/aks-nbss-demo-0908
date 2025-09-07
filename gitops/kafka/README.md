# Kafka GitOps Deployment for Azure AKS

## 📋 Overview

This directory contains the complete GitOps deployment configuration for Apache Kafka on Azure AKS using Helm Charts. The deployment is optimized for educational purposes with minimal resource requirements while maintaining production-ready practices. It automatically creates the required `mininbss-orders-topic` for the mini-nbss platform.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Azure AKS Cluster                        │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │              mini-nbss-kafka namespace                  │ │
│  │                                                         │ │
│  │  ┌─────────────────┐    ┌─────────────────┐            │ │
│  │  │   Zookeeper     │    │     Kafka       │            │ │
│  │  │   (1 replica)   │    │   (1 replica)   │            │ │
│  │  │   Port: 2181    │◄──►│   Port: 9092    │            │ │
│  │  │   PVC: 4Gi      │    │   PVC: 8Gi      │            │ │
│  │  │   CPU: 125m     │    │   CPU: 250m     │            │ │
│  │  │   Mem: 256Mi    │    │   Mem: 512Mi    │            │ │
│  │  └─────────────────┘    └─────────────────┘            │ │
│  │           │                       │                    │ │
│  │  ┌─────────▼─────────────────────▼─────────────────┐   │ │
│  │  │              Services                           │   │ │
│  │  │  • kafka-zookeeper:2181                        │   │ │
│  │  │  • kafka:9092                                   │   │ │
│  │  └─────────────────────────────────────────────────┘   │ │
│  │                                                         │ │
│  │  ┌─────────────────────────────────────────────────┐   │ │
│  │  │              Topics                             │   │ │
│  │  │  • mininbss-orders-topic                       │   │ │
│  │  │    - Partitions: 1                             │   │ │
│  │  │    - Replication Factor: 1                     │   │ │
│  │  │    - Retention: 7 days                         │   │ │
│  │  └─────────────────────────────────────────────────┘   │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## 📁 File Structure

```
gitops/kafka/
├── namespace.yaml          # Namespace definition for mini-nbss-kafka
├── kafka-values.yaml       # Helm values with minimal resource configuration
├── deploy-kafka.sh         # Deployment script with topic creation
├── undeploy-kafka.sh       # Cleanup script with data preservation options
└── README.md              # This documentation
```

## 🚀 Quick Start

### Prerequisites

1. **Azure CLI** logged in and configured
2. **kubectl** connected to AKS cluster `aks-az01-sbox-poc-144`
3. **Helm 3.x** installed and configured
4. **Sufficient cluster resources** for minimal Kafka deployment

### Deployment Commands

```bash
# 1. Navigate to Kafka GitOps directory
cd gitops/kafka

# 2. Deploy Kafka using GitOps
./deploy-kafka.sh

# 3. Verify deployment
kubectl get pods -n mini-nbss-kafka
kubectl get services -n mini-nbss-kafka

# 4. Verify topic creation
kubectl exec -n mini-nbss-kafka kafka-0 -- kafka-topics.sh --bootstrap-server localhost:9092 --list
```

### Cleanup Commands

```bash
# Remove Kafka deployment (with options to preserve data)
./undeploy-kafka.sh
```

## ⚙️ Configuration Details

### Resource Specifications

| Component | CPU Request | CPU Limit | Memory Request | Memory Limit | Storage |
|-----------|-------------|-----------|----------------|--------------|---------|
| **Kafka** | 250m | 500m | 512Mi | 1Gi | 8Gi |
| **Zookeeper** | 125m | 250m | 256Mi | 512Mi | 4Gi |

### Educational Optimizations

- **Single Replica**: Both Kafka and Zookeeper run with 1 replica for minimal resource usage
- **Reduced Storage**: 8Gi for Kafka, 4Gi for Zookeeper (sufficient for educational purposes)
- **Minimal Memory**: JVM heap sizes optimized for small memory footprints
- **Default Storage Class**: Uses cluster's default storage class (`storageClass: ""`)
- **Auto-Topic Creation Disabled**: Topics are created explicitly for better control

### Pre-configured Topics

The deployment automatically creates the following topic:

| Topic Name | Partitions | Replication Factor | Retention | Purpose |
|------------|------------|-------------------|-----------|---------|
| **mininbss-orders-topic** | 1 | 1 | 7 days | Order events for mini-nbss platform |

### Kafka Configuration

```yaml
# Key Kafka settings optimized for education
num.partitions: 1
offsets.topic.replication.factor: 1
transaction.state.log.replication.factor: 1
auto.create.topics.enable: false  # Controlled topic creation
delete.topic.enable: true
log.retention.hours: 168  # 7 days
```

### Security Configuration

- **Non-root execution**: Both Kafka and Zookeeper run as user 1001
- **Security contexts**: Comprehensive security contexts applied
- **RBAC**: Service accounts with minimal required permissions
- **Pod security**: Security contexts prevent privilege escalation

## 🔧 Connection Information

### Internal Cluster Access

| Service | Endpoint | Port | Purpose |
|---------|----------|------|---------|
| **Kafka** | `kafka.mini-nbss-kafka.svc.cluster.local` | 9092 | Kafka broker |
| **Zookeeper** | `kafka-zookeeper.mini-nbss-kafka.svc.cluster.local` | 2181 | Coordination |

### Client Configuration Example

```properties
# Spring Boot application.yml
spring:
  kafka:
    bootstrap-servers: kafka.mini-nbss-kafka.svc.cluster.local:9092
    consumer:
      group-id: mini-nbss-orders-consumer
      auto-offset-reset: earliest
    producer:
      key-serializer: org.apache.kafka.common.serialization.StringSerializer
      value-serializer: org.apache.kafka.common.serialization.JsonSerializer

# Topic configuration for orders
kafka:
  topics:
    orders: mininbss-orders-topic
```

## 🧪 Testing and Verification

### Basic Connectivity Test

```bash
# Get Kafka pod name
KAFKA_POD=$(kubectl get pods -n mini-nbss-kafka -l app.kubernetes.io/name=kafka -o jsonpath='{.items[0].metadata.name}')

# List topics (should include mininbss-orders-topic)
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --list

# Describe the orders topic
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh \
  --bootstrap-server localhost:9092 \
  --describe --topic mininbss-orders-topic

# Test producer/consumer on orders topic
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-console-producer.sh \
  --bootstrap-server localhost:9092 \
  --topic mininbss-orders-topic

kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 \
  --topic mininbss-orders-topic --from-beginning
```

### Port Forwarding for Local Development

```bash
# Forward Kafka port
kubectl port-forward -n mini-nbss-kafka svc/kafka 9092:9092

# Forward Zookeeper port
kubectl port-forward -n mini-nbss-kafka svc/kafka-zookeeper 2181:2181

# Test from local machine
kafka-topics.sh --bootstrap-server localhost:9092 --list
```

### Authentication Testing (if SASL is enabled)

```bash
# Get client password
CLIENT_PASSWORD=$(kubectl get secret kafka-user-passwords -n mini-nbss-kafka -o jsonpath='{.data.client-passwords}' | base64 -d | cut -d , -f 1)

# Create client pod
kubectl run kafka-client --restart='Never' --image docker.io/bitnami/kafka:4.0.0-debian-12-r10 --namespace mini-nbss-kafka --command -- sleep infinity

# Create client configuration
kubectl exec -n mini-nbss-kafka kafka-client -- bash -c "cat > /tmp/client.properties << EOF
security.protocol=SASL_PLAINTEXT
sasl.mechanism=SCRAM-SHA-256
sasl.jaas.config=org.apache.kafka.common.security.scram.ScramLoginModule required username=\"user1\" password=\"$CLIENT_PASSWORD\";
EOF"

# Test with authentication
kubectl exec -n mini-nbss-kafka kafka-client -- kafka-topics.sh \
  --bootstrap-server kafka.mini-nbss-kafka.svc.cluster.local:9092 \
  --command-config /tmp/client.properties --list
```

## 📊 Monitoring and Troubleshooting

### Health Checks

```bash
# Check pod status
kubectl get pods -n mini-nbss-kafka -o wide

# Check pod logs
kubectl logs -n mini-nbss-kafka -l app.kubernetes.io/name=kafka -f
kubectl logs -n mini-nbss-kafka -l app.kubernetes.io/name=zookeeper -f

# Check service status
kubectl get services -n mini-nbss-kafka

# Check persistent volumes
kubectl get pvc -n mini-nbss-kafka
kubectl get pv
```

### Common Issues and Solutions

#### 1. Pod Stuck in Pending State
```bash
# Check node resources
kubectl describe node

# Check storage class
kubectl get storageclass

# Check pod events
kubectl describe pod -n mini-nbss-kafka <pod-name>
```

#### 2. Topic Creation Issues
```bash
# Check if mininbss-orders-topic exists
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --list | grep mininbss-orders-topic

# Manually create topic if missing
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh \
  --bootstrap-server localhost:9092 \
  --create --topic mininbss-orders-topic \
  --partitions 1 --replication-factor 1
```

#### 3. Authentication Issues (KRaft mode)
```bash
# Check if running in KRaft mode
kubectl get pods -n mini-nbss-kafka -l app.kubernetes.io/component=kafka

# Check authentication secrets
kubectl get secret kafka-user-passwords -n mini-nbss-kafka

# Test without authentication (if KRaft mode without SASL)
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --list
```

### Performance Tuning for Production

While this deployment is optimized for educational use, here are production considerations:

```yaml
# Production resource recommendations
kafka:
  replicaCount: 3  # For high availability
  resources:
    requests:
      memory: "2Gi"
      cpu: "1000m"
    limits:
      memory: "4Gi"
      cpu: "2000m"
  persistence:
    size: 100Gi  # Larger storage for production
  
# Production topic configuration
provisioning:
  topics:
    - name: mininbss-orders-topic
      partitions: 3  # Better parallelism
      replicationFactor: 3  # High availability
      config:
        retention.ms: "2592000000"  # 30 days
        min.insync.replicas: "2"
```

## 🔄 GitOps Workflow

### Deployment Process

1. **Namespace Creation**: Creates dedicated namespace with proper labels
2. **Helm Repository**: Adds/updates Bitnami Helm repository
3. **Value Validation**: Validates Helm values file
4. **Installation**: Deploys Kafka using Helm with custom values
5. **Health Verification**: Waits for pods to be ready
6. **Topic Creation**: Automatically creates `mininbss-orders-topic`
7. **Connectivity Test**: Verifies Kafka functionality

### Upgrade Process

```bash
# Modify kafka-values.yaml as needed
# Run deployment script (it will detect existing installation)
./deploy-kafka.sh
# Choose upgrade option when prompted
```

### Topic Management

```bash
# Create additional topics
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh \
  --bootstrap-server localhost:9092 \
  --create --topic new-topic --partitions 1 --replication-factor 1

# Delete topics
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --delete --topic topic-name

# Modify topic configuration
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-configs.sh \
  --bootstrap-server localhost:9092 --entity-type topics \
  --entity-name mininbss-orders-topic --alter \
  --add-config retention.ms=1209600000
```

## 💾 Data Persistence

### Persistent Volume Claims

- **Kafka Data**: 8Gi PVC for Kafka logs and topics (including mininbss-orders-topic)
- **Zookeeper Data**: 4Gi PVC for Zookeeper data
- **Storage Class**: Uses default cluster storage class
- **Reclaim Policy**: Depends on storage class configuration

### Topic Data Management

```bash
# Backup topic data (educational purposes)
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 \
  --topic mininbss-orders-topic --from-beginning > orders-backup.txt

# Monitor topic size
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-log-dirs.sh \
  --bootstrap-server localhost:9092 --describe --json | grep mininbss-orders-topic
```

## 🔐 Security Considerations

### Current Security Features

- Non-root container execution
- Security contexts with minimal privileges
- RBAC with dedicated service accounts
- No external access (ClusterIP services only)
- Encrypted storage at rest (depends on storage class)

### Additional Security for Production

```yaml
# SASL/SSL configuration example
kafka:
  auth:
    clientProtocol: sasl_ssl
    interBrokerProtocol: sasl_ssl
    sasl:
      mechanisms: plain
      users:
        - user1
        - user2
  tls:
    type: jks
    existingSecret: kafka-jks-secret
```

## 📚 Additional Resources

### Documentation Links

- [Apache Kafka Documentation](https://kafka.apache.org/documentation/)
- [Bitnami Kafka Helm Chart](https://github.com/bitnami/charts/tree/main/bitnami/kafka)
- [Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
- [Helm Documentation](https://helm.sh/docs/)

### Useful Commands Reference

```bash
# Helm operations
helm list -n mini-nbss-kafka
helm status kafka -n mini-nbss-kafka
helm get values kafka -n mini-nbss-kafka

# Kafka operations
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh --bootstrap-server localhost:9092 --list
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-consumer-groups.sh --bootstrap-server localhost:9092 --list
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-log-dirs.sh --bootstrap-server localhost:9092 --describe

# Topic-specific operations for mininbss-orders-topic
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-topics.sh --bootstrap-server localhost:9092 --describe --topic mininbss-orders-topic
kubectl exec -n mini-nbss-kafka $KAFKA_POD -- kafka-consumer-groups.sh --bootstrap-server localhost:9092 --describe --group orders-consumer-group

# Monitoring
kubectl top pods -n mini-nbss-kafka
kubectl get events -n mini-nbss-kafka --sort-by='.lastTimestamp'
```

## 🎯 Educational Use Cases

This Kafka deployment is perfect for:

- **Learning Kafka concepts**: Topics, partitions, producers, consumers
- **Spring Boot integration**: Connecting microservices via Kafka
- **Event-driven architecture**: Implementing async communication patterns
- **Order processing**: Using mininbss-orders-topic for order events
- **Stream processing**: Basic Kafka Streams examples
- **DevOps practices**: GitOps deployment, Helm charts, Kubernetes

## 🛍️ Mini-NBSS Integration

### Order Event Flow

```mermaid
graph LR
    A[Order Service] -->|Publish| B[mininbss-orders-topic]
    B -->|Consume| C[Contract Service]
    B -->|Consume| D[Customer Service]
    B -->|Consume| E[Product Service]
```

### Sample Order Event

```json
{
  "eventType": "ORDER_CREATED",
  "orderId": "ORD-12345",
  "customerId": "CUST-001",
  "products": [
    {
      "productId": "PROD-001",
      "quantity": 1,
      "price": 29.99
    }
  ],
  "totalAmount": 29.99,
  "timestamp": "2025-09-07T16:30:00Z",
  "metadata": {
    "source": "order-service",
    "version": "1.0"
  }
}
```

## 🚨 Important Notes

1. **Educational Purpose**: This configuration prioritizes learning over production readiness
2. **Single Point of Failure**: Single replica means no high availability
3. **Data Loss Risk**: Minimal storage and single replica increase data loss risk
4. **Resource Constraints**: Optimized for minimal cluster resources
5. **Topic Management**: mininbss-orders-topic is automatically created and managed
6. **Architecture Detection**: Script automatically detects KRaft vs Zookeeper mode

---

*This GitOps Kafka deployment provides a complete, educational-focused Apache Kafka installation on Azure AKS with the required mininbss-orders-topic, following cloud-native best practices while maintaining minimal resource requirements for learning environments.*
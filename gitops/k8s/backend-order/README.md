# Order Backend GitOps Deployment

## 📋 Overview

This directory contains the complete GitOps deployment configuration for the Order Backend microservice on Azure AKS. The deployment follows production-ready practices with comprehensive health monitoring, security configurations, Kafka event-driven architecture integration, and educational resource constraints.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Azure AKS Cluster                        │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │                  mini-nbss namespace                    │ │
│  │                                                         │ │
│  │  ┌─────────────────┐    ┌─────────────────┐            │ │
│  │  │   ConfigMap     │    │     Secret      │            │ │
│  │  │ (App/Kafka Cfg) │    │ (DB Credentials)│            │ │
│  │  └─────────────────┘    └─────────────────┘            │ │
│  │           │                       │                    │ │
│  │           └───────┬───────────────┘                    │ │
│  │                   │                                    │ │
│  │  ┌─────────────────▼─────────────────┐                 │ │
│  │  │          Deployment               │                 │ │
│  │  │    ┌─────────────────────────┐    │                 │ │
│  │  │    │     Pod (1 replica)     │    │                 │ │
│  │  │    │  backend-order:8083     │    │                 │ │
│  │  │    │                         │    │                 │ │
│  │  │    │  Health Probes:         │    │                 │ │
│  │  │    │  • Liveness  (120s)     │    │                 │ │
│  │  │    │  • Readiness (60s)      │    │                 │ │
│  │  │    │  • Startup   (45s)      │    │                 │ │
│  │  │    │                         │    │                 │ │
│  │  │    │  Event Processing:      │    │                 │ │
│  │  │    │  • Kafka Producer       │    │                 │ │
│  │  │    │  • Order Events         │    │                 │ │
│  │  │    │  • Consumer Group       │    │                 │ │
│  │  │    └─────────────────────────┘    │                 │ │
│  │  └─────────────────┬─────────────────┘                 │ │
│  │                    │                                    │ │
│  │  ┌─────────────────▼─────────────────┐                 │ │
│  │  │          Service                  │                 │ │
│  │  │     (ClusterIP:8083)              │                 │ │
│  │  └───────────────────────────────────┘                 │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                              │
                              │ Cross-namespace connections
                              ▼
┌─────────────────────────────────────────────────────────────┐
│              External Dependencies                          │
│                                                             │
│  ┌─────────────────────────────────────────────────────────┐│
│  │        mini-nbss-mysql namespace                        ││
│  │  MySQL: mysql.mini-nbss-mysql.svc.cluster.local:3306   ││
│  │         Database: mininbss3                             ││
│  └─────────────────────────────────────────────────────────┘│
│                                                             │
│  ┌─────────────────────────────────────────────────────────┐│
│  │        mini-nbss-kafka namespace                        ││
│  │  Kafka: kafka.mini-nbss-kafka.svc.cluster.local:9092   ││
│  │         Topic: mininbss-orders-topic                    ││
│  │         Consumer Group: order-service-group             ││
│  └─────────────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────┘
```

## 📁 File Structure

```
backend-order/
├── namespace.yaml          # Namespace definition
├── serviceaccount.yaml     # Service account for pod security
├── secret.yaml            # Database credentials (Base64 encoded)
├── configmap.yaml         # Application & Kafka configuration
├── deployment.yaml        # Main deployment with health probes & Kafka
├── service.yaml           # ClusterIP service
├── kustomization.yaml     # Kustomize configuration
├── deploy-to-aks.sh       # GitOps deployment script
├── undeploy-from-aks.sh   # GitOps cleanup script
└── README.md              # This file
```

## 🚀 Quick Start

### Prerequisites

1. **Azure CLI** logged in and configured
2. **kubectl** connected to AKS cluster `aks-az01-sbox-poc-144`
3. **ACR secret** created for image pulling
4. **MySQL database** running in `mini-nbss-mysql` namespace
5. **Kafka cluster** running in `mini-nbss-kafka` namespace

### Deployment Commands

```bash
# 1. Navigate to GitOps directory
cd gitops/k8s/backend-order

# 2. Deploy using GitOps
./deploy-to-aks.sh

# 3. Verify deployment
kubectl get pods -n mini-nbss -l app=backend-order
kubectl get svc backend-order -n mini-nbss
```

### Cleanup Commands

```bash
# Remove deployment
./undeploy-from-aks.sh

# Optional: Remove namespace (if empty)
kubectl delete namespace mini-nbss
```

## ⚙️ Configuration Details

### Resource Specifications

| Component | Configuration | Value |
|-----------|--------------|-------|
| **CPU Request** | Resource guarantee | 300m |
| **CPU Limit** | Maximum CPU | 600m |
| **Memory Request** | Memory guarantee | 512Mi |
| **Memory Limit** | Maximum memory | 1Gi |
| **Replicas** | Pod count | 1 (educational) |
| **Port** | Container port | 8083 |
| **Context Path** | Application path | `/order` |

### Health Probe Configuration

| Probe Type | Endpoint | Initial Delay | Period | Timeout | Failure Threshold |
|------------|----------|---------------|--------|---------|------------------|
| **Liveness** | `/order/actuator/health/liveness` | 120s | 30s | 10s | 3 |
| **Readiness** | `/order/actuator/health/readiness` | 60s | 10s | 5s | 3 |
| **Startup** | `/order/actuator/health/liveness` | 45s | 10s | 5s | 18 |

*Note: Longer delays accommodate Kafka connection establishment*

### Environment Variables

#### From ConfigMap
- `SPRING_DATASOURCE_URL`: MySQL connection string with FQDN
- `SPRING_KAFKA_BOOTSTRAP_SERVERS`: Kafka cluster FQDN
- `KAFKA_TOPIC_ORDERS`: mininbss-orders-topic
- `SPRING_KAFKA_CONSUMER_GROUP_ID`: order-service-group
- `SPRING_APPLICATION_NAME`: Service name
- `SERVER_PORT`: Application port (8083)
- `JAVA_OPTS`: JVM optimization settings
- All Spring Boot, Kafka, and actuator configurations

#### From Secret
- `SPRING_DATASOURCE_USERNAME`: Database username (Base64 encoded)
- `SPRING_DATASOURCE_PASSWORD`: Database password (Base64 encoded)

### Security Configuration

- **Non-root user**: Runs as user ID 1001
- **Security context**: `allowPrivilegeEscalation: false`
- **Capabilities**: All dropped for minimal attack surface
- **Service account**: Dedicated service account with `automountServiceAccountToken: false`
- **Image pull secret**: ACR authentication via `acr-secret`

## 🔧 Troubleshooting

### Common Issues and Solutions

#### 1. ImagePullBackOff Error
```bash
# Check ACR secret
kubectl get secret acr-secret -n mini-nbss

# Recreate ACR secret if missing
cd ../../../backend-order
./create-acr-secret.sh
```

#### 2. Pod Not Ready
```bash
# Check pod status
kubectl describe pod -n mini-nbss -l app=backend-order

# Check logs
kubectl logs -n mini-nbss -l app=backend-order -f

# Check health endpoints
kubectl port-forward -n mini-nbss svc/backend-order 8083:8083
curl http://localhost:8083/order/actuator/health
```

#### 3. Database Connection Issues
```bash
# Test MySQL connectivity
kubectl run mysql-test --image=mysql:8.0 --rm -it --restart=Never -- \
  mysql -h mysql.mini-nbss-mysql.svc.cluster.local -u usr3 -p

# Check ConfigMap database URL
kubectl get configmap backend-order-config -n mini-nbss -o yaml
```

#### 4. Kafka Connection Issues
```bash
# Check Kafka cluster status
kubectl get pods -n mini-nbss-kafka

# Test Kafka connectivity
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --list

# Check if orders topic exists
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --describe --topic mininbss-orders-topic
```

#### 5. Health Probe Failures
```bash
# Check specific health endpoints
POD_NAME=$(kubectl get pods -n mini-nbss -l app=backend-order -o jsonpath='{.items[0].metadata.name}')

# Test liveness
kubectl exec -n mini-nbss $POD_NAME -- curl http://localhost:8083/order/actuator/health/liveness

# Test readiness
kubectl exec -n mini-nbss $POD_NAME -- curl http://localhost:8083/order/actuator/health/readiness
```

#### 6. Kafka Event Processing Issues
```bash
# Check Kafka consumer group
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-consumer-groups.sh \
  --bootstrap-server localhost:9092 --describe --group order-service-group

# Monitor Kafka topic messages
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 --topic mininbss-orders-topic --from-beginning
```

### Useful Commands

```bash
# View all resources
kubectl get all -n mini-nbss -l app=backend-order

# Watch deployment rollout
kubectl rollout status deployment/backend-order -n mini-nbss -w

# Scale deployment
kubectl scale deployment backend-order -n mini-nbss --replicas=2

# Update image
kubectl set image deployment/backend-order backend-order=acraz01sbox144.azurecr.io/backend-order:new-tag -n mini-nbss

# Port forward for local testing
kubectl port-forward -n mini-nbss svc/backend-order 8083:8083

# View resource usage
kubectl top pods -n mini-nbss -l app=backend-order
```

## 📊 Monitoring and Observability

### Health Endpoints

| Endpoint | Purpose | URL |
|----------|---------|-----|
| **Health** | Overall health status | `http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/health` |
| **Liveness** | Pod restart decision | `http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/health/liveness` |
| **Readiness** | Traffic routing decision | `http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/health/readiness` |
| **Info** | Application information | `http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/info` |
| **Metrics** | Application metrics | `http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/metrics` |
| **Prometheus** | Prometheus metrics | `http://backend-order.mini-nbss.svc.cluster.local:8083/order/actuator/prometheus` |

### API Documentation

- **Swagger UI**: `http://backend-order.mini-nbss.svc.cluster.local:8083/order/swagger-ui.html`
- **OpenAPI JSON**: `http://backend-order.mini-nbss.svc.cluster.local:8083/order/v3/api-docs`

### Log Aggregation

```bash
# View real-time logs
kubectl logs -n mini-nbss -l app=backend-order -f

# View logs from specific pod
kubectl logs -n mini-nbss <pod-name> -f

# View previous container logs (if pod restarted)
kubectl logs -n mini-nbss <pod-name> --previous
```

## 🔄 GitOps Workflow

### Deployment Process

1. **Source Control**: All manifests stored in Git
2. **Declarative**: Uses `kubectl apply -k` for idempotent deployments
3. **Automated**: Triggered by CI/CD pipeline or manual execution
4. **Observable**: Comprehensive health checks and monitoring
5. **Reproducible**: Same configuration across environments

### Rollback Process

```bash
# View rollout history
kubectl rollout history deployment/backend-order -n mini-nbss

# Rollback to previous version
kubectl rollout undo deployment/backend-order -n mini-nbss

# Rollback to specific revision
kubectl rollout undo deployment/backend-order -n mini-nbss --to-revision=2
```

## 📡 Event-Driven Architecture

### Kafka Integration

| Component | Configuration | Value |
|-----------|--------------|-------|
| **Bootstrap Servers** | Kafka cluster endpoint | `kafka.mini-nbss-kafka.svc.cluster.local:9092` |
| **Topic** | Orders event topic | `mininbss-orders-topic` |
| **Consumer Group** | Service consumer group | `order-service-group` |
| **Key Serializer** | Producer key serializer | `StringSerializer` |
| **Value Serializer** | Producer value serializer | `JsonSerializer` |
| **Key Deserializer** | Consumer key deserializer | `StringDeserializer` |
| **Value Deserializer** | Consumer value deserializer | `JsonDeserializer` |

### Event Flow

```
Order Service Flow:
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Order API     │    │  Order Service  │    │  Kafka Topic    │
│   (REST)        │───▶│   (Producer)    │───▶│ mininbss-orders │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                                       │
                                                       ▼
                              ┌─────────────────────────────────────┐
                              │         Event Consumers             │
                              │  • Customer Service                 │
                              │  • Product Service                  │
                              │  • Contract Service                 │
                              └─────────────────────────────────────┘
```

### Event Payload Example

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
  "orderStatus": "PENDING",
  "timestamp": "2025-09-07T17:30:00Z",
  "metadata": {
    "source": "order-service",
    "version": "1.0"
  }
}
```

### Kafka Testing Commands

```bash
# List all topics
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --list

# Create topic (if not auto-created)
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh \
  --bootstrap-server localhost:9092 --create --topic mininbss-orders-topic \
  --partitions 3 --replication-factor 1

# Produce test message
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-console-producer.sh \
  --bootstrap-server localhost:9092 --topic mininbss-orders-topic

# Consume messages
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 --topic mininbss-orders-topic --from-beginning

# Check consumer group status
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-consumer-groups.sh \
  --bootstrap-server localhost:9092 --describe --group order-service-group
```

## 🎯 Production Readiness Checklist

- ✅ **Security**: Non-root user, security contexts, secrets management
- ✅ **Reliability**: Health probes, resource limits, graceful shutdown
- ✅ **Observability**: Comprehensive health endpoints, metrics, logging
- ✅ **Scalability**: Horizontal pod autoscaling ready (currently disabled)
- ✅ **Performance**: JVM tuning, resource optimization
- ✅ **Networking**: Service discovery, cross-namespace communication
- ✅ **Storage**: Persistent volume support (if needed)
- ✅ **Configuration**: Environment-specific configurations via ConfigMap/Secret
- ✅ **Event-Driven**: Kafka producer/consumer integration
- ✅ **Resilience**: Kafka connection retry and error handling

## 📚 Additional Resources

### Documentation Links
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Kustomize Documentation](https://kustomize.io/)
- [Spring Boot Actuator](https://docs.spring.io/spring-boot/docs/current/reference/html/actuator.html)
- [Spring Kafka](https://docs.spring.io/spring-kafka/docs/current/reference/html/)
- [Apache Kafka Documentation](https://kafka.apache.org/documentation/)
- [Azure AKS Documentation](https://docs.microsoft.com/en-us/azure/aks/)

### Related Scripts
- `../../../backend-order/build-and-push-acr.sh`: Build and push Docker image
- `../../../backend-order/create-acr-secret.sh`: Create ACR authentication secret
- `../../../backend-order/deploy-to-aks.sh`: Alternative deployment from app directory

### Support
For issues or questions, refer to the main project documentation or contact the development team.

---

*This GitOps deployment configuration provides a production-ready, secure, and observable deployment of the Order Backend microservice on Azure AKS, with Kafka event-driven architecture integration and educational constraints.*

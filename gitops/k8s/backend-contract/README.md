# Contract Backend GitOps Deployment

## 📋 Overview

This directory contains the GitOps-based Kubernetes manifests and deployment scripts for the **Contract Backend** microservice, designed for Azure AKS deployment with PostgreSQL database and Kafka consumer integration.

### Service Information
- **Service Name**: `backend-contract`
- **Port**: `8080`
- **Context Path**: `/contract`
- **Namespace**: `mini-nbss`
- **Replicas**: 1 (educational purpose)

## 🏗️ Architecture

### Dependencies
```yaml
PostgreSQL Database:
├── Service URL: postgresql.mini-nbss-postgresql.svc.cluster.local:5432
├── Database: mininbss4
├── User: usr4
├── Password: new1234!
└── Schema: contract tables

Azure Event Hub (Kafka Compatible):
├── Bootstrap Servers: eh-az01-sbox-poc-144.servicebus.windows.net:9093
├── Security Protocol: SASL_SSL
├── Topic: mininbss-orders-topic
├── Consumer Group: contract-service-group
└── Processing: ORDER_CREATED → Contract Creation
```

### Event Processing Flow
```yaml
Order Service → Azure Event Hub → Contract Service → PostgreSQL
    (Producer)     (mininbss-orders-topic)    (Consumer)      (Database)
```

## 📁 File Structure

```
backend-contract/
├── namespace.yaml              # Namespace definition
├── serviceaccount.yaml         # Service account for security
├── secret.yaml                # Database credentials (Base64 encoded)
├── configmap.yaml             # Application configuration
├── deployment.yaml            # Main deployment with health probes
├── service.yaml               # ClusterIP service
├── kustomization.yaml         # Kustomize configuration
├── deploy-to-aks.sh          # GitOps deployment script
├── undeploy-from-aks.sh      # GitOps cleanup script
├── setup-eventhub-secret.sh  # Event Hub connection setup
├── test-eventhub-connectivity.sh  # Network connectivity test
├── fix-eventhub-auth.sh      # Authentication troubleshooting
├── diagnose-eventhub.sh      # Comprehensive diagnostics
└── README.md                 # This documentation
```

## 🚀 Quick Start

### Prerequisites
1. **Azure AKS cluster** connected via kubectl
2. **ACR secret** created for image pulling
3. **PostgreSQL** deployed in `mini-nbss-postgresql` namespace
4. **Azure Event Hub** namespace with `mininbss-orders-topic` created
5. **Event Hub connection string** with appropriate permissions

### Azure Event Hub Setup
```bash
# 1. Set up Event Hub connection string secret
./setup-eventhub-secret.sh

# 2. Test Event Hub connectivity (optional)
./test-eventhub-connectivity.sh
```

### Deployment Commands
```bash
# 1. Navigate to GitOps directory
cd gitops/k8s/backend-contract

# 2. Deploy using GitOps script
./deploy-to-aks.sh

# 3. Verify deployment
kubectl get pods -n mini-nbss -l app=backend-contract
```

### Cleanup Commands
```bash
# Remove deployment
./undeploy-from-aks.sh
```

## ⚙️ Configuration Details

### Environment Variables
The service is configured through ConfigMap and Secret:

#### Database Configuration (ConfigMap)
```yaml
SPRING_DATASOURCE_URL: "jdbc:postgresql://postgresql.mini-nbss-postgresql.svc.cluster.local:5432/mininbss4"
SPRING_DATASOURCE_DRIVER_CLASS_NAME: "org.postgresql.Driver"
SPRING_JPA_PROPERTIES_HIBERNATE_DIALECT: "org.hibernate.dialect.PostgreSQLDialect"
```

#### Database Credentials (Secret)
```yaml
SPRING_DATASOURCE_USERNAME: usr4 (Base64: dXNyNA==)
SPRING_DATASOURCE_PASSWORD: new1234! (Base64: bmV3MTIzNCE=)
```

#### Event Hub Configuration (ConfigMap)
```yaml
SPRING_KAFKA_BOOTSTRAP_SERVERS: "eh-az01-sbox-poc-144.servicebus.windows.net:9093"
SPRING_KAFKA_CONSUMER_GROUP_ID: "contract-service-group"
SPRING_KAFKA_CONSUMER_AUTO_OFFSET_RESET: "latest"
KAFKA_TOPICS_ORDERS: "mininbss-orders-topic"
```

### Resource Limits (Educational)
```yaml
resources:
  requests:
    memory: "512Mi"
    cpu: "300m"
  limits:
    memory: "1Gi"
    cpu: "600m"
```

### Health Probes
```yaml
# Liveness Probe (Application Health)
livenessProbe:
  path: /contract/actuator/health/liveness
  initialDelaySeconds: 120
  periodSeconds: 30
  timeoutSeconds: 10
  failureThreshold: 3

# Readiness Probe (Ready to Accept Traffic)
readinessProbe:
  path: /contract/actuator/health/readiness
  initialDelaySeconds: 60
  periodSeconds: 10
  timeoutSeconds: 5
  failureThreshold: 3

# Startup Probe (Initial Startup)
startupProbe:
  path: /contract/actuator/health
  initialDelaySeconds: 30
  periodSeconds: 10
  failureThreshold: 12  # 2 minutes for startup
```

## 🔧 Troubleshooting

### Common Issues and Solutions

#### 1. ImagePullBackOff Error
**Problem**: Cannot pull container image from ACR
**Solution**: 
```bash
# Check ACR secret
kubectl get secret acr-secret -n mini-nbss

# Recreate ACR secret if missing
cd ../../backend-contract
./create-acr-secret.sh
```

#### 2. PostgreSQL Connection Failed
**Problem**: Cannot connect to PostgreSQL database
**Solution**:
```bash
# Check PostgreSQL service
kubectl get service postgresql -n mini-nbss-postgresql

# Test PostgreSQL connectivity
kubectl exec -n mini-nbss-postgresql postgresql-0 -- pg_isready -U usr4 -d mininbss4

# Check database credentials in secret
kubectl get secret backend-contract-secret -n mini-nbss -o yaml
```

#### 3. Event Hub Authentication Failure
**Problem**: "non-nullable field authBytes was serialized as null" error
**Solution**:
```bash
# Run comprehensive diagnostic
./diagnose-eventhub.sh

# Quick automatic fix (if Azure CLI available)
./fix-eventhub-auth.sh

# Manual setup with real connection string
./setup-eventhub-secret.sh

# Test connectivity
./test-eventhub-connectivity.sh
```

#### 4. Kafka Consumer Not Connecting
**Problem**: Cannot connect to Event Hub or consumer group not registering
**Solution**:
```bash
# Check Event Hub configuration
kubectl get configmap backend-contract-config -n mini-nbss -o yaml

# Verify Event Hub secret
kubectl get secret backend-contract-secret -n mini-nbss -o jsonpath='{.data.SPRING_KAFKA_SASL_JAAS_CONFIG}' | base64 -d

# Check if topic exists (Azure CLI)
az eventhubs eventhub show --name mininbss-orders-topic --namespace-name eh-az01-sbox-poc-144 --resource-group rg-az01-co001501-sbox-poc-144
```

#### 5. Health Probe Failures
**Problem**: Liveness or readiness probes failing
**Solution**:
```bash
# Check pod logs
kubectl logs -n mini-nbss -l app=backend-contract --tail=100

# Test health endpoints manually
kubectl port-forward -n mini-nbss svc/backend-contract 8080:8080
curl http://localhost:8080/contract/actuator/health/liveness
curl http://localhost:8080/contract/actuator/health/readiness
```

#### 6. Pod Stuck in Pending
**Problem**: Pod cannot be scheduled
**Solution**:
```bash
# Check pod events
kubectl describe pod -n mini-nbss -l app=backend-contract

# Check node resources
kubectl top nodes

# Check resource quotas
kubectl describe quota -n mini-nbss
```

### Useful Diagnostic Commands

```bash
# Check all resources
kubectl get all -n mini-nbss -l app=backend-contract

# Describe deployment
kubectl describe deployment backend-contract -n mini-nbss

# View pod logs (live)
kubectl logs -n mini-nbss -l app=backend-contract -f

# Check events
kubectl get events -n mini-nbss --field-selector involvedObject.name=backend-contract

# Port forward for local testing
kubectl port-forward -n mini-nbss svc/backend-contract 8080:8080

# Execute shell in pod
kubectl exec -it -n mini-nbss deployment/backend-contract -- /bin/bash

# Check resource usage
kubectl top pods -n mini-nbss -l app=backend-contract
```

## 🔍 Health Endpoints

### Service Endpoints
- **Base URL**: `http://backend-contract.mini-nbss.svc.cluster.local:8080/contract`
- **Liveness**: `/actuator/health/liveness`
- **Readiness**: `/actuator/health/readiness`
- **Health**: `/actuator/health`
- **Swagger UI**: `/swagger-ui.html`
- **API Docs**: `/v3/api-docs`

### External Access (via Port Forward)
```bash
kubectl port-forward -n mini-nbss svc/backend-contract 8080:8080
```
Then access:
- Health: http://localhost:8080/contract/actuator/health
- Swagger: http://localhost:8080/contract/swagger-ui.html

## 📊 Event Processing

### Kafka Consumer Details
The Contract Backend service acts as a Kafka consumer for order events:

#### Consumed Events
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
  "timestamp": "2025-09-07T17:30:00Z"
}
```

#### Generated Contracts
```json
{
  "contractId": "CONT-67890",
  "orderId": "ORD-12345",
  "customerId": "CUST-001",
  "contractType": "SERVICE_AGREEMENT",
  "status": "DRAFT",
  "terms": {
    "duration": "12_MONTHS",
    "monthlyFee": 29.99,
    "products": ["PROD-001"]
  },
  "createdAt": "2025-09-07T17:30:05Z",
  "effectiveDate": "2025-09-07T00:00:00Z"
}
```

### Testing Event Processing
```bash
# Check consumer group status
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-consumer-groups.sh \
  --bootstrap-server localhost:9092 --describe --group contract-service-group

# Send test message to orders topic
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-console-producer.sh \
  --bootstrap-server localhost:9092 --topic mininbss-orders-topic

# Monitor consumer logs
kubectl logs -n mini-nbss -l app=backend-contract -f | grep -i "order\|kafka\|consumer"
```

## 🔐 Security Configuration

### Service Account
- **Name**: `backend-contract`
- **Auto-mount token**: Disabled for security
- **Non-root user**: UID/GID 1000

### Pod Security Context
```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 1000
  runAsGroup: 1000
  fsGroup: 1000
  allowPrivilegeEscalation: false
  readOnlyRootFilesystem: false
  capabilities:
    drop: ["ALL"]
```

### Network Policies
The service uses ClusterIP for internal communication only. External access requires port-forwarding or ingress configuration.

## 📈 Monitoring and Observability

### Metrics Endpoints
- **Health**: `/actuator/health`
- **Info**: `/actuator/info`
- **Metrics**: Available via Spring Boot Actuator

### Log Monitoring
```bash
# Application logs
kubectl logs -n mini-nbss -l app=backend-contract -f

# Structured log filtering
kubectl logs -n mini-nbss -l app=backend-contract -f | grep ERROR
kubectl logs -n mini-nbss -l app=backend-contract -f | grep "PostgreSQL\|Kafka"
```

### Resource Monitoring
```bash
# Resource usage
kubectl top pods -n mini-nbss -l app=backend-contract

# Resource limits and requests
kubectl describe pod -n mini-nbss -l app=backend-contract | grep -A 10 "Limits\|Requests"
```

## 🔄 GitOps Workflow

### Deployment Process
1. **Code Changes** → Backend-contract repository
2. **CI Pipeline** → Build, test, and push to ACR
3. **GitOps Sync** → Apply Kubernetes manifests
4. **Health Checks** → Verify deployment success
5. **Integration Tests** → Validate PostgreSQL and Kafka connectivity

### Rollback Process
```bash
# Check deployment history
kubectl rollout history deployment/backend-contract -n mini-nbss

# Rollback to previous version
kubectl rollout undo deployment/backend-contract -n mini-nbss

# Rollback to specific revision
kubectl rollout undo deployment/backend-contract -n mini-nbss --to-revision=2
```

## 📚 Integration Testing

### Database Integration Test
```bash
# Test PostgreSQL connection
kubectl exec -n mini-nbss deployment/backend-contract -- \
  curl -s http://localhost:8080/contract/actuator/health | jq '.components.db.status'
```

### Kafka Integration Test
```bash
# Check consumer group registration
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- \
  kafka-consumer-groups.sh --bootstrap-server localhost:9092 --list | grep contract-service-group

# Send test order event
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- \
  kafka-console-producer.sh --bootstrap-server localhost:9092 --topic mininbss-orders-topic << EOF
{"eventType":"ORDER_CREATED","orderId":"TEST-001","customerId":"CUST-001","totalAmount":99.99}
EOF

# Check contract creation in logs
kubectl logs -n mini-nbss -l app=backend-contract --tail=50 | grep -i "order\|contract"
```

## 🎯 Production Considerations

### Scaling
```bash
# Scale deployment (if needed)
kubectl scale deployment backend-contract -n mini-nbss --replicas=2

# Check horizontal pod autoscaler (if configured)
kubectl get hpa -n mini-nbss
```

### Backup and Recovery
- **Database**: PostgreSQL backup handled by database team
- **Configuration**: All configurations are in Git (GitOps)
- **Secrets**: Backed up in Azure Key Vault (production)

### Disaster Recovery
1. **Database**: PostgreSQL cluster with backup/restore
2. **Kafka**: Topic replication and consumer offset management
3. **Application**: Stateless design enables quick recovery

## 📞 Support and Contacts

### Team Contacts
- **Development Team**: KT Mini NBSS Team
- **DevOps Team**: Platform Engineering
- **Database Team**: Data Engineering

### Documentation Links
- **API Documentation**: `/contract/swagger-ui.html`
- **Health Monitoring**: `/contract/actuator/health`
- **Application Logs**: Kubernetes logs via kubectl

### Emergency Procedures
1. **Service Down**: Check health probes and restart pods
2. **Database Issues**: Contact database team, check connectivity
3. **Kafka Issues**: Verify consumer group, check topic availability
4. **Performance Issues**: Check resource usage, scale if needed

---

*This README provides comprehensive guidance for deploying, managing, and troubleshooting the Contract Backend microservice in Azure AKS using GitOps methodology with PostgreSQL and Kafka integration.*

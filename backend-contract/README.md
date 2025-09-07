# Contract Backend - GitOps CI/CD Pipeline

## Overview

This directory contains the Contract Backend microservice with complete GitOps CI/CD pipeline for deployment to Azure Kubernetes Service (AKS). The deployment follows GitOps principles with declarative configuration management.

## Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Azure ACR     │    │   Azure AKS     │    │   PostgreSQL    │    │   Event Hub     │
│                 │    │                 │    │                 │    │                 │
│ backend-contract│───▶│ backend-contract│───▶│ postgres.mini-  │    │ eh-az01-sbox-   │
│   :latest       │    │   Pod (1)       │    │ nbss-postgres   │    │ poc-144         │
└─────────────────┘    └─────────────────┘    └─────────────────┘    └─────────────────┘
```

## Prerequisites

### Azure Resources
- **Subscription**: sub-az01-co001501-sbox-poc-144
- **AKS**: aks-az01-sbox-poc-144
- **Resource Group**: rg-az01-co001501-sbox-poc-144
- **ACR**: acraz01sbox144
- **Namespace**: mini-nbss

### Dependencies
- PostgreSQL service running in `mini-nbss-postgres` namespace
- Event Hub topic `mininbss-orders-topic` exists and accessible
- ACR secret configured in AKS
- kubectl and az CLI installed

## File Structure

```
backend-contract/
├── Dockerfile                    # Container image definition
├── build-and-push-acr.sh        # ACR build and push script
├── deploy-to-aks.sh             # AKS deployment script
├── undeploy-from-aks.sh         # AKS undeployment script
├── azure-pipelines.yml          # Azure DevOps pipeline
├── pom.xml                      # Maven configuration
├── src/                         # Source code
└── README.md                    # This file

gitops/k8s/backend-contract/
├── namespace.yaml               # mini-nbss namespace
├── serviceaccount.yaml          # Service account
├── secret.yaml                  # Database and Event Hub credentials
├── configmap.yaml               # Application configuration
├── deployment.yaml              # Pod deployment with health checks
├── service.yaml                 # ClusterIP service
├── kustomization.yaml           # Kustomize configuration
├── deploy-to-aks.sh             # GitOps deployment script
├── undeploy-from-aks.sh         # GitOps undeployment script
└── README.md                    # GitOps deployment guide
```

## Quick Start

### 1. Build and Deploy

```bash
# Navigate to backend-contract directory
cd backend-contract

# Build Maven project
mvn clean package -DskipTests

# Build and push Docker image to ACR
./build-and-push-acr.sh

# Deploy to AKS
./deploy-to-aks.sh
```

### 2. Verify Deployment

```bash
# Check pod status
kubectl get pods -n mini-nbss -l app.kubernetes.io/name=backend-contract

# Check service status
kubectl get svc -n mini-nbss -l app.kubernetes.io/name=backend-contract

# Port forward for testing
kubectl port-forward svc/backend-contract 8080:8080 -n mini-nbss

# Test health endpoint
curl http://localhost:8080/contract/actuator/health

# Open Swagger UI
open http://localhost:8080/contract/swagger-ui.html
```

### 3. Undeploy

```bash
# Undeploy from AKS
./undeploy-from-aks.sh
```

## Configuration

### Environment Variables

| Variable | Value | Description |
|----------|-------|-------------|
| `SPRING_DATASOURCE_URL` | `jdbc:postgresql://postgres.mini-nbss-postgres.svc.cluster.local:5432/mininbss4?useSSL=false&serverTimezone=Asia/Seoul` | PostgreSQL connection URL with FQDN |
| `SPRING_DATASOURCE_USERNAME` | `usr4` | Database username |
| `SPRING_DATASOURCE_PASSWORD` | `new1234!` | Database password |
| `SPRING_KAFKA_BOOTSTRAP_SERVERS` | `eh-az01-sbox-poc-144.servicebus.windows.net:9093` | Event Hub bootstrap servers |
| `SPRING_KAFKA_TOPIC_ORDERS` | `mininbss-orders-topic` | Event Hub topic name |
| `SERVER_PORT` | `8080` | Application port |
| `SERVER_SERVLET_CONTEXT_PATH` | `/contract` | Context path |

### Resource Limits (Educational)

```yaml
resources:
  requests:
    memory: "256Mi"
    cpu: "250m"
  limits:
    memory: "512Mi"
    cpu: "500m"
```

### Health Checks

- **Liveness Probe**: `/contract/actuator/health/liveness`
- **Readiness Probe**: `/contract/actuator/health/readiness`
- **Initial Delay**: 90s (liveness), 45s (readiness)

## CI/CD Pipeline

### Azure DevOps Pipeline

The `azure-pipelines.yml` defines a complete CI/CD pipeline:

1. **Build Stage**:
   - Maven build with dependency caching
   - Docker image build with linux/amd64 platform
   - Push to Azure Container Registry

2. **Deploy Stage**:
   - Get AKS credentials
   - Create namespace and ACR secret
   - Apply GitOps manifests
   - Update deployment with new image
   - Wait for rollout completion

### Manual CI/CD

```bash
# Build and push to ACR
./build-and-push-acr.sh

# Deploy to AKS
./deploy-to-aks.sh
```

## Event Hub Integration

### Topic Configuration

- **Topic Name**: `mininbss-orders-topic` (existing topic, not created)
- **Namespace**: `eh-az01-sbox-poc-144`
- **Partitions**: 4
- **Retention**: 24 hours
- **Cleanup Policy**: Delete

### Connection Settings

```yaml
spring:
  kafka:
    bootstrap-servers: eh-az01-sbox-poc-144.servicebus.windows.net:9093
    security:
      protocol: SASL_SSL
    sasl:
      mechanism: PLAIN
      jaas:
        config: org.apache.kafka.common.security.plain.PlainLoginModule required username="$ConnectionString" password="${EVENTHUB_CONNECTION_STRING}";
```

### Health Check Configuration

Event Hub health check is disabled to prevent connection failures from affecting application startup:

```yaml
management:
  health:
    kafka:
      enabled: false
```

## Troubleshooting

### Common Issues

#### 1. Pod Not Starting
```bash
# Check pod events
kubectl describe pod -n mini-nbss -l app.kubernetes.io/name=backend-contract

# Check pod logs
kubectl logs -n mini-nbss -l app.kubernetes.io/name=backend-contract
```

#### 2. Database Connection Issues
```bash
# Verify PostgreSQL service
kubectl get svc -n mini-nbss-postgres

# Test DNS resolution
kubectl run test-pod --image=busybox -it --rm -- nslookup postgres.mini-nbss-postgres.svc.cluster.local
```

#### 3. Event Hub Connection Issues
```bash
# Verify Event Hub topic exists
az eventhubs eventhub show \
  --name mininbss-orders-topic \
  --namespace-name eh-az01-sbox-poc-144 \
  --resource-group rg-az01-co001501-sbox-poc-144 \
  --query "{name:name, partitionCount:partitionCount, status:status}" \
  -o table

# Check Event Hub connection string in secret
kubectl get secret backend-contract-secret -n mini-nbss -o yaml
```

#### 4. Image Pull Issues
```bash
# Check ACR secret
kubectl get secret acr-secret -n mini-nbss -o yaml

# Verify image exists in ACR
az acr repository list --name acraz01sbox144
```

#### 5. Health Check Failures
```bash
# Check health endpoints directly
kubectl exec -n mini-nbss -l app.kubernetes.io/name=backend-contract -- curl localhost:8080/contract/actuator/health/liveness
```

### Log Analysis

```bash
# Application logs
kubectl logs -n mini-nbss -l app.kubernetes.io/name=backend-contract -f

# Previous container logs
kubectl logs -n mini-nbss -l app.kubernetes.io/name=backend-contract --previous
```

## Security

### Best Practices

- Database credentials stored in Kubernetes secrets
- Event Hub connection string stored in Kubernetes secrets
- Non-root user in container
- Resource limits enforced
- Health checks configured
- Network policies (if implemented)

### Security Context

```yaml
securityContext:
  allowPrivilegeEscalation: false
  runAsNonRoot: true
  runAsUser: 1000
  capabilities:
    drop:
      - ALL
```

## Monitoring

### Key Metrics

- Pod status and health
- Resource utilization (CPU/Memory)
- Database connection status
- Event Hub connection status
- API response times
- Error rates

### Useful Commands

```bash
# Resource usage
kubectl top pods -n mini-nbss -l app.kubernetes.io/name=backend-contract

# Pod status
kubectl get pods -n mini-nbss -l app.kubernetes.io/name=backend-contract -o wide

# Service endpoints
kubectl get endpoints -n mini-nbss -l app.kubernetes.io/name=backend-contract
```

## Scaling

### Horizontal Scaling

```bash
# Scale deployment
kubectl scale deployment backend-contract --replicas=3 -n mini-nbss

# Check scaling status
kubectl get pods -n mini-nbss -l app.kubernetes.io/name=backend-contract
```

### Vertical Scaling

Edit the `deployment.yaml` file to adjust resource requests and limits:

```yaml
resources:
  requests:
    memory: "512Mi"  # Increase from 256Mi
    cpu: "500m"      # Increase from 250m
  limits:
    memory: "1Gi"    # Increase from 512Mi
    cpu: "1000m"     # Increase from 500m
```

## Support

For issues and questions:

1. Check the troubleshooting section above
2. Review pod logs and events
3. Verify all prerequisites are met
4. Check Azure resource status
5. Verify Event Hub topic exists and is accessible

## Version History

- **v1.0.0**: Initial GitOps deployment with health checks, resource limits, and Event Hub integration
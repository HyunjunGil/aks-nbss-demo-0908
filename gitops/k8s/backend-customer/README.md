# Customer Backend GitOps Deployment

## 📋 Overview

This directory contains the complete GitOps deployment configuration for the Customer Backend microservice on Azure AKS. The deployment follows production-ready practices with comprehensive health monitoring, security configurations, and educational resource constraints.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Azure AKS Cluster                        │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │                  mini-nbss namespace                    │ │
│  │                                                         │ │
│  │  ┌─────────────────┐    ┌─────────────────┐            │ │
│  │  │   ConfigMap     │    │     Secret      │            │ │
│  │  │  (App Config)   │    │ (DB Credentials)│            │ │
│  │  └─────────────────┘    └─────────────────┘            │ │
│  │           │                       │                    │ │
│  │           └───────┬───────────────┘                    │ │
│  │                   │                                    │ │
│  │  ┌─────────────────▼─────────────────┐                 │ │
│  │  │          Deployment               │                 │ │
│  │  │    ┌─────────────────────────┐    │                 │ │
│  │  │    │     Pod (1 replica)     │    │                 │ │
│  │  │    │  backend-customer:8080  │    │                 │ │
│  │  │    │                         │    │                 │ │
│  │  │    │  Health Probes:         │    │                 │ │
│  │  │    │  • Liveness  (/liveness)│    │                 │ │
│  │  │    │  • Readiness (/readiness│    │                 │ │
│  │  │    │  • Startup   (/liveness)│    │                 │ │
│  │  │    └─────────────────────────┘    │                 │ │
│  │  └─────────────────┬─────────────────┘                 │ │
│  │                    │                                    │ │
│  │  ┌─────────────────▼─────────────────┐                 │ │
│  │  │          Service                  │                 │ │
│  │  │     (ClusterIP:8080)              │                 │ │
│  │  └───────────────────────────────────┘                 │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                              │
                              │ Cross-namespace connection
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                mini-nbss-mysql namespace                    │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │                    MySQL Service                        │ │
│  │           mysql:3306/mininbss1                         │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## 📁 File Structure

```
backend-customer/
├── namespace.yaml          # Namespace definition
├── serviceaccount.yaml     # Service account for pod security
├── secret.yaml            # Database credentials (Base64 encoded)
├── configmap.yaml         # Application configuration
├── deployment.yaml        # Main deployment with health probes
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

### Deployment Commands

```bash
# 1. Navigate to GitOps directory
cd gitops/k8s/backend-customer

# 2. Deploy using GitOps
./deploy-to-aks.sh

# 3. Verify deployment
kubectl get pods -n mini-nbss -l app=backend-customer
kubectl get svc backend-customer -n mini-nbss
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
| **CPU Request** | Resource guarantee | 250m |
| **CPU Limit** | Maximum CPU | 500m |
| **Memory Request** | Memory guarantee | 256Mi |
| **Memory Limit** | Maximum memory | 512Mi |
| **Replicas** | Pod count | 1 (educational) |
| **Port** | Container port | 8080 |
| **Context Path** | Application path | `/customer` |

### Health Probe Configuration

| Probe Type | Endpoint | Initial Delay | Period | Timeout | Failure Threshold |
|------------|----------|---------------|--------|---------|------------------|
| **Liveness** | `/customer/actuator/health/liveness` | 90s | 30s | 10s | 3 |
| **Readiness** | `/customer/actuator/health/readiness` | 45s | 10s | 5s | 3 |
| **Startup** | `/customer/actuator/health/liveness` | 30s | 10s | 5s | 12 |

### Environment Variables

#### From ConfigMap
- `SPRING_DATASOURCE_URL`: MySQL connection string with FQDN
- `SPRING_APPLICATION_NAME`: Service name
- `SERVER_PORT`: Application port (8080)
- `JAVA_OPTS`: JVM optimization settings
- All Spring Boot and actuator configurations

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
cd ../../../backend-customer
./create-acr-secret.sh
```

#### 2. Pod Not Ready
```bash
# Check pod status
kubectl describe pod -n mini-nbss -l app=backend-customer

# Check logs
kubectl logs -n mini-nbss -l app=backend-customer -f

# Check health endpoints
kubectl port-forward -n mini-nbss svc/backend-customer 8080:8080
curl http://localhost:8080/customer/actuator/health
```

#### 3. Database Connection Issues
```bash
# Test MySQL connectivity
kubectl run mysql-test --image=mysql:8.0 --rm -it --restart=Never -- \
  mysql -h mysql.mini-nbss-mysql.svc.cluster.local -u usr1 -p

# Check ConfigMap database URL
kubectl get configmap backend-customer-config -n mini-nbss -o yaml
```

#### 4. Health Probe Failures
```bash
# Check specific health endpoints
POD_NAME=$(kubectl get pods -n mini-nbss -l app=backend-customer -o jsonpath='{.items[0].metadata.name}')

# Test liveness
kubectl exec -n mini-nbss $POD_NAME -- curl http://localhost:8080/customer/actuator/health/liveness

# Test readiness
kubectl exec -n mini-nbss $POD_NAME -- curl http://localhost:8080/customer/actuator/health/readiness
```

### Useful Commands

```bash
# View all resources
kubectl get all -n mini-nbss -l app=backend-customer

# Watch deployment rollout
kubectl rollout status deployment/backend-customer -n mini-nbss -w

# Scale deployment
kubectl scale deployment backend-customer -n mini-nbss --replicas=2

# Update image
kubectl set image deployment/backend-customer backend-customer=acraz01sbox144.azurecr.io/backend-customer:new-tag -n mini-nbss

# Port forward for local testing
kubectl port-forward -n mini-nbss svc/backend-customer 8080:8080

# View resource usage
kubectl top pods -n mini-nbss -l app=backend-customer
```

## 📊 Monitoring and Observability

### Health Endpoints

| Endpoint | Purpose | URL |
|----------|---------|-----|
| **Health** | Overall health status | `http://backend-customer.mini-nbss.svc.cluster.local:8080/customer/actuator/health` |
| **Liveness** | Pod restart decision | `http://backend-customer.mini-nbss.svc.cluster.local:8080/customer/actuator/health/liveness` |
| **Readiness** | Traffic routing decision | `http://backend-customer.mini-nbss.svc.cluster.local:8080/customer/actuator/health/readiness` |
| **Info** | Application information | `http://backend-customer.mini-nbss.svc.cluster.local:8080/customer/actuator/info` |
| **Prometheus** | Metrics endpoint | `http://backend-customer.mini-nbss.svc.cluster.local:8080/customer/actuator/prometheus` |

### API Documentation

- **Swagger UI**: `http://backend-customer.mini-nbss.svc.cluster.local:8080/customer/swagger-ui.html`
- **OpenAPI JSON**: `http://backend-customer.mini-nbss.svc.cluster.local:8080/customer/v3/api-docs`

### Log Aggregation

```bash
# View real-time logs
kubectl logs -n mini-nbss -l app=backend-customer -f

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
kubectl rollout history deployment/backend-customer -n mini-nbss

# Rollback to previous version
kubectl rollout undo deployment/backend-customer -n mini-nbss

# Rollback to specific revision
kubectl rollout undo deployment/backend-customer -n mini-nbss --to-revision=2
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

## 📚 Additional Resources

### Documentation Links
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Kustomize Documentation](https://kustomize.io/)
- [Spring Boot Actuator](https://docs.spring.io/spring-boot/docs/current/reference/html/actuator.html)
- [Azure AKS Documentation](https://docs.microsoft.com/en-us/azure/aks/)

### Related Scripts
- `../../../backend-customer/build-and-push-acr.sh`: Build and push Docker image
- `../../../backend-customer/create-acr-secret.sh`: Create ACR authentication secret
- `../../../backend-customer/deploy-to-aks.sh`: Alternative deployment from app directory

### Support
For issues or questions, refer to the main project documentation or contact the development team.

---

*This GitOps deployment configuration provides a production-ready, secure, and observable deployment of the Customer Backend microservice on Azure AKS, following cloud-native best practices and educational constraints.*

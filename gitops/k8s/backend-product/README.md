# Product Backend GitOps Deployment

## 📋 Overview

This directory contains Kubernetes manifests for deploying the Product Backend microservice using GitOps methodology on Azure AKS.

### Service Information
- **Service Name**: `backend-product`
- **Port**: `8082`
- **Context Path**: `/product`
- **Namespace**: `mini-nbss`
- **Replicas**: 1 (educational purpose)

## 🏗️ Architecture

### Dependencies
- **MySQL Database**: `mysql.mini-nbss-mysql.svc.cluster.local:3306`
- **Redis Cache**: `mini-nbss-redis-master.mini-nbss-redis.svc.cluster.local:6379`
- **Container Registry**: `acraz01sbox144.azurecr.io`

## 📁 Manifest Files

| File | Purpose | Description |
|------|---------|-------------|
| `namespace.yaml` | Namespace | Creates mini-nbss namespace |
| `serviceaccount.yaml` | Security | Service account for pod security context |
| `secret.yaml` | Credentials | Database and Redis credentials (base64 encoded) |
| `configmap.yaml` | Configuration | Application configuration with cross-namespace FQDN |
| `deployment.yaml` | Application | Main deployment with separated health probes |
| `service.yaml` | Networking | ClusterIP service for internal communication |
| `kustomization.yaml` | Kustomize | Resource management and organization |

## 🚀 Deployment

### Prerequisites
1. Azure AKS cluster running
2. MySQL and Redis services deployed in respective namespaces
3. ACR secret created for image pulling
4. Docker image built and pushed to ACR

### Quick Deploy
```bash
# Deploy using Kustomize
kubectl apply -k .

# Or deploy individual manifests
kubectl apply -f namespace.yaml
kubectl apply -f serviceaccount.yaml
kubectl apply -f secret.yaml
kubectl apply -f configmap.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
```

### Using Deployment Script
```bash
# Make script executable and run
chmod +x deploy-to-aks.sh
./deploy-to-aks.sh
```

## ✅ Verification

### Check Deployment Status
```bash
# Check all resources
kubectl get all -n mini-nbss -l app=backend-product

# Check deployment
kubectl get deployment backend-product -n mini-nbss

# Check pods
kubectl get pods -n mini-nbss -l app=backend-product

# Check service
kubectl get service backend-product -n mini-nbss
```

### Health Check Endpoints
- **Liveness**: `http://backend-product.mini-nbss.svc.cluster.local:8082/product/actuator/health/liveness`
- **Readiness**: `http://backend-product.mini-nbss.svc.cluster.local:8082/product/actuator/health/readiness`
- **Health**: `http://backend-product.mini-nbss.svc.cluster.local:8082/product/actuator/health`
- **Swagger UI**: `http://backend-product.mini-nbss.svc.cluster.local:8082/product/swagger-ui.html`

### Port Forward for Testing
```bash
# Forward service port to local machine
kubectl port-forward -n mini-nbss svc/backend-product 8082:8082

# Test endpoints locally
curl http://localhost:8082/product/actuator/health
curl http://localhost:8082/product/swagger-ui.html
```

## 🔧 Troubleshooting

### Common Issues

#### Pod Not Starting
```bash
# Check pod logs
kubectl logs -n mini-nbss -l app=backend-product -f

# Describe pod for events
kubectl describe pod -n mini-nbss -l app=backend-product
```

#### ImagePullBackOff Error
```bash
# Check if ACR secret exists
kubectl get secret acr-secret -n mini-nbss

# Create ACR secret if missing
kubectl create secret docker-registry acr-secret \
  --docker-server=acraz01sbox144.azurecr.io \
  --docker-username=$ACR_USERNAME \
  --docker-password=$ACR_PASSWORD \
  --namespace=mini-nbss
```

#### Database Connection Issues
```bash
# Test MySQL connectivity from pod
kubectl exec -it -n mini-nbss deployment/backend-product -- \
  curl -v telnet://mysql.mini-nbss-mysql.svc.cluster.local:3306

# Check MySQL service in mysql namespace
kubectl get svc -n mini-nbss-mysql mysql
```

#### Redis Connection Issues
```bash
# Test Redis connectivity from pod
kubectl exec -it -n mini-nbss deployment/backend-product -- \
  curl -v telnet://mini-nbss-redis-master.mini-nbss-redis.svc.cluster.local:6379

# Check Redis service in redis namespace
kubectl get svc -n mini-nbss-redis mini-nbss-redis-master
```

### Resource Monitoring
```bash
# Check resource usage
kubectl top pods -n mini-nbss -l app=backend-product

# Check events
kubectl get events -n mini-nbss --sort-by=.metadata.creationTimestamp
```

## 🔄 Updates and Rollbacks

### Update Image
```bash
# Update image tag in kustomization.yaml or use kubectl
kubectl set image deployment/backend-product -n mini-nbss \
  backend-product=acraz01sbox144.azurecr.io/backend-product:v1.1.0

# Check rollout status
kubectl rollout status deployment/backend-product -n mini-nbss
```

### Rollback
```bash
# View rollout history
kubectl rollout history deployment/backend-product -n mini-nbss

# Rollback to previous version
kubectl rollout undo deployment/backend-product -n mini-nbss
```

## 🧹 Cleanup

### Remove Deployment
```bash
# Using deployment script
./undeploy-from-aks.sh

# Or manual cleanup
kubectl delete -k .
```

## 📊 Configuration Details

### Resource Limits (Educational)
- **CPU Request**: 250m
- **CPU Limit**: 500m  
- **Memory Request**: 256Mi
- **Memory Limit**: 512Mi

### Health Probe Configuration
- **Liveness Probe**: Initial delay 90s, period 30s
- **Readiness Probe**: Initial delay 45s, period 10s
- **Startup Probe**: Initial delay 30s, failure threshold 12 (2 min total)

### Security Context
- **Run as non-root**: User ID 1001
- **Security capabilities**: All capabilities dropped
- **Privilege escalation**: Disabled

---

*This deployment follows production-ready practices with educational resource constraints for the Mini NBSS platform.*

# PostgreSQL Deployment for Mini NBSS Platform

This directory contains the PostgreSQL deployment configuration for the mini-nbss platform on Azure AKS.

## Overview

PostgreSQL is used as the database for the Contract microservice in the mini-nbss platform.

## Architecture

- **Database**: PostgreSQL 15.5
- **Architecture**: Standalone (single instance)
- **Storage**: Persistent Volume with 5Gi capacity
- **Resources**: Minimal configuration for educational purposes

## Database

The deployment automatically creates and initializes databases using `initdbScripts`:

- **mininbss4** - Contract service database (user: usr4)
  - Complete contract schema with tables, views, functions, and triggers
  - Sample data for testing
- **keycloak** - Keycloak authentication database (user: keycloak)

## Files

- `deploy-postgresql.sh` - Main deployment script
- `undeploy-postgresql.sh` - Cleanup script
- `postgresql-values.yaml` - Helm chart values with initdbScripts
- `namespace.yaml` - Kubernetes namespace definition
- `templete-value.yaml` - Complete Bitnami PostgreSQL values template
- `README.md` - This documentation

## Automatic Database Initialization

The deployment uses PostgreSQL's `initdbScripts` feature to automatically:

1. **Create databases and users** (`00-create-dbs-and-users.sql`)
   - `mininbss4` database with `usr4` user
   - `keycloak` database with `keycloak` user
   - Timezone set to `Asia/Seoul`

2. **Create contract schema** (`01-create-contract-tables.sql`)
   - Tables: `contracts`, `contract_items`, `contract_status_history`, `contract_payments`, `contract_documents`
   - Views: `contract_summary`
   - Functions: `update_contract_updated_at()`
   - Triggers: Auto-update timestamps
   - Indexes: Performance optimization
   - Permissions: Full access for `usr4` user

3. **Insert sample data** (`02-insert-sample-data.sql`)
   - 3 test contracts with different types and statuses
   - Associated contract items
   - Ready for testing and development

## Prerequisites

- Azure AKS cluster access
- kubectl configured
- Helm 3.x installed
- Bitnami Helm repository added

## Deployment

### Quick Start

```bash
# Deploy PostgreSQL
./deploy-postgresql.sh

# Check deployment status
kubectl get all -n mini-nbss-postgresql

# Connect to PostgreSQL
kubectl run postgresql-client --restart='Never' --image docker.io/bitnami/postgresql:15.5-debian-12-r0 --namespace mini-nbss-postgresql --command -- psql -h mini-nbss-postgresql.mini-nbss-postgresql.svc.cluster.local -P 5432 -U postgres -d postgres
```

### Manual Deployment

```bash
# Create namespace
kubectl apply -f namespace.yaml

# Add Bitnami repository
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# Deploy PostgreSQL
helm install mini-nbss-postgresql bitnami/postgresql \
  --namespace mini-nbss-postgresql \
  --values postgresql-values.yaml \
  --wait \
  --timeout=10m
```

## Configuration

### Resource Limits

- **CPU**: 250m request, 500m limit
- **Memory**: 256Mi request, 512Mi limit
- **Storage**: 5Gi persistent volume

### Database Configuration

- **Max Connections**: 100
- **Shared Buffers**: 128MB
- **Effective Cache Size**: 256MB
- **Timezone**: Asia/Seoul
- **Character Set**: UTF-8

## Connection Information

### Internal Cluster Access

- **Host**: `mini-nbss-postgresql.mini-nbss-postgresql.svc.cluster.local`
- **Port**: `5432`
- **Postgres Password**: Stored in Kubernetes secret

### Connection String

```
jdbc:postgresql://mini-nbss-postgresql.mini-nbss-postgresql.svc.cluster.local:5432/mininbss4?user=usr4&password=usr4pass
```

## Useful Commands

### Check Status

```bash
# Check pods
kubectl get pods -n mini-nbss-postgresql

# Check services
kubectl get services -n mini-nbss-postgresql

# Check persistent volumes
kubectl get pvc -n mini-nbss-postgresql

# Check Helm release
helm status mini-nbss-postgresql -n mini-nbss-postgresql
```

### Access PostgreSQL

```bash
# Port forward for external access
kubectl port-forward -n mini-nbss-postgresql svc/mini-nbss-postgresql 5432:5432

# Connect with PostgreSQL client
kubectl run postgresql-client --restart='Never' --image docker.io/bitnami/postgresql:15.5-debian-12-r0 --namespace mini-nbss-postgresql --command -- psql -h mini-nbss-postgresql.mini-nbss-postgresql.svc.cluster.local -P 5432 -U postgres -d postgres
```

### View Logs

```bash
# PostgreSQL logs
kubectl logs -n mini-nbss-postgresql -l app.kubernetes.io/name=postgresql -f

# All resources
kubectl logs -n mini-nbss-postgresql --all-containers=true -f
```

### Database Management

```bash
# List databases
kubectl exec -n mini-nbss-postgresql -it <postgresql-pod-name> -- psql -U postgres -d postgres -c "\l"

# List users
kubectl exec -n mini-nbss-postgresql -it <postgresql-pod-name> -- psql -U postgres -d postgres -c "\du"

# Connect to specific database
kubectl exec -n mini-nbss-postgresql -it <postgresql-pod-name> -- psql -U usr4 -d mininbss4

# Create new database
kubectl exec -n mini-nbss-postgresql -it <postgresql-pod-name> -- psql -U postgres -d postgres -c "CREATE DATABASE testdb;"
```

## Troubleshooting

### Common Issues

1. **Pod not starting**
   ```bash
   kubectl describe pod -n mini-nbss-postgresql -l app.kubernetes.io/name=postgresql
   kubectl logs -n mini-nbss-postgresql -l app.kubernetes.io/name=postgresql
   ```

2. **Storage issues**
   ```bash
   kubectl get pvc -n mini-nbss-postgresql
   kubectl describe pvc -n mini-nbss-postgresql
   ```

3. **Connection issues**
   ```bash
   kubectl get svc -n mini-nbss-postgresql
   kubectl get endpoints -n mini-nbss-postgresql
   ```

4. **Database creation issues**
   ```bash
   # Check if database exists
   kubectl exec -n mini-nbss-postgresql -it <postgresql-pod-name> -- psql -U postgres -d postgres -c "\l"
   
   # Check if user exists
   kubectl exec -n mini-nbss-postgresql -it <postgresql-pod-name> -- psql -U postgres -d postgres -c "\du"
   ```

### Cleanup

```bash
# Undeploy PostgreSQL
./undeploy-postgresql.sh

# Manual cleanup
helm uninstall mini-nbss-postgresql -n mini-nbss-postgresql
kubectl delete namespace mini-nbss-postgresql
```

## Security Notes

- Postgres password is auto-generated and stored in Kubernetes secret
- Database user is created with minimal privileges
- No external access is configured (internal cluster access only)
- Security contexts are configured for non-root execution

## Monitoring

- Health checks are configured for liveness and readiness probes
- Prometheus metrics are available but disabled by default
- Logs are available through kubectl logs command

## Backup and Recovery

- Data is persisted in Kubernetes Persistent Volume
- No automated backup is configured (manual backup required)
- To backup: `kubectl exec -n mini-nbss-postgresql -it <pod-name> -- pg_dump -U postgres -d mininbss4 > backup.sql`

## Support

For issues related to PostgreSQL deployment, check:

1. Pod status and logs
2. Persistent volume claims
3. Service endpoints
4. Helm release status

## References

- [Bitnami PostgreSQL Helm Chart](https://github.com/bitnami/charts/tree/main/bitnami/postgresql)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Kubernetes PostgreSQL Examples](https://kubernetes.io/docs/tutorials/stateful-application/basic-stateful-set/)

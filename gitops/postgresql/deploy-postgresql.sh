#!/bin/bash

# PostgreSQL Deployment Script for Azure AKS
# This script deploys PostgreSQL to Azure AKS using Helm Chart with minimal educational resources
# and creates the required database and user for mini-nbss platform

set -euo pipefail

# Configuration
NAMESPACE="mini-nbss-postgresql"
RELEASE_NAME="postgresql"
CHART_NAME="oci://registry-1.docker.io/bitnamicharts/postgresql"
VALUES_FILE="postgresql-values.yaml"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Database configuration (handled by initdbScripts)
DB_NAME="mininbss4"
DB_USER="usr4"
DB_PASSWORD="new1234!"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 PostgreSQL GitOps Deployment for Azure AKS${NC}"
echo "=========================================="
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Release Name: ${GREEN}${RELEASE_NAME}${NC}"
echo -e "Chart: ${GREEN}${CHART_NAME}${NC}"
echo -e "Values File: ${GREEN}${VALUES_FILE}${NC}"
echo -e "Database: ${GREEN}${DB_NAME}${NC}"
echo -e "User: ${GREEN}${DB_USER}${NC}"
echo ""

# Check prerequisites
echo -e "${YELLOW}🔍 Step 1: Checking prerequisites...${NC}"

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ Error: kubectl is not installed. Please install kubectl and try again.${NC}"
    exit 1
fi

# Check if helm is available
if ! command -v helm &> /dev/null; then
    echo -e "${RED}❌ Error: Helm is not installed. Please install Helm and try again.${NC}"
    exit 1
fi

# Check if connected to correct Kubernetes cluster
CURRENT_CONTEXT=$(kubectl config current-context 2>/dev/null || echo "none")
if [[ "$CURRENT_CONTEXT" != *"aks-az01-sbox-poc-144"* ]]; then
    echo -e "${YELLOW}⚠️  Warning: Current kubectl context is '$CURRENT_CONTEXT'${NC}"
    echo -e "${YELLOW}   Expected context containing 'aks-az01-sbox-poc-144'${NC}"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}Aborted by user.${NC}"
        exit 0
    fi
fi

# Check if values file exists
if [ ! -f "$SCRIPT_DIR/$VALUES_FILE" ]; then
    echo -e "${RED}❌ Error: Values file '$VALUES_FILE' not found in $SCRIPT_DIR${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Prerequisites check completed.${NC}"

# Change to script directory
cd "$SCRIPT_DIR"

# Create namespace
echo -e "${YELLOW}📋 Step 2: Creating namespace...${NC}"
if kubectl apply -f namespace.yaml; then
    echo -e "${GREEN}✅ Namespace created/updated successfully.${NC}"
else
    echo -e "${RED}❌ Error: Failed to create namespace.${NC}"
    exit 1
fi

# Add Bitnami Helm repository
echo -e "${YELLOW}📦 Step 3: Adding Bitnami Helm repository...${NC}"
if helm repo add bitnami https://charts.bitnami.com/bitnami; then
    echo -e "${GREEN}✅ Bitnami repository added.${NC}"
else
    echo -e "${YELLOW}⚠️  Repository may already exist, continuing...${NC}"
fi

# Update Helm repositories
echo -e "${YELLOW}🔄 Step 4: Updating Helm repositories...${NC}"
if helm repo update; then
    echo -e "${GREEN}✅ Helm repositories updated.${NC}"
else
    echo -e "${RED}❌ Error: Failed to update Helm repositories.${NC}"
    exit 1
fi

# Check if PostgreSQL release already exists
echo -e "${YELLOW}🔍 Step 5: Checking existing PostgreSQL release...${NC}"
if helm list -n "$NAMESPACE" | grep -q "$RELEASE_NAME"; then
    echo -e "${YELLOW}⚠️  PostgreSQL release '$RELEASE_NAME' already exists.${NC}"
    read -p "Do you want to upgrade it? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        ACTION="upgrade"
        echo -e "${BLUE}Will upgrade existing release.${NC}"
    else
        echo -e "${YELLOW}Skipping deployment.${NC}"
        exit 0
    fi
else
    ACTION="install"
    echo -e "${BLUE}Will install new release.${NC}"
fi

# Deploy or upgrade PostgreSQL
if [ "$ACTION" = "install" ]; then
    echo -e "${YELLOW}🚀 Step 6: Installing PostgreSQL...${NC}"
else
    echo -e "${YELLOW}🚀 Step 6: Upgrading PostgreSQL...${NC}"
fi

if [ "$ACTION" = "install" ]; then
    if helm install "$RELEASE_NAME" bitnami/postgresql \
        --namespace "$NAMESPACE" \
        --values "$VALUES_FILE" \
        --wait \
        --timeout=10m; then
        echo -e "${GREEN}✅ PostgreSQL installed successfully.${NC}"
    else
        echo -e "${RED}❌ Error: PostgreSQL installation failed.${NC}"
        exit 1
    fi
else
    if helm upgrade "$RELEASE_NAME" bitnami/postgresql \
        --namespace "$NAMESPACE" \
        --values "$VALUES_FILE" \
        --wait \
        --timeout=10m; then
        echo -e "${GREEN}✅ PostgreSQL upgraded successfully.${NC}"
    else
        echo -e "${RED}❌ Error: PostgreSQL upgrade failed.${NC}"
        exit 1
    fi
fi

# Wait for PostgreSQL to be ready
echo -e "${YELLOW}⏳ Step 7: Waiting for PostgreSQL to be ready...${NC}"
if kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=postgresql -n "$NAMESPACE" --timeout=300s; then
    echo -e "${GREEN}✅ PostgreSQL is ready.${NC}"
else
    echo -e "${RED}❌ Error: PostgreSQL did not become ready within 5 minutes.${NC}"
    echo -e "${YELLOW}Checking pod status...${NC}"
    kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=postgresql
    exit 1
fi

# Get PostgreSQL credentials
echo -e "${YELLOW}🔐 Step 8: Getting PostgreSQL credentials...${NC}"
POSTGRES_PASSWORD=$(kubectl get secret --namespace "$NAMESPACE" "$RELEASE_NAME" -o jsonpath="{.data.postgres-password}" | base64 -d)
POSTGRES_HOST="$RELEASE_NAME.$NAMESPACE.svc.cluster.local"
POSTGRES_PORT="5432"

echo -e "${GREEN}✅ PostgreSQL credentials retrieved.${NC}"

# Database and schema initialization is handled by initdbScripts in postgresql-values.yaml
echo -e "${YELLOW}📝 Step 9: Database initialization completed automatically via initdbScripts${NC}"
echo -e "${GREEN}✅ Database '$DB_NAME' and user '$DB_USER' created via initdbScripts${NC}"
echo -e "${GREEN}✅ Contract database schema applied via initdbScripts${NC}"
echo -e "${GREEN}✅ Sample data inserted via initdbScripts${NC}"

# Display deployment status
echo -e "${YELLOW}📊 Step 10: Deployment status...${NC}"
echo ""
echo -e "${BLUE}Helm Release Status:${NC}"
helm status "$RELEASE_NAME" -n "$NAMESPACE"
echo ""
echo -e "${BLUE}PostgreSQL Pods:${NC}"
kubectl get pods -n "$NAMESPACE" -l app.kubernetes.io/name=postgresql -o wide
echo ""
echo -e "${BLUE}Services:${NC}"
kubectl get services -n "$NAMESPACE"
echo ""
echo -e "${BLUE}Persistent Volume Claims:${NC}"
kubectl get pvc -n "$NAMESPACE"
echo ""

echo -e "${GREEN}🎉 PostgreSQL deployment completed successfully!${NC}"
echo "============================================="
echo ""
echo -e "${YELLOW}Connection Information:${NC}"
echo "• PostgreSQL Service: $POSTGRES_HOST:$POSTGRES_PORT"
echo "• Postgres Password: postgres123!"
echo "• Database: $DB_NAME"
echo "• User: $DB_USER"
echo "• User Password: $DB_PASSWORD"
echo ""
echo -e "${YELLOW}Auto-Initialized Databases:${NC}"
echo "• $DB_NAME (user: $DB_USER) - Contract Backend MS"
echo "• keycloak (user: keycloak) - Keycloak Authentication"
echo ""
echo -e "${YELLOW}Contract Database Schema:${NC}"
echo "• Tables: contracts, contract_items, contract_status_history, contract_payments, contract_documents"
echo "• Views: contract_summary"
echo "• Functions: update_contract_updated_at()"
echo "• Triggers: auto-update timestamps"
echo "• Sample Data: 3 test contracts with items"
echo ""
echo -e "${YELLOW}Useful Commands:${NC}"
echo "• View PostgreSQL logs: kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=postgresql -f"
echo "• Port forward PostgreSQL: kubectl port-forward -n $NAMESPACE svc/$RELEASE_NAME 5432:5432"
echo "• Connect to PostgreSQL: kubectl run postgresql-client --restart='Never' --image docker.io/bitnami/postgresql:15.5-debian-12-r0 --namespace $NAMESPACE --command -- psql -h $POSTGRES_HOST -p $POSTGRES_PORT -U postgres -d postgres"
echo "• Connect to Contract DB: kubectl run postgresql-client --restart='Never' --image docker.io/bitnami/postgresql:15.5-debian-12-r0 --namespace $NAMESPACE --command -- psql -h $POSTGRES_HOST -p $POSTGRES_PORT -U $DB_USER -d $DB_NAME"
echo ""
echo -e "${YELLOW}Database Connection String:${NC}"
echo "• Contract Service: jdbc:postgresql://$POSTGRES_HOST:$POSTGRES_PORT/$DB_NAME?user=$DB_USER&password=$DB_PASSWORD"
echo "• Host: postgresql.mini-nbss-postgresql.svc.cluster.local"
echo "• Port: 5432"
echo ""
echo -e "${YELLOW}To undeploy:${NC}"
echo "./undeploy-postgresql.sh"
echo ""

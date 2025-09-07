#!/bin/bash

# Redis Deployment Script for Azure AKS
# This script deploys Redis to Azure AKS using Helm Chart

set -e

echo "========================================="
echo "Redis Deployment for Mini NBSS"
echo "========================================="

# Variables
NAMESPACE="mini-nbss-redis"
RELEASE_NAME="mini-nbss-redis"
CHART_NAME="bitnami/redis"
VALUES_FILE="redis-values.yaml"

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "Error: kubectl is not installed or not in PATH"
    exit 1
fi

# Check if helm is available
if ! command -v helm &> /dev/null; then
    echo "Error: helm is not installed or not in PATH"
    exit 1
fi

# Check if AKS cluster is accessible
echo "Checking AKS cluster connectivity..."
if ! kubectl cluster-info &> /dev/null; then
    echo "Error: Cannot connect to AKS cluster. Please check your kubeconfig."
    exit 1
fi

echo "✓ AKS cluster is accessible"

# Add Bitnami Helm repository
echo "Adding Bitnami Helm repository..."
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

echo "✓ Bitnami repository added and updated"

# Create namespace if it doesn't exist
echo "Creating namespace: $NAMESPACE"
kubectl apply -f namespace.yaml

echo "✓ Namespace created/updated"

# Deploy Redis using Helm
echo "Deploying Redis with Helm..."
helm upgrade --install $RELEASE_NAME $CHART_NAME \
    --namespace $NAMESPACE \
    --values $VALUES_FILE \
    --wait \
    --timeout 300s

echo "✓ Redis deployed successfully"

# Wait for Redis to be ready
echo "Waiting for Redis to be ready..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=redis -n $NAMESPACE --timeout=300s

echo "✓ Redis is ready"

# Display deployment information
echo ""
echo "========================================="
echo "Deployment Information"
echo "========================================="
echo "Namespace: $NAMESPACE"
echo "Release Name: $RELEASE_NAME"
echo "Chart: $CHART_NAME"
echo ""

# Show pods
echo "Redis Pods:"
kubectl get pods -n $NAMESPACE -l app.kubernetes.io/name=redis

echo ""

# Show services
echo "Redis Services:"
kubectl get services -n $NAMESPACE -l app.kubernetes.io/name=redis

echo ""

# Connection information
echo "========================================="
echo "Connection Information"
echo "========================================="
echo "To connect to Redis from within the cluster:"
echo "  Host: $RELEASE_NAME-master.$NAMESPACE.svc.cluster.local"
echo "  Port: 6379"
echo ""
echo "To connect from outside the cluster (port-forward):"
echo "  kubectl port-forward -n $NAMESPACE svc/$RELEASE_NAME-master 6379:6379"
echo ""

echo "========================================="
echo "Redis deployment completed successfully!"
echo "========================================="

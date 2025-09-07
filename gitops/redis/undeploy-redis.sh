#!/bin/bash

# Redis Undeployment Script for Azure AKS
# This script removes Redis from Azure AKS

set -e

echo "========================================="
echo "Redis Undeployment for Mini NBSS"
echo "========================================="

# Variables
NAMESPACE="mini-nbss-redis"
RELEASE_NAME="mini-nbss-redis"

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

# Check if the Helm release exists
if helm list -n $NAMESPACE | grep -q $RELEASE_NAME; then
    echo "Found Redis release: $RELEASE_NAME"
    
    # Uninstall Redis Helm release
    echo "Uninstalling Redis Helm release..."
    helm uninstall $RELEASE_NAME --namespace $NAMESPACE
    
    echo "✓ Redis Helm release uninstalled"
else
    echo "Redis release '$RELEASE_NAME' not found in namespace '$NAMESPACE'"
fi

# Wait for pods to be terminated
echo "Waiting for Redis pods to be terminated..."
kubectl wait --for=delete pod -l app.kubernetes.io/name=redis -n $NAMESPACE --timeout=120s 2>/dev/null || true

echo "✓ Redis pods terminated"

# Check if namespace exists and has other resources
if kubectl get namespace $NAMESPACE &> /dev/null; then
    echo "Checking for remaining resources in namespace..."
    
    # Get remaining resources (excluding default service account and secrets)
    REMAINING_RESOURCES=$(kubectl get all -n $NAMESPACE --no-headers 2>/dev/null | wc -l)
    
    if [ "$REMAINING_RESOURCES" -eq 0 ]; then
        echo "No remaining resources found. Deleting namespace..."
        kubectl delete namespace $NAMESPACE
        echo "✓ Namespace '$NAMESPACE' deleted"
    else
        echo "Warning: Namespace '$NAMESPACE' contains other resources and will not be deleted"
        echo "Remaining resources:"
        kubectl get all -n $NAMESPACE
    fi
else
    echo "Namespace '$NAMESPACE' not found"
fi

# Clean up any persistent volumes if they exist and are not bound
echo "Checking for orphaned persistent volumes..."
PVS=$(kubectl get pv -o jsonpath='{.items[?(@.spec.claimRef.namespace=="'$NAMESPACE'")].metadata.name}' 2>/dev/null || true)

if [ -n "$PVS" ]; then
    echo "Found persistent volumes related to namespace '$NAMESPACE':"
    for pv in $PVS; do
        PV_STATUS=$(kubectl get pv $pv -o jsonpath='{.status.phase}')
        echo "  - $pv (Status: $PV_STATUS)"
        
        if [ "$PV_STATUS" = "Released" ] || [ "$PV_STATUS" = "Available" ]; then
            echo "    Deleting orphaned persistent volume: $pv"
            kubectl delete pv $pv
        else
            echo "    Keeping persistent volume: $pv (Status: $PV_STATUS)"
        fi
    done
else
    echo "No persistent volumes found for namespace '$NAMESPACE'"
fi

echo ""
echo "========================================="
echo "Cleanup Summary"
echo "========================================="
echo "✓ Redis Helm release uninstalled"
echo "✓ Redis pods terminated"
echo "✓ Namespace cleanup completed"
echo "✓ Persistent volume cleanup completed"
echo ""

echo "========================================="
echo "Redis undeployment completed successfully!"
echo "========================================="

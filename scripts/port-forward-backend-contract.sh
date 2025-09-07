#!/bin/bash

# Port Forward Script for Contract Backend Service
# This script creates a port forward to access the Contract Backend service locally

set -euo pipefail

# Configuration
NAMESPACE="mini-nbss"
SERVICE_NAME="backend-contract"
LOCAL_PORT="8080"
SERVICE_PORT="8080"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔌 Contract Backend Port Forward${NC}"
echo "=================================="
echo -e "Service: ${GREEN}${SERVICE_NAME}${NC}"
echo -e "Namespace: ${GREEN}${NAMESPACE}${NC}"
echo -e "Local Port: ${GREEN}${LOCAL_PORT}${NC}"
echo -e "Service Port: ${GREEN}${SERVICE_PORT}${NC}"
echo ""

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ Error: kubectl is not installed.${NC}"
    exit 1
fi

# Check if service exists
if ! kubectl get service "$SERVICE_NAME" -n "$NAMESPACE" > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Service '$SERVICE_NAME' not found in namespace '$NAMESPACE'.${NC}"
    echo -e "${YELLOW}Available services in namespace:${NC}"
    kubectl get services -n "$NAMESPACE" 2>/dev/null || echo "No services found"
    exit 1
fi

# Check if pods are running
RUNNING_PODS=$(kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
if [ "$RUNNING_PODS" -eq 0 ]; then
    echo -e "${RED}❌ Error: No running pods found for service '$SERVICE_NAME'.${NC}"
    echo -e "${YELLOW}Pod status:${NC}"
    kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" 2>/dev/null || echo "No pods found"
    exit 1
fi

echo -e "${GREEN}✅ Service and pods are ready${NC}"
echo ""

# Display service information
echo -e "${YELLOW}Service Information:${NC}"
kubectl get service "$SERVICE_NAME" -n "$NAMESPACE" -o wide
echo ""

echo -e "${YELLOW}Pod Information:${NC}"
kubectl get pods -n "$NAMESPACE" -l app="$SERVICE_NAME" -o wide
echo ""

echo -e "${YELLOW}🚀 Starting port forward...${NC}"
echo -e "${BLUE}Access the service at: http://localhost:${LOCAL_PORT}/contract${NC}"
echo ""
echo -e "${YELLOW}Available endpoints:${NC}"
echo -e "• Health Check: ${BLUE}http://localhost:${LOCAL_PORT}/contract/actuator/health${NC}"
echo -e "• Liveness Probe: ${BLUE}http://localhost:${LOCAL_PORT}/contract/actuator/health/liveness${NC}"
echo -e "• Readiness Probe: ${BLUE}http://localhost:${LOCAL_PORT}/contract/actuator/health/readiness${NC}"
echo -e "• Swagger UI: ${BLUE}http://localhost:${LOCAL_PORT}/contract/swagger-ui.html${NC}"
echo -e "• API Documentation: ${BLUE}http://localhost:${LOCAL_PORT}/contract/v3/api-docs${NC}"
echo ""
echo -e "${YELLOW}Contract API endpoints:${NC}"
echo -e "• GET /contract/api/contracts - List all contracts${NC}"
echo -e "• POST /contract/api/contracts - Create new contract${NC}"
echo -e "• GET /contract/api/contracts/{id} - Get contract by ID${NC}"
echo -e "• PUT /contract/api/contracts/{id} - Update contract${NC}"
echo -e "• DELETE /contract/api/contracts/{id} - Delete contract${NC}"
echo ""
echo -e "${RED}Press Ctrl+C to stop port forwarding${NC}"
echo ""

# Create port forward
kubectl port-forward -n "$NAMESPACE" service/"$SERVICE_NAME" "${LOCAL_PORT}:${SERVICE_PORT}"
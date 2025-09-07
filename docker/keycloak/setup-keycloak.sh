#!/bin/bash

# Keycloak Configuration Script
# This script configures Keycloak with the required realm, users, and clients

KEYCLOAK_URL="http://localhost:8090"
ADMIN_USERNAME="admin"
ADMIN_PASSWORD="admin1234@"
REALM_NAME="mininbss"

echo "=== Keycloak Configuration Script ==="

# Function to get admin access token
get_admin_token() {
    echo "Getting admin access token..."
    TOKEN_RESPONSE=$(curl -s -X POST "$KEYCLOAK_URL/realms/master/protocol/openid-connect/token" \
        -H "Content-Type: application/x-www-form-urlencoded" \
        -d "username=$ADMIN_USERNAME&password=$ADMIN_PASSWORD&grant_type=password&client_id=admin-cli")
    
    ACCESS_TOKEN=$(echo $TOKEN_RESPONSE | jq -r '.access_token')
    
    if [ "$ACCESS_TOKEN" = "null" ] || [ -z "$ACCESS_TOKEN" ]; then
        echo "Failed to get access token"
        echo "Response: $TOKEN_RESPONSE"
        exit 1
    fi
    
    echo "Access token obtained successfully"
}

# Function to create realm
create_realm() {
    echo "Creating realm: $REALM_NAME"
    
    REALM_DATA='{
        "realm": "'$REALM_NAME'",
        "displayName": "Mini NBSS",
        "enabled": true
    }'
    
    RESPONSE=$(curl -s -w "%{http_code}" -X POST "$KEYCLOAK_URL/admin/realms" \
        -H "Authorization: Bearer $ACCESS_TOKEN" \
        -H "Content-Type: application/json" \
        -d "$REALM_DATA")
    
    HTTP_CODE="${RESPONSE: -3}"
    RESPONSE_BODY="${RESPONSE%???}"
    
    if [ "$HTTP_CODE" = "201" ]; then
        echo "Realm created successfully"
    else
        echo "Failed to create realm. HTTP Code: $HTTP_CODE"
        echo "Response: $RESPONSE_BODY"
    fi
}

# Function to create user
create_user() {
    local username=$1
    local email=$2
    local first_name=$3
    local last_name=$4
    local password=$5
    
    echo "Creating user: $username"
    
    USER_DATA='{
        "username": "'$username'",
        "email": "'$email'",
        "firstName": "'$first_name'",
        "lastName": "'$last_name'",
        "enabled": true,
        "emailVerified": true,
        "credentials": [{
            "type": "password",
            "value": "'$password'",
            "temporary": false
        }]
    }'
    
    RESPONSE=$(curl -s -w "%{http_code}" -X POST "$KEYCLOAK_URL/admin/realms/$REALM_NAME/users" \
        -H "Authorization: Bearer $ACCESS_TOKEN" \
        -H "Content-Type: application/json" \
        -d "$USER_DATA")
    
    HTTP_CODE="${RESPONSE: -3}"
    RESPONSE_BODY="${RESPONSE%???}"
    
    if [ "$HTTP_CODE" = "201" ]; then
        echo "User $username created successfully"
    else
        echo "Failed to create user $username. HTTP Code: $HTTP_CODE"
        echo "Response: $RESPONSE_BODY"
    fi
}

# Function to create client
create_client() {
    local client_id=$1
    local name=$2
    local client_data=$3
    
    echo "Creating client: $client_id"
    
    RESPONSE=$(curl -s -w "%{http_code}" -X POST "$KEYCLOAK_URL/admin/realms/$REALM_NAME/clients" \
        -H "Authorization: Bearer $ACCESS_TOKEN" \
        -H "Content-Type: application/json" \
        -d "$client_data")
    
    HTTP_CODE="${RESPONSE: -3}"
    RESPONSE_BODY="${RESPONSE%???}"
    
    if [ "$HTTP_CODE" = "201" ]; then
        echo "Client $client_id created successfully"
    else
        echo "Failed to create client $client_id. HTTP Code: $HTTP_CODE"
        echo "Response: $RESPONSE_BODY"
    fi
}

# Main execution
echo "Starting Keycloak configuration..."

# Get admin token
get_admin_token

# Create realm
create_realm

# Create users
create_user "ord" "ord@kt.com" "Kim" "Order" "new1234!"
create_user "bill" "bcc@kt.com" "Lee" "Billing" "new1234!"
create_user "b2c" "b2c@kt.com" "Park" "Crm" "new1234!"
create_user "rds" "rds@kt.com" "Choi" "Rds" "new1234!"

# Create backend client
BACKEND_CLIENT_DATA='{
    "clientId": "backend",
    "name": "BackEnd",
    "bearerOnly": true,
    "standardFlowEnabled": false,
    "implicitFlowEnabled": false,
    "directAccessGrantsEnabled": false,
    "enabled": true
}'
create_client "backend" "BackEnd" "$BACKEND_CLIENT_DATA"

# Create apigw client
APIGW_CLIENT_DATA='{
    "clientId": "apigw",
    "name": "API Gateway",
    "publicClient": false,
    "redirectUris": ["http://localhost:8080/login/oauth2/code/keycloak"],
    "baseUrl": "http://localhost:8080",
    "standardFlowEnabled": true,
    "serviceAccountsEnabled": false,
    "enabled": true
}'
create_client "apigw" "API Gateway" "$APIGW_CLIENT_DATA"

# Create frontend client
FRONTEND_CLIENT_DATA='{
    "clientId": "frontend",
    "name": "FrontEnd",
    "publicClient": true,
    "redirectUris": ["http://localhost:3000/callback", "http://localhost:3000/silent-check-sso.html", "http://localhost:3000/*"],
    "webOrigins": ["http://localhost:3000"],
    "baseUrl": "http://localhost:3000",
    "standardFlowEnabled": true,
    "implicitFlowEnabled": false,
    "enabled": true
}'
create_client "frontend" "FrontEnd" "$FRONTEND_CLIENT_DATA"

echo "=== Keycloak configuration completed ==="
echo "Admin Console: http://localhost:8090"
echo "Realm: $REALM_NAME"
echo "Users: ord, bill, b2c, rds"
echo "Clients: backend, apigw, frontend"

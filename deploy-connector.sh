#!/bin/bash

echo "Deploying SQL Server Connector..."

# Load environment variables
if [ -f .env ]; then
    set -a
    # Use export to properly handle semicolons in values
    export $(grep -v '^#' .env | xargs -d '\n')
    set +a
else
    echo "ERROR: .env file not found!"
    exit 1
fi

# Wait for Kafka Connect to be ready
echo "Waiting for Kafka Connect..."
until curl -s http://localhost:8083/ > /dev/null; do
    echo "Kafka Connect not ready, waiting..."
    sleep 5
done
echo "Kafka Connect is ready!"

# Delete existing connector if it exists
echo "Checking for existing connector..."
if curl -s http://localhost:8083/connectors/sqlserver-connector > /dev/null 2>&1; then
    echo "Deleting existing connector..."
    curl -X DELETE http://localhost:8083/connectors/sqlserver-connector
    echo "Waiting for connector deletion to complete..."
    sleep 5
else
    echo "No existing connector found."
fi

# Deploy connector
echo "Deploying connector..."
export ConnectionString='$ConnectionString'
export EH_NAMESPACE
# Escape the connection string for sed
EH_CONNECTION_ESCAPED=$(printf '%s\n' "$EH_CONNECTION" | sed 's/[[\.*^$()+?{|]/\\&/g')
# Use sed with different delimiter to avoid issues with semicolons and slashes
sed "s|\${EH_NAMESPACE}|$EH_NAMESPACE|g; s|\${EH_CONNECTION}|$EH_CONNECTION_ESCAPED|g; s|PLACEHOLDER_CONNECTION_STRING|\$ConnectionString|g" connectors/sqlconnector.json > /tmp/connector.json

curl -X POST -H "Content-Type: application/json" \
  --data @/tmp/connector.json \
  http://localhost:8083/connectors

# Check status
echo "Checking connector status..."
sleep 3
curl -s http://localhost:8083/connectors/sqlserver-connector-v2/status

echo "Deployment completed!"

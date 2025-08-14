#!/bin/bash

echo "Starting Debezium setup for movies table tracking..."

# Function to wait for service to be ready
wait_for_service() {
    local service_name=$1
    local url=$2
    local max_attempts=30
    local attempt=1
    
    echo "Waiting for $service_name to be ready..."
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "$url" > /dev/null 2>&1; then
            echo "$service_name is ready!"
            return 0
        fi
        
        echo "   Attempt $attempt/$max_attempts - $service_name not ready yet..."
        sleep 10
        attempt=$((attempt + 1))
    done
    
    echo "$service_name failed to start within expected time"
    return 1
}

# Start all services
echo "Starting Docker Compose services..."
docker-compose up -d

# Wait for Kafka Connect to be ready
if ! wait_for_service "Kafka Connect" "http://localhost:8083"; then
    echo "Failed to start Kafka Connect. Exiting..."
    exit 1
fi

# Wait a bit more for internal initialization
echo "Waiting for Kafka Connect internal initialization..."
sleep 30

# Check if connector already exists
echo "Checking if movies-connector already exists..."
if curl -f -s "http://localhost:8083/connectors/movies-connector" > /dev/null 2>&1; then
    echo "Deleting existing movies-connector..."
    curl -X DELETE "http://localhost:8083/connectors/movies-connector"
    sleep 5
fi

# Deploy the Debezium connector
echo "Deploying Debezium SQL Server connector for movies table..."
response=$(curl -s -w "%{http_code}" -X POST \
    -H "Content-Type: application/json" \
    --data @debezium-sqlserver-connector.json \
    http://localhost:8083/connectors)

http_code="${response: -3}"
response_body="${response%???}"

if [ "$http_code" = "201" ] || [ "$http_code" = "200" ]; then
    echo "Debezium connector deployed successfully!"
    echo "Response: $response_body"
else
    echo "Failed to deploy connector. HTTP Code: $http_code"
    echo "Response: $response_body"
    exit 1
fi

# Wait for connector to be running
echo "Waiting for connector to start..."
sleep 10

# Check connector status
echo "Checking connector status..."
status_response=$(curl -s "http://localhost:8083/connectors/movies-connector/status")
echo "Connector Status: $status_response"

# List available topics
echo "Listing Kafka topics..."
docker exec kafka kafka-topics --bootstrap-server localhost:9092 --list

echo ""
echo "Debezium setup completed!"
echo ""
echo "Access Points:"
echo "   - Kafka UI: http://localhost:8080"
echo "   - Kafka Connect REST API: http://localhost:8083"
echo "   - SQL Server: localhost:1433"
echo ""
echo "To monitor changes:"
echo "   - Check Kafka UI at http://localhost:8080"
echo "   - Look for topic: contoso.cso.movies"
echo ""
echo "To test the setup:"
echo "   - Connect to SQL Server and modify records in cso.movies table"
echo "   - Watch the changes appear in Kafka topics"
echo ""
echo "Useful commands:"
echo "   - Check connector status: curl http://localhost:8083/connectors/movies-connector/status"
echo "   - List connectors: curl http://localhost:8083/connectors"
echo "   - View connector config: curl http://localhost:8083/connectors/movies-connector/config"

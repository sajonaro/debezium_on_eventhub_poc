#!/bin/bash

echo "Testing Debezium movies table change tracking..."

# Function to execute SQL commands
execute_sql() {
    local sql_command="$1"
    echo "Executing: $sql_command"
    docker exec -it mssql-server /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P 'TempSA_Password123!' -C -Q "$sql_command"
}

# Function to consume Kafka messages
consume_messages() {
    local topic="$1"
    local timeout="$2"
    echo "Consuming messages from topic: $topic (timeout: ${timeout}s)"
    timeout $timeout docker exec kafka kafka-console-consumer --bootstrap-server localhost:9092 --topic "$topic" --from-beginning --timeout-ms 10000 2>/dev/null || true
}

echo ""
echo "Step 1: Insert a new movie record"
execute_sql "USE ContosoRetailDW; INSERT INTO cso.movies (title, director, release_year, genre, rating, duration_minutes, budget, box_office, description) VALUES ('Test Movie', 'Test Director', 2024, 'Action', 8.5, 120, 50000000, 150000000, 'A test movie for Debezium tracking');"

echo ""
echo "Step 2: Check Kafka topic for INSERT event (waiting 15 seconds)"
consume_messages "contoso.cso.movies" 15

echo ""
echo "Step 3: Update the movie record"
execute_sql "USE ContosoRetailDW; UPDATE cso.movies SET rating = 9.0, description = 'Updated test movie for Debezium tracking' WHERE title = 'Test Movie';"

echo ""
echo "Step 4: Check Kafka topic for UPDATE event (waiting 15 seconds)"
consume_messages "contoso.cso.movies" 15

echo ""
echo "Step 5: Delete the movie record"
execute_sql "USE ContosoRetailDW; DELETE FROM cso.movies WHERE title = 'Test Movie';"

echo ""
echo "Step 6: Check Kafka topic for DELETE event (waiting 15 seconds)"
consume_messages "contoso.cso.movies" 15

echo ""
echo "Test completed! Check the output above for change events."
echo "You can also view the events in Kafka UI at http://localhost:8080"

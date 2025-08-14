#!/bin/bash

echo "Populating movies table in ContosoRetailDW database..."
echo ""

# Navigate to the script directory
cd "$(dirname "$0")"

# Check if the MSSQL container is running
if ! docker ps | grep -q "mssql-server"; then
    echo "Error: MSSQL container is not running!"
    echo "Please start it first by running: docker-compose up -d"
    exit 1
fi

echo "Executing SQL script to populate movies table..."
echo ""

# Execute the SQL script using sqlcmd in the container
docker exec -i mssql-server /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "TempSA_Password123!" -C -i /dev/stdin < init-db.sql/populate-movies.sql

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Movies table populated successfully!"
    echo ""
    echo "You can now query the movies table using:"
    echo "SELECT * FROM cso.movies;"
    echo ""
    echo "Connection details:"
    echo "Server: localhost,1433"
    echo "Database: ContosoRetailDW"
    echo "Username: sa"
    echo "Password: TempSA_Password123!"
else
    echo ""
    echo "❌ Error occurred while populating movies table."
    echo "Please check the error messages above."
fi

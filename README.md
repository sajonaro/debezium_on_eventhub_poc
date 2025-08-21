# Debezium Change Data Capture Setup

This project also demonstrates how to set up Debezium to track changes in the SQL Server database (specifically the movies table) using Docker Compose.

## Debezium Architecture

The Debezium setup includes:
- **SQL Server 2022**: Database with CDC enabled on the movies table
- **Debezium Kafka Connect**: Change data capture connector
- **EventHub**: Azure's managed service  -  a scalable event streaming service for ingesting and processing large volumes of real-time data.
 


## Prerequisites for working with Debezium on EventHub

- Use Premium (and above) tier of EH , because internal Debezium's' topics use cleanup.policy=compact , which is only available in Premium and above tiers

## Quick Start with Debezium

1. **Start all services and configure Debezium:**
   ```bash
   #start the stack
   $ docker compose up --build
   #apply connector
   $ ./deploy-connector.sh
   #initiate changes in tables via script
   $ ./populate-movies.sh
   ```



## Manual Debezium Setup Steps

If you prefer to set up manually:

1. **Start the services:**
   ```bash
   docker-compose up -d
   ```

2. **Wait for services to be ready (about 2-3 minutes)**

3. **Deploy the Debezium connector:**
   ```bash
   curl -X POST -H "Content-Type: application/json" \
        --data @debezium-sqlserver-connector.json \
        http://localhost:8083/connectors
   ```
4. **Check eventhub namespace is avaialble:**
   ```bash
   # this will execute default command 'kafkacat -b broker -L' to list all topics
   $ docker compose run kafkacat 
   ```


## Movies Table Schema

The movies table structure being tracked:
```sql
CREATE TABLE cso.movies (
    id INT IDENTITY(1,1) PRIMARY KEY,
    title NVARCHAR(255) NOT NULL,
    director NVARCHAR(255),
    release_year INT,
    genre NVARCHAR(100),
    rating DECIMAL(3,1),
    duration_minutes INT,
    budget BIGINT,
    box_office BIGINT,
    description NVARCHAR(MAX),
    created_at DATETIME2 DEFAULT GETDATE(),
    updated_at DATETIME2 DEFAULT GETDATE()
);
```

## Kafka Topics

Debezium creates the following topics:
- `contoso.cso.movies`: Change events for the movies table
- `contoso.dbhistory`: Database schema history
- `debezium_connect_configs`: Connector configurations
- `debezium_connect_offsets`: Connector offsets
- `debezium_connect_statuses`: Connector status

## Change Event Format

Each change event contains:
- **op**: Operation type (c=create, u=update, d=delete, r=read)
- **ts_ms**: Timestamp of the change
- **source**: Source information (database, table, etc.)
- **before**: Previous values (for updates and deletes)
- **after**: New values (for creates and updates)

Example INSERT event:
```json
{
  "op": "c",
  "ts_ms": 1692057600000,
  "source": {
    "version": "2.4.0.Final",
    "connector": "sqlserver",
    "name": "contoso",
    "ts_ms": 1692057600000,
    "snapshot": "false",
    "db": "ContosoRetailDW",
    "schema": "cso",
    "table": "movies"
  },
  "after": {
    "id": 26,
    "title": "New Movie",
    "director": "New Director",
    "release_year": 2024,
    "genre": "Action",
    "rating": 8.5,
    "duration_minutes": 120,
    "budget": 50000000,
    "box_office": 150000000,
    "description": "A new movie",
    "created_at": "2024-08-15T00:00:00Z",
    "updated_at": "2024-08-15T00:00:00Z"
  }
}
```

## Monitoring and Management

### Check connector status:
```bash
curl http://localhost:8083/connectors/movies-connector/status
```

### List all connectors:
```bash
curl http://localhost:8083/connectors
```

### View connector configuration:
```bash
curl http://localhost:8083/connectors/movies-connector/config
```

### Consume messages from command line:
```bash
docker exec kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic contoso.cso.movies \
  --from-beginning
```

## Testing Changes

You can test the change tracking by modifying data in the movies table:

```sql
-- Insert a new movie
USE ContosoRetailDW;
INSERT INTO cso.movies (title, director, release_year, genre, rating) 
VALUES ('Test Movie', 'Test Director', 2024, 'Drama', 8.0);

-- Update the movie
UPDATE cso.movies SET rating = 9.0 WHERE title = 'Test Movie';

-- Delete the movie
DELETE FROM cso.movies WHERE title = 'Test Movie';
```

Each operation will generate a corresponding change event in the Kafka topic.

## Troubleshooting Debezium

### Services not starting:
- Check if required ports are available
- Ensure Docker has enough memory allocated
- Check logs: `docker-compose logs [service-name]`

### Connector deployment fails:
- Verify Kafka Connect is running: `curl http://localhost:8083`
- Check connector logs: `docker logs kafka-connect`
- Ensure SQL Server is accessible from the connector

### No change events appearing:
- Verify CDC is enabled on the database and table
- Check connector status for errors
- Ensure SQL Server Agent is running (required for CDC)

### Common commands for debugging:
```bash
# View all container logs
docker-compose logs

# View specific service logs
docker-compose logs kafka-connect

# Restart services
docker-compose restart

# Stop all services
docker-compose down

# Stop and remove volumes (clean slate)
docker-compose down -v
```

## Debezium Configuration Details

### Connector Configuration

Key configuration options in `debezium-sqlserver-connector.json`:

- `table.include.list`: Specifies which tables to track (cso.movies)
- `snapshot.mode`: How to handle initial data (initial = full snapshot)
- `transforms`: Data transformation pipeline (unwrap CDC envelope)
- `database.encrypt`: Disabled for local development

### Docker Compose Services

- **mssql**: SQL Server with CDC enabled
- **zookeeper**: Kafka coordination (port 2181)
- **kafka**: Message broker (port 9092)
- **kafka-connect**: Debezium connector runtime (port 8083)
- **kafka-ui**: Web interface for monitoring (port 8080)

## Next Steps

This POC can be extended to:
- Track additional tables
- Integrate with Azure Event Hubs
- Add data transformation pipelines
- Implement event-driven microservices
- Set up monitoring and alerting

## Debezium Files

- `docker-compose.yaml`: Service definitions (updated with Kafka/Debezium services)
- `debezium-sqlserver-connector.json`: Connector configuration
- `setup-debezium.sh`: Automated setup script
- `test-movies-changes.sh`: Test script for change tracking


# Contoso Retail Data Warehouse - Sample Database

This setup includes the Contoso Retail Data Warehouse sample database that gets automatically created when you start the SQL Server container.

## What's Included

### Database Structure
The Contoso database includes:

**Dimension Tables:**
- `DimCurrency` - Currency information (USD, EUR, GBP, CAD, JPY)
- `DimChannel` - Sales channels (Store, Online, Catalog, Reseller)
- `DimGeography` - Geographic locations (cities across North America, Europe, Asia)
- `DimProductCategory` - Product categories (Audio, TV & Video, Computers, etc.)
- `DimProductSubcategory` - Product subcategories
- `DimProduct` - Contoso products with pricing and details
- `DimStore` - Contoso retail stores worldwide
- `DimCustomer` - Customer information
- `DimDate` - Complete date dimension for 2023
- `DimPromotion` - Sales promotions and discounts

**Fact Tables:**
- `FactSales` - In-store sales transactions
- `FactOnlineSales` - Online sales transactions

**Views:**
- `vw_SalesByProduct` - Sales aggregated by product
- `vw_SalesByStore` - Sales aggregated by store
- `vw_SalesByMonth` - Sales aggregated by month

## Quick Start

1. **Start the database:**
   ```bash
   docker-compose up -d
   ```

2. **Wait for initialization:**
   The Contoso database will automatically be created and populated with sample data. This takes about 1-2 minutes.

3. **Connect to the Contoso database:**
   - **Server:** localhost,1433 (or WSL IP from script above)
   - **Database:** ContosoRetailDW
   - **Username:** sa
   - **Password:** TempSA_Password123!

4. **Verify the Contoso setup:**
   ```bash
   docker exec mssql-server /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P TempSA_Password123! -C -d ContosoRetailDW -Q "SELECT COUNT(*) as TableCount FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'cso'"
   ```

## Sample Queries

### Sales by Product Brand
```sql
USE ContosoRetailDW;

SELECT  
    SUM(f.[SalesAmount]) AS [sales_by_brand_amount],
    p.[BrandName]
FROM [cso].[FactSales] AS f
JOIN [cso].[DimProduct] AS p ON f.[ProductKey] = p.[ProductKey]
GROUP BY p.[BrandName]
ORDER BY [sales_by_brand_amount] DESC;
```

### Sales by Product Category
```sql
SELECT 
    pc.ProductCategoryName,
    SUM(fs.SalesAmount) AS TotalSales,
    SUM(fs.SalesQuantity) AS TotalQuantity
FROM [cso].[FactSales] fs
    INNER JOIN [cso].[DimProduct] p ON fs.ProductKey = p.ProductKey
    INNER JOIN [cso].[DimProductSubcategory] psc ON p.ProductSubcategoryKey = psc.ProductSubcategoryKey
    INNER JOIN [cso].[DimProductCategory] pc ON psc.ProductCategoryKey = pc.ProductCategoryKey
GROUP BY pc.ProductCategoryName
ORDER BY TotalSales DESC;
```

### Monthly Sales Trend
```sql
SELECT 
    d.CalendarMonthLabel,
    SUM(fs.SalesAmount) AS MonthlySales
FROM [cso].[FactSales] fs
    INNER JOIN [cso].[DimDate] d ON fs.DateKey = d.Datekey
GROUP BY d.CalendarMonth, d.CalendarMonthLabel
ORDER BY d.CalendarMonth;
```

### Store Performance
```sql
SELECT 
    s.StoreName,
    g.CityName,
    g.RegionCountryName,
    SUM(fs.SalesAmount) AS TotalSales,
    COUNT(*) AS TransactionCount
FROM [cso].[FactSales] fs
    INNER JOIN [cso].[DimStore] s ON fs.StoreKey = s.StoreKey
    INNER JOIN [cso].[DimGeography] g ON s.GeographyKey = g.GeographyKey
GROUP BY s.StoreName, g.CityName, g.RegionCountryName
ORDER BY TotalSales DESC;
```

## Database Schema

The Contoso database follows a star schema design typical for data warehouses:

```
FactSales (Fact Table)
├── DimDate (Date dimension)
├── DimChannel (Sales channel)
├── DimStore (Store information)
├── DimProduct (Product details)
├── DimPromotion (Promotions/discounts)
└── DimCurrency (Currency information)

FactOnlineSales (Fact Table)
├── DimDate
├── DimStore
├── DimProduct
├── DimPromotion
├── DimCurrency
└── DimCustomer (Customer information)
```

## Connection Details

- **Host:** localhost (or WSL IP)
- **Port:** 1433
- **Database:** ContosoRetailDW
- **Schema:** cso
- **Username:** sa
- **Password:** TempSA_Password123!

## Data Volume

The sample database contains:
- 5 currencies, 4 sales channels, 9 geographic locations
- 8 product categories, 8 subcategories, 6 products
- 5 stores, 5 customers, 365 date records (full year 2023)
- 5 promotions, 18 sales transactions, 10 online sales transactions

This provides a good foundation for testing and development while being lightweight enough for quick setup and teardown.






## FAQs

- to check sql server is up and running (via docker compose)
```bash
docker exec mssql-server /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P TempSA_Password123! -C -Q "SELECT @@VERSION"
```
- to find out WSL ip 
```bash
#e.g. if blow command returns 172.22.3.106, then in SSMS UI "server" should be: 172.22.3.106,1433 
ip addr show eth0
# alternatively 
$ ip addr show | grep -E "inet.*eth0|inet.*wsl" | awk '{print $2}' | cut -d'/' -f1
```

- checking that CDC is enabled
```sql
    SELECT name, is_tracked_by_cdc 
    FROM sys.tables 
    WHERE is_tracked_by_cdc = 1;
```
- check that SQK agent is running (prereq for CDC)
```sql
    EXEC xp_servicecontrol 'QueryState', 'SQLServerAgent';
```

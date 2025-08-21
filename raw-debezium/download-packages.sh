#!/bin/bash

# Script to download Kafka and Debezium packages locally
# This avoids download issues during Docker build

set -e

# Updated to use available versions
KAFKA_VERSION=3.5.1
DEBEZIUM_VERSION=2.3.0.Final

echo "Creating packages directory..."
mkdir -p packages

# Download Kafka from archive (3.5.1 is in archive now)
echo "Downloading Kafka ${KAFKA_VERSION}..."
if [ ! -f "packages/kafka_2.13-${KAFKA_VERSION}.tgz" ]; then
    KAFKA_URL="https://archive.apache.org/dist/kafka/${KAFKA_VERSION}/kafka_2.13-${KAFKA_VERSION}.tgz"
    echo "Downloading from: $KAFKA_URL"
    if wget -t 3 --retry-connrefused "$KAFKA_URL" -O "packages/kafka_2.13-${KAFKA_VERSION}.tgz"; then
        echo "Kafka downloaded successfully"
    elif curl -L "$KAFKA_URL" -o "packages/kafka_2.13-${KAFKA_VERSION}.tgz"; then
        echo "Kafka downloaded successfully with curl"
    else
        echo "Failed to download Kafka. Please check the URL and version."
        exit 1
    fi
else
    echo "Kafka package already exists, skipping download"
fi

# Download Debezium SQL Server Connector (use .Final suffix)
echo "Downloading Debezium SQL Server Connector ${DEBEZIUM_VERSION}..."
if [ ! -f "packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz" ]; then
    DEBEZIUM_URL="https://repo1.maven.org/maven2/io/debezium/debezium-connector-sqlserver/${DEBEZIUM_VERSION}/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz"
    echo "Downloading from: $DEBEZIUM_URL"
    if wget -t 3 --retry-connrefused "$DEBEZIUM_URL" -O "packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz"; then
        echo "Debezium Connector downloaded successfully"
    elif curl -L "$DEBEZIUM_URL" -o "packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz"; then
        echo "Debezium Connector downloaded successfully with curl"
    else
        echo "Failed to download Debezium Connector. Please check the URL and version."
        exit 1
    fi
else
    echo "Debezium Connector package already exists, skipping download"
fi

# Verify downloads with proper size checks
echo ""
echo "Verifying downloaded packages..."

# Check Kafka package (should be > 100MB)
if [ -f "packages/kafka_2.13-${KAFKA_VERSION}.tgz" ]; then
    KAFKA_SIZE=$(stat -c%s "packages/kafka_2.13-${KAFKA_VERSION}.tgz")
    if [ $KAFKA_SIZE -gt 100000000 ]; then
        echo "✓ Kafka package found ($(ls -lh packages/kafka_2.13-${KAFKA_VERSION}.tgz | awk '{print $5}'))"
    else
        echo "✗ Kafka package seems corrupted (too small: $KAFKA_SIZE bytes)"
        rm -f "packages/kafka_2.13-${KAFKA_VERSION}.tgz"
        exit 1
    fi
else
    echo "✗ Kafka package not found!"
    exit 1
fi

# Check Debezium package (should be > 10MB)
if [ -f "packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz" ]; then
    DEBEZIUM_SIZE=$(stat -c%s "packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz")
    if [ $DEBEZIUM_SIZE -gt 10000000 ]; then
        echo "✓ Debezium Connector package found ($(ls -lh packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz | awk '{print $5}'))"
    else
        echo "✗ Debezium Connector package seems corrupted (too small: $DEBEZIUM_SIZE bytes)"
        rm -f "packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz"
        exit 1
    fi
else
    echo "✗ Debezium Connector package not found!"
    exit 1
fi

echo ""
echo "All packages downloaded successfully!"
echo "You can now build the Docker image."

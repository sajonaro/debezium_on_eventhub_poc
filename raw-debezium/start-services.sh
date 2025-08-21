#!/bin/bash

start_connect() {
    echo "Starting Kafka Connect in distributed mode..."
    
    # Substitute environment variables in the properties file
    echo "Substituting environment variables in connect-distributed.properties..."
    envsubst < ${KAFKA_HOME}/config/connect-distributed.properties > ${KAFKA_HOME}/config/connect-distributed-runtime.properties
    
    # Replace USERNAME_PLACEHOLDER with $ConnectionString
    echo "Replacing USERNAME_PLACEHOLDER with \$ConnectionString..."
    sed -i 's/USERNAME_PLACEHOLDER/\$ConnectionString/g' ${KAFKA_HOME}/config/connect-distributed-runtime.properties
    
    # Show the substituted configuration for debugging
    echo "Final configuration:"
    cat ${KAFKA_HOME}/config/connect-distributed-runtime.properties
    
    exec ${KAFKA_HOME}/bin/connect-distributed.sh ${KAFKA_HOME}/config/connect-distributed-runtime.properties
}

start_connect

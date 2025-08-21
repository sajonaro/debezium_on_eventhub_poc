FROM openjdk:17-slim

# Install dependencies
RUN apt-get update && apt-get install -y \
    wget \
    tar \
    bash \
    gettext-base \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Set environment variables
ENV KAFKA_VERSION=3.5.1
ENV DEBEZIUM_VERSION=2.3.0.Final
ENV KAFKA_HOME=/opt/kafka
ENV DEBEZIUM_HOME=/opt/debezium
ENV PATH=$PATH:$KAFKA_HOME/bin:$DEBEZIUM_HOME/bin

# Copy pre-downloaded packages
COPY packages/kafka_2.13-${KAFKA_VERSION}.tgz /tmp/kafka.tgz
COPY packages/debezium-connector-sqlserver-${DEBEZIUM_VERSION}-plugin.tar.gz /tmp/debezium-sqlserver.tar.gz

# Install Kafka from local package
RUN mkdir -p ${KAFKA_HOME} \
    && tar -xzf /tmp/kafka.tgz -C ${KAFKA_HOME} --strip-components=1 \
    && rm /tmp/kafka.tgz \
    && echo "Kafka ${KAFKA_VERSION} installed successfully"

# Install Debezium SQL Server Connector from local package
RUN mkdir -p ${DEBEZIUM_HOME}/connectors \
    && tar -xzf /tmp/debezium-sqlserver.tar.gz -C ${DEBEZIUM_HOME}/connectors \
    && rm /tmp/debezium-sqlserver.tar.gz \
    && ls -la ${DEBEZIUM_HOME}/connectors/ \
    && echo "Debezium Connector ${DEBEZIUM_VERSION} installed successfully"

# Copy startup script and Kafka Connect configuration
COPY start-services.sh /start-services.sh
COPY connect-distributed.properties ${KAFKA_HOME}/config/connect-distributed.properties
RUN chmod +x /start-services.sh

# Expose Kafka and Kafka Connect ports
EXPOSE 9092 8083

# Removed ENTRYPOINT and CMD to allow full command override in docker-compose

# Multi-stage build for production-ready container
# Stage 1: Build stage (not used due to SSL certificate issues in Docker)
# FROM maven:3.9.4-eclipse-temurin-17-alpine AS build
# WORKDIR /app
# COPY pom.xml .
# COPY src ./src
# RUN mvn clean package -DskipTests

# Stage 2: Runtime stage
# Using Ubuntu-based image to avoid Alpine SSL issues
FROM eclipse-temurin:17-jre-jammy

# Metadata
LABEL maintainer="KT Mini NBSS Team"
LABEL description="Contract Backend Microservice"
LABEL version="1.0.0"

# Create non-root user for security (Ubuntu syntax)
RUN groupadd -g 1001 appgroup && \
    useradd -u 1001 -g appgroup -m -s /bin/bash appuser

# Set working directory
WORKDIR /app

# Install necessary packages and create directories (Ubuntu syntax)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        curl \
        tzdata \
        ca-certificates && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* && \
    mkdir -p /app/logs && \
    chown -R appuser:appgroup /app

# Set timezone to Seoul
ENV TZ=Asia/Seoul

# Copy the built JAR file (built locally due to SSL issues)
# This requires running 'mvn clean package -DskipTests' locally first
COPY target/contract-1.0.0.jar app.jar

# Set ownership
RUN chown appuser:appgroup app.jar

# Switch to non-root user
USER appuser:appgroup

# Environment variables for JDK 17 compatibility and PostgreSQL/Kafka integration
ENV JAVA_OPTS="-XX:+UseContainerSupport \
               -XX:MaxRAMPercentage=75.0 \
               -XX:+UseG1GC \
               -XX:+UseStringDeduplication \
               -Djava.security.egd=file:/dev/./urandom \
               -Dspring.profiles.active=production"

# Expose port (Contract Backend uses port 8080)
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
    CMD curl -f http://localhost:8080/contract/actuator/health/liveness || exit 1

# Run the application
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]

# Multi-stage build for production-ready container
# Stage 1: Build stage (not used due to SSL certificate issues in Docker)
# FROM maven:3.9.4-eclipse-temurin-17-alpine AS build
# WORKDIR /app
# COPY pom.xml .
# COPY src ./src
# RUN mvn clean package -DskipTests

# Stage 2: Runtime stage
FROM eclipse-temurin:17-jre-alpine

# Metadata
LABEL maintainer="KT Mini NBSS Team"
LABEL description="Contract Backend Microservice"
LABEL version="1.0.0"

# Create non-root user for security
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

# Set working directory
WORKDIR /app

# Install necessary packages and create directories
RUN apk add --no-cache \
    curl \
    tzdata && \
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

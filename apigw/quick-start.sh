#!/bin/bash

# mini-nbss API Gateway Quick Start Script
# 이 스크립트는 Cursor가 생성했습니다.

echo "🚀 mini-nbss API Gateway 시작 중..."

# 프로젝트 디렉토리 확인
if [ ! -f "pom.xml" ]; then
    echo "❌ pom.xml을 찾을 수 없습니다. apigw 디렉토리에서 실행해주세요."
    exit 1
fi

# Java 버전 확인
JAVA_VERSION=$(java -version 2>&1 | head -n 1 | cut -d'"' -f2 | cut -d'.' -f1)
if [ "$JAVA_VERSION" != "17" ]; then
    echo "⚠️  Java 17이 필요합니다. 현재 버전: $JAVA_VERSION"
    echo "   Java 17을 설치하고 JAVA_HOME을 설정해주세요."
    exit 1
fi

echo "✅ Java $JAVA_VERSION 확인됨"

# Maven 의존성 다운로드 및 컴파일
echo "📦 Maven 의존성 다운로드 및 컴파일 중..."
mvn clean compile

if [ $? -ne 0 ]; then
    echo "❌ 컴파일 실패"
    exit 1
fi

echo "✅ 컴파일 성공"

# 패키징
echo "📦 JAR 패키징 중..."
mvn package -DskipTests

if [ $? -ne 0 ]; then
    echo "❌ 패키징 실패"
    exit 1
fi

echo "✅ 패키징 성공"

# JAR 파일 확인
if [ ! -f "target/apigw-1.0.0.jar" ]; then
    echo "❌ JAR 파일을 찾을 수 없습니다: target/apigw-1.0.0.jar"
    exit 1
fi

echo "✅ JAR 파일 생성 확인: target/apigw-1.0.0.jar"

# 애플리케이션 시작
echo "🚀 API Gateway 시작 중..."
echo "📍 포트: 8080"
echo "📍 Health Check: http://localhost:8080/actuator/health"
echo "📍 라우팅:"
echo "   - /customer/** → backend-customer (8081)"
echo "   - /product/**  → backend-product  (8082)"
echo "   - /order/**    → backend-order    (8083)"
echo "   - /contract/** → backend-contract (8084)"
echo ""
echo "⏹️  중지하려면 Ctrl+C를 누르세요"
echo ""

java -jar target/apigw-1.0.0.jar

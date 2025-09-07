# =============================================================================
# API Gateway Production Dockerfile
# =============================================================================
# 목적: Azure AKS 배포를 위한 프로덕션 준비 API Gateway 컨테이너
# 플랫폼: linux/amd64 (AKS 호환성을 위해 필수)
# JDK: Eclipse Temurin 17 (Spring Boot 3.x 호환)
# 베이스: Ubuntu Jammy (안정성)
# 접근법: 로컬 빌드 + JAR 복사 (SSL 문제 해결)
# =============================================================================

# 프로덕션 런타임 이미지
FROM eclipse-temurin:17-jre-jammy

# 메타데이터 레이블
LABEL maintainer="Mini NBSS Platform Team"
LABEL description="API Gateway for Mini NBSS Platform"
LABEL version="1.0.0"
LABEL platform="linux/amd64"

# 시스템 패키지 업데이트 및 필수 도구 설치
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        curl \
        ca-certificates \
        tzdata && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# 타임존 설정 (한국 시간)
ENV TZ=Asia/Seoul
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

# 비루트 사용자 생성 (보안 강화)
RUN groupadd -r apigw && useradd -r -g apigw apigw

# 애플리케이션 디렉토리 생성
RUN mkdir -p /app/logs && \
    chown -R apigw:apigw /app

# 작업 디렉토리 설정
WORKDIR /app

# 로컬 빌드된 JAR 파일 사용 (SSL 문제 해결)
COPY target/*.jar app.jar

# 파일 소유권 변경
RUN chown apigw:apigw app.jar

# 비루트 사용자로 전환
USER apigw

# JVM 환경변수 설정 (JDK 17 호환)
ENV JAVA_OPTS="-XX:+UseContainerSupport \
               -XX:MaxRAMPercentage=75.0 \
               -XX:+UseG1GC \
               -XX:+UseStringDeduplication \
               -Djava.security.egd=file:/dev/./urandom \
               -Dspring.profiles.active=prod"

# 포트 노출
EXPOSE 8080

# 헬스체크 설정
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8080/actuator/health || exit 1

# 애플리케이션 실행
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]

# =============================================================================
# 빌드 명령어 (플랫폼 호환성 중요!)
# =============================================================================
# 전제조건: 로컬에서 Maven 빌드 완료
# mvn clean package -DskipTests
#
# Apple Silicon Mac에서 AKS 배포를 위한 AMD64 빌드:
# docker build --platform linux/amd64 -t acraz01sbox144.azurecr.io/apigw:latest .
#
# 로컬 테스트:
# docker run --rm -p 8080:8080 acraz01sbox144.azurecr.io/apigw:latest
#
# 자동화된 빌드 및 배포:
# ./build-and-push-acr.sh
# =============================================================================

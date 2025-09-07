# 이 프로젝트는 Cursor가 생성했습니다.

# mini-nbss API Gateway

## 개요
mini-nbss 마이크로서비스 아키텍처를 위한 API Gateway입니다. Spring Cloud Gateway를 기반으로 하며, WebFlux 기반의 비동기 처리와 OAuth2 JWT 인증을 지원합니다.

## 기술 스택
- **Java**: 17
- **Spring Boot**: 3.3.0
- **Spring Cloud**: 2023.0.0
- **Spring Cloud Gateway**: WebFlux 기반
- **Spring Security**: WebFlux Security
- **OAuth2**: Resource Server (JWT)
- **로깅**: Log4j2
- **빌드 도구**: Maven
- **기타**: Lombok

## 프로젝트 구조
```
apigw/
├── src/main/java/com/kt/mininbss/apigw/
│   ├── ApigwApplication.java          # 메인 애플리케이션
│   └── security/
│       └── SecurityConfig.java        # 보안 설정
├── src/main/resources/
│   ├── application.yml                 # 애플리케이션 설정
│   └── log4j2-spring.xml              # 로깅 설정
├── pom.xml                            # Maven 의존성
└── README.md                          # 프로젝트 문서
```

## 실행 전제 조건

### 1. 백엔드 서비스 실행
다음 백엔드 서비스들이 실행 중이어야 합니다:
- **backend-customer**: http://localhost:8081
- **backend-product**: http://localhost:8082  
- **backend-order**: http://localhost:8083
- **backend-contract**: http://localhost:8084

### 2. Keycloak 실행 (인증 활성화 시)
- Keycloak 서버: http://localhost:8090
- Realm: mininbss
- Client ID: apigw
- **참고**: Keycloak 구성정보는 PROMPT_04.md와 ./keycloak/docker-compose.yml 참조

## 설정 설명

### application.yml 주요 설정

#### 라우팅 설정
```yaml
spring:
  cloud:
    gateway:
      routes:
        - id: customer-route
          uri: http://localhost:8081
          predicates:
            - Path=/customer/**
        # ... 기타 라우트
```

#### 인증 토글
```yaml
auth:
  enabled: false  # false: 전체 permitAll, true: OAuth2 JWT 인증
```

#### Keycloak 설정 (auth.enabled=true일 때)
```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: http://localhost:8090/realms/mininbss
          jwk-set-uri: http://localhost:8090/realms/mininbss/protocol/openid-connect/certs
```

### Gateway 라우팅 예시

| API Gateway 경로 | 백엔드 서비스 | 설명 |
|------------------|---------------|------|
| `/customer/api/customers` | backend-customer | 고객 정보 조회 |
| `/product/api/products` | backend-product | 상품 정보 조회 |
| `/order/api/orders` | backend-order | 주문 정보 조회 |
| `/contract/api/contracts` | backend-contract | 계약 정보 조회 |

## 실행 방법

### 1. 로컬 실행
```bash
# 프로젝트 디렉토리로 이동
cd apigw

# 의존성 다운로드 및 컴파일
mvn clean compile

# 패키징
mvn package -DskipTests

# 실행
java -jar target/apigw-1.0.0.jar
```

### 2. Maven Spring Boot 플러그인으로 실행
```bash
mvn spring-boot:run
```

## 인증 설정

### 인증 비활성화 (기본값)
```yaml
auth:
  enabled: false
```
- 모든 요청이 허용됨 (permitAll)
- 개발/테스트 환경에서 사용

### 인증 활성화
```yaml
auth:
  enabled: true
```
- OAuth2 JWT 토큰 검증 필요
- Keycloak에서 발급된 토큰 사용

### Keycloak 토큰 발급 예시
```bash
# 사용자명/비밀번호로 토큰 발급
curl -X POST "http://localhost:8090/realms/mininbss/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password&client_id=apigw&username=user&password=password"

# 발급된 토큰으로 API 호출
curl -H "Authorization: Bearer {access_token}" \
  "http://localhost:8080/customer/api/customers"
```

## 모니터링 및 헬스체크

### Actuator 엔드포인트
- **Health Check**: http://localhost:8080/actuator/health
- **Info**: http://localhost:8080/actuator/info

### 로그 레벨 조정
```yaml
logging:
  level:
    com.kt.mininbss.apigw: DEBUG
    org.springframework.cloud.gateway: DEBUG
    org.springframework.security: DEBUG
```

## 문제 해결

### Spring Boot 3.3.0 + Spring Cloud 2023.0.0 호환성 문제
application.yml에 다음 설정이 포함되어 있습니다:
```yaml
spring:
  cloud:
    compatibility-verifier:
      enabled: false
```

### SLF4J 다중 바인딩 문제
모든 Spring Boot starter에서 `spring-boot-starter-logging`을 제외하고 `spring-boot-starter-log4j2`를 사용합니다.

## TODO
- [ ] 메트릭 수집 및 모니터링 강화
- [ ] Rate Limiting 구현
- [ ] Circuit Breaker 패턴 적용
- [ ] API 문서화 (OpenAPI/Swagger)
- [ ] 로그 집계 및 분석
- [ ] 보안 강화 (CORS, Rate Limiting 등)

## 라이선스
이 프로젝트는 내부 사용을 위한 것입니다.

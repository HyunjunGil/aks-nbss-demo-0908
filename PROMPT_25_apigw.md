당신은 시니어 Spring Boot 엔지니어 겸 코드 생성기입니다. 아래 요구사항에 맞춰 **실제 코드를 생성**하고 파일을 작성하세요. 생성 결과는 지정된 디렉터리와 패키지 구조로 반영합니다.

# 프로젝트 개요
- 목적: API Gateway 생성
- 작업 디렉토리: ./apigw
- 패키지: com.kt.mininbss.apigw
- 사용 기술: Java 17, Spring Boot 3.3.x, Spring Security (WebFlux), OAuth2 Resource Server(JWT), Spring Cloud Gateway, Spring Cloud(최소), Log4j2, Maven, Lombok
- DB 사용 안 함
- 라우팅 대상:
  - customer → backend-customer (http://localhost:8081)
  - product  → backend-product  (http://localhost:8082)
  - order    → backend-order    (http://localhost:8083)
  - contract → backend-contract (http://localhost:8084)

# 비즈니스/제약
- Happy Path만 구현
- server.port=8080
- root context 없음
- 라우팅:
  - /customer/** → http://localhost:8081
  - /product/**  → http://localhost:8082
  - /order/**    → http://localhost:8083
  - /contract/** → http://localhost:8084
- StripPrefix 필터 사용하지 않음 (각 서비스가 자체 context-path를 가짐)
- Keycloak 인증 적용(ON/OFF 스위치): application.yml의 `auth.enabled`
  - 기본값 false(비활성) → 전체 permitAll
  - true(활성) → OAuth2 Resource Server(JWT)로 보호
  - Realm: mininbss, Client ID: apigw
- README.md 최상단에 “이 프로젝트는 Cursor가 생성했습니다.” 문구 포함

# 기술적 요구사항 및 주의사항
1. Spring Cloud Gateway 설정
   - spring-cloud-starter-gateway 사용
   - WebFlux 기반이므로 WebFlux Security 적용
   - @EnableWebFluxSecurity, SecurityWebFilterChain 사용
2. 의존성 관리
   - spring-boot-starter-actuator 추가
   - spring-boot-starter-logging, logback-classic 제외
   - spring-boot-starter-log4j2 사용
   - **중요**: 모든 starter에서 spring-boot-starter-logging 제외 필수
3. JWT 인증 설정
   - ReactiveJwtAuthenticationConverter 사용
   - ReactiveJwtGrantedAuthoritiesConverterAdapter 사용
4. 로깅
   - SLF4J 다중 바인딩 문제 방지
   - Log4j2 전용 설정으로 충돌 방지
5. Gateway 라우팅
   - Path 기반 라우팅만 구현
   - 각 라우트별 ID 부여
6. 배포
   - K8s 배포 감안 (ConfigMap/Secret로 설정 가능)
7. **호환성 문제 해결**
   - Spring Boot 3.3.0 + Spring Cloud 2023.0.0 호환성 검사 비활성화
   - application.yml에 compatibility-verifier 설정 추가

# 패키지 구조
com.kt.mininbss.apigw
 └─ security (SecurityConfig.java)

# 생성할 파일 트리(가이드)
./apigw/
 ├─ pom.xml
 ├─ README.md
 └─ src/
    ├─ main/
    │  ├─ java/com/kt/mininbss/apigw/
    │  │  ├─ ApigwApplication.java
    │  │  └─ security/
    │  │     └─ SecurityConfig.java      # auth.enabled 토글 반영 (WebFlux)
    │  └─ resources/
    │     ├─ application.yml
    │     └─ log4j2-spring.xml
    └─ test/java/ (선택)

# 구현 상세 지시

## 1) pom.xml
- 의존성:
  - spring-boot-starter-webflux
  - spring-cloud-starter-gateway
  - spring-boot-starter-security
  - spring-boot-starter-oauth2-resource-server
  - spring-boot-starter-actuator
  - lombok
  - spring-boot-starter-log4j2
- 모든 starter에서 spring-boot-starter-logging 제외
- Spring Cloud BOM(import)만 추가

## 2) application.yml
- server.port=8080
- spring.cloud.gateway.routes:
  - id: customer-route
    uri: http://localhost:8081
    predicates: Path=/customer/**
  - id: product-route
    uri: http://localhost:8082
    predicates: Path=/product/**
  - id: order-route
    uri: http://localhost:8083
    predicates: Path=/order/**
  - id: contract-route
    uri: http://localhost:8084
    predicates: Path=/contract/**
- management.endpoints.web.exposure.include=health,info
- **중요**: Spring Cloud 호환성 검사 비활성화 설정 추가
  ```yaml
  spring:
    cloud:
      compatibility-verifier:
        enabled: false
  ```
- auth:
  - enabled: false     # 기본 false
- **주의**: issuer-uri, jwk-set-uri는 spring.security.oauth2.resourceserver.jwt 아래에 설정
  ```yaml
  spring:
    security:
      oauth2:
        resourceserver:
          jwt:
            issuer-uri: http://localhost:8090/realms/mininbss
            jwk-set-uri: http://localhost:8090/realms/mininbss/protocol/openid-connect/certs
  ```
  # 주석: keycloak을 docker-compose로 기동 시 localhost:8090 기준, AKS/컨테이너 환경이면 서비스명으로 변경

- `@Value("${auth.enabled:false}")` 으로 토글
- enabled=false → 모든 요청 permitAll
- enabled=true  → OAuth2 Resource Server(jwt) 활성화
  - `/v3/api-docs/**`, `/swagger-ui/**`, `/swagger-ui.html` 는 항상 permitAll
  - 나머지는 authenticated
- issuer/jwks는 yml에만 두고, Spring Boot 자동구성으로 JWK 로드

## 7) 로그
- log4j2-spring.xml: 콘솔 로그, 패턴 간결
- **주의**: SLF4J 다중 바인딩 문제 방지를 위해 모든 starter에서 spring-boot-starter-logging 제외

## 5) README.md
- 맨 위: **"이 프로젝트는 Cursor가 생성했습니다."**
- 섹션:
  - 개요, 기술스택, 구조
  - 실행 전제조건(backend-customer/product/order/contract, Keycloak)
  - application.yml 설명 및 Keycloak 토글 방법
  - Gateway 라우팅 설명 및 예시(/order/api/orders → backend-order 서비스)
  - Swagger 대신 actuator health만 확인
  - Keycloak 토큰 발급 예시
  - 로컬 기동 방법
  - TODO
- “Keycloak 구성정보는 PROMPT_04.md와 ./keycloak/docker-compose.yml 참조” 문구 포함

## 6) 완료 후 체크
- mvn clean compile 성공
- mvn package 성공
- 애플리케이션 정상 시작 확인
  - Spring Cloud Gateway 라우트 로드 확인
  - Security 설정 정상 로드 확인
  - Netty 서버 포트 8080에서 정상 시작 확인
- 기동 후 /actuator/health → UP
- 각 서비스 실행 후 라우팅 테스트
- auth.enabled 토글 동작 확인

## 8) **중요: 실행 시 주의사항**
### Spring Boot 3.3.0 + Spring Cloud 2023.0.0 호환성 문제
- **문제**: Spring Boot 3.3.0과 Spring Cloud 2023.0.0 간 호환성 검사 실패
- **해결방법**: application.yml에 다음 설정 추가
  ```yaml
  spring:
    cloud:
      compatibility-verifier:
        enabled: false
  ```
- **설정 위치**: spring 섹션 아래에 cloud.compatibility-verifier 설정

### YAML 파일 구조 주의사항
- **중복 키 방지**: spring 섹션 내에 cloud, security 등이 중복되지 않도록 주의
- **들여쓰기**: YAML 들여쓰기가 정확해야 함 (2칸 공백)
- **설정 순서**: 
  1. server 설정
  2. spring 설정 (application, cloud, security)
  3. management 설정
  4. auth 설정
  5. logging 설정

# 산출물
- 위 파일 및 리소스 전체를 생성하고 저장
- TODO/주석/가이드는 한국어로 작성

# **실행 후 검증 체크리스트**
## ✅ 빌드 검증
- [ ] `mvn clean compile` 성공
- [ ] `mvn package -DskipTests` 성공
- [ ] target/apigw-1.0.0.jar 생성 확인

## ✅ 애플리케이션 시작 검증
- [ ] Spring Boot 3.3.0 정상 시작
- [ ] Security 설정 로드 (auth.enabled: false)
- [ ] Spring Cloud Gateway 라우트 4개 로드
- [ ] Netty 서버 포트 8080에서 정상 시작
- [ ] 호환성 검사 오류 없음

## ✅ 기능 검증
- [ ] /actuator/health 엔드포인트 접근 가능
- [ ] 라우팅 설정 정상 로드 (customer, product, order, contract)
- [ ] 보안 설정 정상 동작 (permitAll)
- [ ] 로그 출력 정상

## ✅ 파일 구조 검증
- [ ] pom.xml 의존성 설정 정상
- [ ] application.yml YAML 구조 정상 (중복 키 없음)
- [ ] Log4j2 설정 정상
- [ ] Java 소스 코드 컴파일 정상

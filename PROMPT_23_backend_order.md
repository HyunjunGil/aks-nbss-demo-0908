당신은 시니어 Spring Boot 엔지니어 겸 코드 생성기입니다. 아래 요구사항에 맞춰 **실제 코드를 생성**하고 파일을 작성하세요. 생성 결과는 지정된 디렉터리와 패키지 구조로 반영합니다.

# 프로젝트 개요
- 목적: Order Backend MS 생성
- 작업 디렉토리: ./backend-order
- 패키지: com.kt.mininbss.order
- 사용 기술: Java 17, Spring Boot 3.3.x, Spring Security, OAuth2 Resource Server(JWT), Spring Data JPA, MySQL, Spring Cloud(최소), Swagger(springdoc), Log4j2, Maven, Lombok, Spring Kafka
- DB: MySQL (로컬 접속)
  - URL: jdbc:mysql://localhost:3306/mininbss3?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Seoul
  - USER/PW: usr3 / new1234!
- 테이블 소유: ./docker/mysql/init/ddl/usr3.ddl 에 정의된 테이블(이 파일을 **파싱해서 JPA Entity를 1:1 매핑**)

# 비즈니스/제약
- Happy Path만 구현(예외 최소, 핵심 로직 위주)
- 모든 API는 **POST만 사용**
- Swagger 한글 설명 포함
- JPA Entity는 **usr3.ddl 스키마와 완전 일치**
- Kafka 발행:
  - Kafka 서버정보: ./docker/kafka/docker-compose.yml 참고
  - Topic명: ./docker/kafka/kafka.sh 에서 획득
  - 주문 생성 API 실행 후 order_id, customer_id 를 pub
- Keycloak 인증 적용(ON/OFF 스위치): application.yml의 `auth.enabled`
  - 기본값 false(비활성) → 전체 permitAll
  - true(활성) → OAuth2 Resource Server(JWT)로 보호
  - Realm: mininbss, Client ID: backend
  - issuer/jwks는 yml에서 주입 가능하게 구성
- 서버 설정:
  - server.port=8083
  - root context path=/order
- README.md 최상단에 “이 프로젝트는 Cursor가 생성했습니다.” 문구 포함

# API 요구사항 (POST만)
Base path: /api/order
1) 주문 조회   → POST /search       (body: { "orderId": 123 })
2) 주문 생성   → POST /create       (body: { customerId, productId, ... })
- Controller는 DTO 입출력 사용, 유효성 최소(@NotBlank 등)
- Service/Repository 분리
- Swagger @Operation/@Schema로 한글 설명
- 주문 생성 후 Kafka pub(order_id, customer_id)

# 패키지 구조
com.kt.mininbss.order
 ├─ controller     (controller, dto)
 ├─ service        (service)
 ├─ repository     (repository, entity)
 └─ payload        (이벤트/비동기 메시지 모델; 최소 placeholder 클래스)

# 생성할 파일 트리(가이드)
./backend-order/
 ├─ pom.xml
 ├─ README.md
 └─ src/
    ├─ main/
    │  ├─ java/com/kt/mininbss/order/
    │  │  ├─ OrderApplication.java
    │  │  ├─ controller/
    │  │  │  ├─ OrderController.java
    │  │  │  └─ dto/
    │  │  │     ├─ OrderCreateRequest.java
    │  │  │     ├─ OrderSearchRequest.java
    │  │  │     └─ OrderResponse.java
    │  │  ├─ service/
    │  │  │  └─ OrderService.java
    │  │  ├─ repository/
    │  │  │  ├─ OrderRepository.java
    │  │  │  └─ entity/
    │  │  │     └─ OrderEntity.java   # usr3.ddl 파싱해 정확히 매핑
    │  │  ├─ payload/
    │  │  │  └─ OrderEventPayload.java
    │  │  └─ security/
    │  │     └─ SecurityConfig.java      # auth.enabled 토글 반영
    │  └─ resources/
    │     ├─ application.yml
    │     └─ log4j2-spring.xml
    └─ test/java/ (선택)

# 구현 상세 지시

## 1) pom.xml
- 의존성:
  - spring-boot-starter-web
  - spring-boot-starter-security
  - spring-boot-starter-oauth2-resource-server
  - spring-boot-starter-validation
  - spring-boot-starter-data-jpa
  - spring-kafka
  - mysql-connector-j (runtime)
  - springdoc-openapi-starter-webmvc-ui (2.6.0)
  - lombok (optional)
  - spring-boot-starter-log4j2
- Spring Cloud BOM(import)만 추가
- 빌드 플러그인: spring-boot-maven-plugin

## 2) application.yml
- server:
  - port: 8083
  - servlet.context-path: /order
- spring.datasource: 위 JDBC/계정
- spring.jpa:
  - hibernate.ddl-auto: none
  - properties.hibernate.dialect: org.hibernate.dialect.MySQL8Dialect
- spring.kafka: ./docker/kafka/docker-compose.yml 기반 설정
- springdoc:
  - swagger-ui.path: /swagger-ui.html
  - 기본 consumes/produces application/json
- management.endpoints.web.exposure.include: health,info
- auth:
  - enabled: false     # 기본 false
  - issuer-uri: http://localhost:8090/realms/mininbss
  - jwk-set-uri: http://localhost:8090/realms/mininbss/protocol/openid-connect/certs
  # 주석: keycloak을 docker-compose로 기동 시 localhost:8090 기준, AKS/컨테이너 환경이면 서비스명으로 변경

## 3) SecurityConfig.java
- `@Value("${auth.enabled:false}")` 으로 토글
- enabled=false → 모든 요청 permitAll
- enabled=true  → OAuth2 Resource Server(jwt) 활성화
  - `/v3/api-docs/**`, `/swagger-ui/**`, `/swagger-ui.html` 는 항상 permitAll
  - 나머지는 authenticated
- issuer/jwks는 yml에만 두고, Spring Boot 자동구성으로 JWK 로드

## 4) Entity/Repository
- usr3.ddl을 파싱해 정확히 매핑
- Repository: findById(Long orderId) 등 기본 조회 제공

## 5) Service
- 주문 생성:
  - DB 저장
  - Kafka pub(order_id, customer_id)
- 주문 조회:
  - DB 조회 후 Response 변환

## 6) Controller/DTO
- OrderSearchRequest, OrderCreateRequest, OrderResponse
- Controller: /api/order/search, /api/order/create
- POST만, Swagger 한글 설명

## 7) Swagger
- springdoc 설정으로 /order/swagger-ui.html 에서 확인
- DTO/Controller에 @Schema/@Operation 설명 추가

## 8) 로그
- log4j2-spring.xml: 콘솔 로그, 패턴 간결

## 9) README.md
- 맨 위: **"이 프로젝트는 Cursor가 생성했습니다."**
- 섹션:
  - 개요, 기술스택, 구조
  - 실행 전제조건(MySQL, Kafka, Keycloak)
  - application.yml 설명 및 Keycloak 토글 방법
  - Swagger 경로(/order/swagger-ui.html)
  - Kafka pub 동작 설명(order_id, customer_id)
  - Keycloak 토큰 발급 예시
  - DDL ↔ Entity 매핑 설명
  - 로컬 기동 방법
  - TODO
- “Keycloak 구성정보는 PROMPT_04.md와 ./keycloak/docker-compose.yml 참조” 문구 포함

## 10) 완료 후 체크
- mvn package 성공
- 기동 후 /order/actuator/health → UP
- /order/swagger-ui.html 확인
- 주문 생성 시 Kafka 메시지 발행 로그 확인
- auth.enabled 토글 동작 확인

# 산출물
- 위 파일 및 자바/리소스 전체를 생성하고 저장
- TODO/주석/가이드는 한국어로 작성

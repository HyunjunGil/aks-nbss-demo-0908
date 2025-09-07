당신은 시니어 Spring Boot 엔지니어 겸 코드 생성기입니다. 아래 요구사항에 맞춰 **실제 코드를 생성**하고 파일을 작성하세요. 생성 결과는 지정된 디렉터리와 패키지 구조로 반영합니다.

# 프로젝트 개요
- 목적: Product Backend MS 생성
- 작업 디렉토리: ./backend-product
- 패키지: com.kt.mininbss.product
- 사용 기술: Java 17, Spring Boot 3.3.x, Spring Security, OAuth2 Resource Server(JWT), Spring Data JPA, MySQL, Spring Cloud(최소), Swagger(springdoc), Log4j2, Maven, Lombok, Spring Data Redis
- DB: MySQL (로컬 접속)
  - URL: jdbc:mysql://localhost:3306/mininbss2?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Seoul
  - USER/PW: usr2 / new1234!
- 테이블 소유: ./docker/mysql/init/ddl/usr2.ddl 에 정의된 테이블(이 파일을 **파싱해서 JPA Entity를 1:1 매핑**)

# 비즈니스/제약
- Happy Path만 구현(예외 최소, 핵심 로직 위주)
- 모든 API는 **POST만 사용**
- Swagger 한글 설명 포함
- JPA Entity는 **usr2.ddl 스키마와 완전 일치**
- Redis 캐시어사이드 패턴 적용
  - 키 패턴: 테이블:검색조건필드:검색조건값...
  - TTL: 1시간
  - Jackson LocalDateTime 직렬화 설정
- Keycloak 인증 적용(ON/OFF 스위치): application.yml의 `auth.enabled`
  - 기본값 false(비활성) → 전체 permitAll
  - true(활성) → OAuth2 Resource Server(JWT)로 보호
  - Realm: mininbss, Client ID: backend
  - issuer/jwks는 yml에서 주입 가능하게 구성
- 서버 설정:
  - server.port=8082
  - root context path=/product
- README.md 최상단에 “이 프로젝트는 Cursor가 생성했습니다.” 문구 포함

# API 요구사항 (POST만)
Base path: /api/product
1) 핸드폰명 like 조회      → POST /search/phone       (body: { "keyword": "갤럭시" })
2) 핸드폰 전체조회        → POST /all/phones
3) 부가서비스명 like 조회  → POST /search/service     (body: { "keyword": "보험" })
4) 부가서비스 전체조회    → POST /all/services
5) 요금제명 like 조회      → POST /search/plan        (body: { "keyword": "5G" })
6) 요금제 전체조회        → POST /all/plans
- Controller는 DTO 입출력 사용, 유효성 최소(@NotBlank 등)
- Service/Repository 분리
- Swagger @Operation/@Schema로 한글 설명

# 패키지 구조
com.kt.mininbss.product
 ├─ controller     (controller, dto)
 ├─ service        (service)
 ├─ repository     (repository, entity)
 └─ payload        (이벤트/비동기 메시지 모델; 최소 placeholder 클래스)

# 생성할 파일 트리(가이드)
./backend-product/
 ├─ pom.xml
 ├─ README.md
 └─ src/
    ├─ main/
    │  ├─ java/com/kt/mininbss/product/
    │  │  ├─ ProductApplication.java
    │  │  ├─ controller/
    │  │  │  ├─ ProductController.java
    │  │  │  └─ dto/
    │  │  │     ├─ PhoneSearchRequest.java
    │  │  │     ├─ ServiceSearchRequest.java
    │  │  │     ├─ PlanSearchRequest.java
    │  │  │     ├─ ProductResponse.java
    │  │  ├─ service/
    │  │  │  └─ ProductService.java
    │  │  ├─ repository/
    │  │  │  ├─ PhoneRepository.java
    │  │  │  ├─ ServiceRepository.java
    │  │  │  ├─ PlanRepository.java
    │  │  │  └─ entity/
    │  │  │     ├─ PhoneEntity.java
    │  │  │     ├─ ServiceEntity.java
    │  │  │     └─ PlanEntity.java   # usr2.ddl 파싱해 정확히 매핑
    │  │  ├─ payload/
    │  │  │  └─ ProductEventPayload.java
    │  │  └─ security/
    │  │     └─ SecurityConfig.java      # auth.enabled 토글 반영
    │  └─ resources/
    │     ├─ application.yml
    │     ├─ log4j2-spring.xml
    │     └─ redis-config.xml (선택; YAML 안에서 설정 가능)
    └─ test/java/ (선택)

# 구현 상세 지시

## 1) pom.xml
- 의존성:
  - spring-boot-starter-web
  - spring-boot-starter-security
  - spring-boot-starter-oauth2-resource-server
  - spring-boot-starter-validation
  - spring-boot-starter-data-jpa
  - spring-boot-starter-data-redis
  - mysql-connector-j (runtime)
  - springdoc-openapi-starter-webmvc-ui (2.6.0)
  - lombok (optional)
  - spring-boot-starter-log4j2
- Spring Cloud BOM(import) 추가
- 빌드 플러그인: spring-boot-maven-plugin

## 2) application.yml
- server:
  - port: 8082
  - servlet.context-path: /product
- spring.datasource: 위 JDBC/계정
- spring.jpa:
  - hibernate.ddl-auto: none
  - properties.hibernate.dialect: org.hibernate.dialect.MySQL8Dialect
- spring.redis:
  - host: localhost
  - port: 6379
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
- Customer Backend와 동일 구조
- auth.enabled=false → permitAll
- auth.enabled=true  → OAuth2 Resource Server(jwt)
- Swagger 경로는 항상 permitAll

## 4) Entity/Repository
- usr2.ddl을 파싱해 정확히 매핑
- Phone/Service/Plan 엔티티 각각 구현
- Repository 각각 like/findAll 메서드 구현

## 5) Service
- Redis 캐시어사이드 패턴:
  - 조회 시 Redis → 없으면 DB 조회 후 Redis 저장
  - TTL 1시간
- Jackson LocalDateTime 직렬화 문제 없도록 ObjectMapper 설정

## 6) Controller/DTO
- 요청 DTO: PhoneSearchRequest, ServiceSearchRequest, PlanSearchRequest
- 응답 DTO: ProductResponse(공통)
- 각 메서드 POST + Swagger 한글 설명

## 7) Swagger
- springdoc 설정으로 /product/swagger-ui.html 에서 확인
- DTO/Controller에 @Schema/@Operation 설명 추가

## 8) 로그
- log4j2-spring.xml: 콘솔 로그, 패턴 간결

## 9) README.md
- 맨 위: **"이 프로젝트는 Cursor가 생성했습니다."**
- 섹션:
  - 개요, 기술스택, 구조
  - 실행 전제조건(MySQL, Redis, Keycloak)
  - application.yml 설명 및 Keycloak 토글 방법
  - Swagger 경로(/product/swagger-ui.html)
  - Redis 캐시어사이드 패턴 설명(키 패턴, TTL)
  - Keycloak 토큰 발급 예시
  - DDL ↔ Entity 매핑 설명
  - 로컬 기동 방법
  - TODO
- “Keycloak 구성정보는 PROMPT_04.md와 ./docker/keycloak/docker-compose.yml 참조” 문구 포함

## 10) 완료 후 체크
- mvn package 성공
- 기동 후 /product/actuator/health → UP
- /product/swagger-ui.html 확인
- Redis hit/miss 로그 확인
- auth.enabled 토글 동작 확인

# 산출물
- 위 파일 및 자바/리소스 전체를 생성하고 저장
- TODO/주석/가이드는 한국어로 작성

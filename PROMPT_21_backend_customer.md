당신은 시니어 Spring Boot 엔지니어 겸 코드 생성기입니다. 아래 요구사항에 맞춰 **실제 코드를 생성**하고 파일을 작성하세요. 생성 결과는 지정된 디렉터리와 패키지 구조로 반영합니다.

# 프로젝트 개요
- 목적: Customer Backend MS 생성
- 작업 디렉토리: ./backend-customer
- 패키지: com.kt.mininbss.customer
- 사용 기술: Java 17, Spring Boot 3.3.x, Spring Security, OAuth2 Resource Server(JWT), Spring Data JPA, MySQL, Spring Cloud(최소), Swagger(springdoc), Log4j2, Maven, Lombok
- DB: MySQL (로컬 접속)
  - URL: jdbc:mysql://localhost:3306/mininbss1?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Seoul
  - USER/PW: usr1 / new1234!
- 테이블 소유: ./docker/mysql/init/ddl/usr1.ddl 에 정의된 테이블(이 파일을 **파싱해서 JPA Entity를 1:1 매핑**)

# 비즈니스/제약
- Happy Path만 구현(예외 최소, 핵심 로직 위주)
- 모든 API는 **POST만 사용**
- Swagger 한글 설명 포함
- JPA Entity는 **usr1.ddl 스키마와 완전 일치**(컬럼명/타입/nullable/PK/자동증가 등)
- Keycloak 인증 적용(ON/OFF 스위치): application.yml의 `auth.enabled`
  - 기본값 false(비활성) → 전체 permitAll
  - true(활성) → OAuth2 Resource Server(JWT)로 보호
  - Realm: mininbss, Client ID: backend
  - issuer/jwks는 yml에서 주입 가능하게 구성
- 서버 설정:
  - server.port=8081
  - root context path=/customer
- README.md 최상단에 “이 프로젝트는 Cursor가 생성했습니다.” 문구 포함

# API 요구사항 (POST만)
Base path: /api/customer
1) 고객명 like 조회      → POST /search/name       (body: { "keyword": "홍" })
2) 생년월일 like 조회    → POST /search/birthdate  (body: { "keyword": "1980" })
3) 이메일 like 조회      → POST /search/email      (body: { "keyword": "@gmail" })
4) 고객 생성             → POST /create            (body: { name, birthDate, email })
5) 고객 변경             → POST /update            (body: { customerId, name?, birthDate?, email? })
- 컨트롤러는 DTO 입출력 사용, 유효성 최소(@NotBlank 등)
- 서비스/레포지토리 분리
- Swagger @Operation/@Schema로 한글 설명

# 패키지 구조
com.kt.mininbss.customer
 ├─ controller     (controller, dto)
 ├─ service        (service)
 ├─ repository     (repository, entity)
 └─ payload        (이벤트/비동기 메시지 모델; 최소 placeholder 클래스)

# 생성할 파일 트리(가이드)
./backend-customer/
 ├─ pom.xml
 ├─ README.md
 └─ src/
    ├─ main/
    │  ├─ java/com/kt/mininbss/customer/
    │  │  ├─ CustomerApplication.java
    │  │  ├─ controller/
    │  │  │  ├─ CustomerController.java
    │  │  │  └─ dto/
    │  │  │     ├─ CustomerCreateRequest.java
    │  │  │     ├─ CustomerUpdateRequest.java
    │  │  │     ├─ CustomerSearchRequest.java
    │  │  │     └─ CustomerResponse.java
    │  │  ├─ service/
    │  │  │  └─ CustomerService.java
    │  │  ├─ repository/
    │  │  │  ├─ CustomerRepository.java
    │  │  │  └─ entity/
    │  │  │     └─ CustomerEntity.java   # usr1.ddl 파싱해 정확히 매핑
    │  │  ├─ payload/
    │  │  │  └─ CustomerEventPayload.java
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
  - mysql-connector-j (runtime)
  - springdoc-openapi-starter-webmvc-ui (2.6.0)
  - lombok (optional)
  - spring-boot-starter-log4j2
- Spring Cloud BOM(import)만 추가(확장 대비)
- 빌드 플러그인: spring-boot-maven-plugin

## 2) application.yml
- server:
  - port: 8081
  - servlet.context-path: /customer
- spring.datasource: 위 JDBC/계정
- spring.jpa:
  - hibernate.ddl-auto: none
  - properties.hibernate.dialect: org.hibernate.dialect.MySQL8Dialect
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
- usr1.ddl을 파싱해 정확히 매핑
  - 테이블명/PK/Auto Increment/컬럼명/타입/길이/Nullable/Default 등 정확 일치
  - DATE/TIMESTAMP 타입은 LocalDate/LocalDateTime 등으로 적절 매핑
- Repository:
  - `findByNameContainingIgnoreCase(String name)`
  - `findByBirthDateContaining(String birthDate)`  # DATE면 문자열 검색 대신 적절한 변환 고려(여기선 like 요구 충족에 맞춤)
  - `findByEmailContainingIgnoreCase(String email)`

## 5) DTO/Controller/Service
- DTO: Create/Update/Search/Response 정의, @Schema 한글 설명, Validation 최소
- Controller:
  - POST /api/customer/search/name
  - POST /api/customer/search/birthdate
  - POST /api/customer/search/email
  - POST /api/customer/create
  - POST /api/customer/update
  - 각 메서드에 @Operation(summary/description 한글)
- Service:
  - Happy Path: 단순 위임/검증/매핑
  - create/update는 엔티티 저장 후 Response 변환
- 예외 처리는 최소(필수값 누락 정도), 400/404를 과도하게 만들지 않음

## 6) Swagger
- springdoc 설정으로 /customer/swagger-ui.html 에서 열람 가능
- 컨트롤러/DTO에 한글 설명 달기

## 7) 로그
- log4j2-spring.xml: 콘솔 로그, 패턴 간결

## 8) README.md
- 맨 위: **"이 프로젝트는 Cursor가 생성했습니다."**
- 섹션:
  - 개요, 기술스택, 구조(트리)
  - 실행 전제조건(MySQL, Keycloak)
  - application.yml 설명 및 Keycloak 토글 방법
  - Swagger 경로(/customer/swagger-ui.html)
  - Keycloak 토큰 발급 예시(curl) & Authorization 헤더로 호출 예시(텍스트)
  - DDL ↔ Entity 1:1 매핑 설명
  - 로컬 기동 방법(Maven 빌드 → 실행), 헬스체크
  - TODO(테스트/예외/운영프로파일 등)
- “Keycloak 구성정보는 PROMPT_04.md와 ./docker/keycloak/docker-compose.yml 참조” 문구 포함

## 9) 완료 후 체크
- mvn package 성공
- 기동 후 /customer/actuator/health → UP
- /customer/swagger-ui.html 확인
- auth.enabled 토글 동작 확인

# 산출물
- 위 파일 및 자바/리소스 전체를 생성하고 저장
- 모든 TODO/주석/가이드는 명확한 한국어로 작성

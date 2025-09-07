# Customer Backend Microservice

이 프로젝트는 Cursor가 생성했습니다.

## 개요

KT Mini NBSS Customer Backend Microservice는 고객 정보를 관리하는 Spring Boot 기반의 마이크로서비스입니다.

### 주요 기능
- 고객 정보 검색 (이름, 생년월일, 이메일)
- 고객 정보 생성 및 수정
- OAuth2 JWT 기반 인증 (Keycloak 연동)
- Swagger UI를 통한 API 문서화

## 기술 스택

- **Java**: 17
- **Spring Boot**: 3.3.0
- **Spring Security**: OAuth2 Resource Server (JWT)
- **Spring Data JPA**: MySQL 연동
- **Spring Cloud**: BOM (확장 대비)
- **Swagger**: springdoc-openapi 2.6.0
- **Logging**: Log4j2
- **Build Tool**: Maven
- **Database**: MySQL 8.4
- **Authentication**: Keycloak (선택적)

## 프로젝트 구조

```
./backend-customer/
├── pom.xml
├── README.md
└── src/
    ├── main/
    │   ├── java/com/kt/mininbss/customer/
    │   │   ├── CustomerApplication.java
    │   │   ├── controller/
    │   │   │   ├── CustomerController.java
    │   │   │   └── dto/
    │   │   │       ├── CustomerCreateRequest.java
    │   │   │       ├── CustomerUpdateRequest.java
    │   │   │       ├── CustomerSearchRequest.java
    │   │   │       └── CustomerResponse.java
    │   │   ├── service/
    │   │   │   └── CustomerService.java
    │   │   ├── repository/
    │   │   │   ├── CustomerRepository.java
    │   │   │   └── entity/
    │   │   │       └── CustomerEntity.java
    │   │   ├── payload/
    │   │   │   └── CustomerEventPayload.java
    │   │   └── security/
    │   │       └── SecurityConfig.java
    │   └── resources/
    │       ├── application.yml
    │       └── log4j2-spring.xml
    └── test/java/
```

## 실행 전제 조건

### 1. MySQL 데이터베이스
- MySQL 8.4 컨테이너가 실행 중이어야 함
- 데이터베이스: `mininbss1`
- 사용자: `usr1` / 비밀번호: `new1234!`
- 포트: `3306`

### 2. Keycloak (인증 활성화 시)
- Keycloak 26.0 컨테이너가 실행 중이어야 함
- Realm: `mininbss`
- Client ID: `backend`
- 포트: `8090`

## 설정

### application.yml 주요 설정

```yaml
server:
  port: 8081
  servlet:
    context-path: /customer

spring:
  datasource:
    url: jdbc:mysql://localhost:3306/mininbss1?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Seoul
    username: usr1
    password: new1234!

# 인증 설정
auth:
  enabled: false  # 기본값: false (인증 비활성화)
  issuer-uri: http://localhost:8090/realms/mininbss
  jwk-set-uri: http://localhost:8090/realms/mininbss/protocol/openid-connect/certs
```

### Keycloak 인증 토글 방법

1. **인증 비활성화 (기본값)**
   ```yaml
   auth:
     enabled: false
   ```

2. **인증 활성화**
   ```yaml
   auth:
     enabled: true
   ```

## API 엔드포인트

### Base URL
- `http://localhost:8081/customer`

### Swagger UI
- `http://localhost:8081/customer/swagger-ui.html`

### API 목록 (모든 API는 POST 방식)

| 엔드포인트 | 설명 | 요청 본문 |
|-----------|------|-----------|
| `POST /api/customer/search/name` | 고객명 검색 | `{"keyword": "김"}` |
| `POST /api/customer/search/birthdate` | 생년월일 검색 | `{"keyword": "1980"}` |
| `POST /api/customer/search/email` | 이메일 검색 | `{"keyword": "@gmail"}` |
| `POST /api/customer/create` | 고객 생성 | `{"name": "김철수", "birthDate": "19850315", "email": "test@example.com"}` |
| `POST /api/customer/update` | 고객 수정 | `{"customerId": 1, "name": "김철수", "email": "new@example.com"}` |

## Keycloak 토큰 발급 및 사용

### 1. 토큰 발급 (curl 예시)
```bash
curl -X POST http://localhost:8090/realms/mininbss/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password" \
  -d "client_id=backend" \
  -d "username=ord" \
  -d "password=new1234!"
```

### 2. API 호출 (Authorization 헤더 사용)
```bash
curl -X POST http://localhost:8081/customer/api/customer/search/name \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -d '{"keyword": "김"}'
```

## DDL ↔ Entity 1:1 매핑

### usr1.ddl 테이블 구조
```sql
CREATE TABLE customer (
  id            BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '고객 PK',
  name          VARCHAR(100) NOT NULL COMMENT '고객 이름',
  birthday      VARCHAR(8)   NOT NULL COMMENT '생년월일',
  email         VARCHAR(100) NULL COMMENT '이메일 주소',
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  KEY idx_customer_name (name),
  KEY idx_customer_birthday (birthday),
  KEY idx_customer_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='고객 정보';
```

### CustomerEntity 매핑
- `id` → `Long id` (PK, Auto Increment)
- `name` → `String name` (VARCHAR(100), NOT NULL)
- `birthday` → `String birthday` (VARCHAR(8), NOT NULL)
- `email` → `String email` (VARCHAR(100), NULL)
- `created_at` → `LocalDateTime createdAt` (DATETIME, NOT NULL, DEFAULT CURRENT_TIMESTAMP)

## 로컬 실행 방법

### 1. Maven 빌드
```bash
cd backend-customer
mvn clean package
```

### 2. 애플리케이션 실행
```bash
java -jar target/customer-1.0.0.jar
```

### 3. 헬스 체크
```bash
curl http://localhost:8081/customer/actuator/health
```

### 4. Swagger UI 접속
브라우저에서 `http://localhost:8081/customer/swagger-ui.html` 접속

## API 사용 예시

### 고객명 검색
```bash
curl -X POST http://localhost:8081/customer/api/customer/search/name \
  -H "Content-Type: application/json" \
  -d '{"keyword": "김"}'
```

### 고객 생성
```bash
curl -X POST http://localhost:8081/customer/api/customer/create \
  -H "Content-Type: application/json" \
  -d '{
    "name": "김철수",
    "birthDate": "19850315",
    "email": "apple.blue@seoul.com"
  }'
```

### 고객 수정
```bash
curl -X POST http://localhost:8081/customer/api/customer/update \
  -H "Content-Type: application/json" \
  -d '{
    "customerId": 1,
    "name": "김철수",
    "email": "new.email@example.com"
  }'
```

## 로그 확인

애플리케이션 로그는 콘솔에 출력되며, Log4j2를 사용하여 다음과 같은 패턴으로 출력됩니다:
```
HH:mm:ss.SSS [thread] LEVEL logger - message
```

## TODO

- [ ] 단위 테스트 작성
- [ ] 통합 테스트 작성
- [ ] 예외 처리 강화
- [ ] 운영 프로파일 설정
- [ ] 메트릭 수집 (Micrometer)
- [ ] API 버전 관리
- [ ] 캐싱 적용 (Redis)
- [ ] 비동기 이벤트 발행 (Kafka)

## 참고 사항

- Keycloak 구성정보는 PROMPT_04.md와 ./docker/keycloak/docker-compose.yml 참조
- MySQL 데이터베이스는 ./docker/mysql/docker-compose.yml로 실행
- 고객 데이터는 ./collect/customer/customer.sql로 생성된 데이터 사용

---

*이 프로젝트는 Cursor AI가 생성했습니다.*

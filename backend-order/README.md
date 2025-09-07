# Order Backend Microservice

이 프로젝트는 Cursor가 생성했습니다.

## 개요

KT Mini NBSS Order Backend Microservice는 주문 정보를 관리하는 Spring Boot 기반의 마이크로서비스입니다.

### 주요 기능
- 주문 생성 및 조회
- Kafka 이벤트 발행 (order_id, customer_id)
- OAuth2 JWT 기반 인증 (Keycloak 연동)
- Swagger UI를 통한 API 문서화

## 기술 스택

- **Java**: 17
- **Spring Boot**: 3.3.0
- **Spring Security**: OAuth2 Resource Server (JWT)
- **Spring Data JPA**: MySQL 연동
- **Spring Kafka**: 메시지 발행
- **Spring Cloud**: BOM (확장 대비)
- **Swagger**: springdoc-openapi 2.6.0
- **Logging**: Log4j2
- **Build Tool**: Maven
- **Database**: MySQL 8.4
- **Message Broker**: Apache Kafka
- **Authentication**: Keycloak (선택적)

## 프로젝트 구조

```
./backend-order/
├── pom.xml
├── README.md
└── src/
    ├── main/
    │   ├── java/com/kt/mininbss/order/
    │   │   ├── OrderApplication.java
    │   │   ├── controller/
    │   │   │   ├── OrderController.java
    │   │   │   └── dto/
    │   │   │       ├── OrderCreateRequest.java
    │   │   │       ├── OrderSearchRequest.java
    │   │   │       └── OrderResponse.java
    │   │   ├── service/
    │   │   │   └── OrderService.java
    │   │   ├── repository/
    │   │   │   ├── OrderRepository.java
    │   │   │   └── entity/
    │   │   │       └── OrderEntity.java
    │   │   ├── payload/
    │   │   │   └── OrderEventPayload.java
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
- 데이터베이스: `mininbss3`
- 사용자: `usr3` / 비밀번호: `new1234!`
- 포트: `3306`

### 2. Apache Kafka
- Kafka 컨테이너가 실행 중이어야 함
- 토픽: `mininbss-orders-topic`
- 포트: `9092`

### 3. Keycloak (인증 활성화 시)
- Keycloak 26.0 컨테이너가 실행 중이어야 함
- Realm: `mininbss`
- Client ID: `backend`
- 포트: `8090`

## 설정

### application.yml 주요 설정

```yaml
server:
  port: 8083
  servlet:
    context-path: /order

spring:
  datasource:
    url: jdbc:mysql://localhost:3306/mininbss3?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Seoul
    username: usr3
    password: new1234!

  kafka:
    bootstrap-servers: localhost:9092
    producer:
      key-serializer: org.apache.kafka.common.serialization.StringSerializer
      value-serializer: org.springframework.kafka.support.serializer.JsonSerializer

# 인증 설정
auth:
  enabled: false  # 기본값: false (인증 비활성화)
  issuer-uri: http://localhost:8090/realms/mininbss
  jwk-set-uri: http://localhost:8090/realms/mininbss/protocol/openid-connect/certs

# Kafka 토픽 설정
kafka:
  topic:
    orders: mininbss-orders-topic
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
- `http://localhost:8083/order`

### Swagger UI
- `http://localhost:8083/order/swagger-ui.html`

### API 목록 (모든 API는 POST 방식)

| 엔드포인트 | 설명 | 요청 본문 |
|-----------|------|-----------|
| `POST /api/order/search` | 주문 조회 | `{"orderId": 123}` |
| `POST /api/order/create` | 주문 생성 | `{"phoneNumber": "010-1234-5678", "customerId": 1, "planCode": "PLAN001", ...}` |

## Kafka 이벤트 발행

### 토픽 정보
- **토픽명**: `mininbss-orders-topic`
- **메시지 키**: 주문 ID (String)
- **메시지 값**: OrderEventPayload (JSON)

### 발행되는 이벤트
주문 생성 API 실행 후 다음 정보가 포함된 이벤트가 발행됩니다:

```json
{
  "orderId": 1,
  "customerId": 1,
  "orderNo": "ORD-20240830-000001",
  "phoneNumber": "010-1234-5678",
  "eventType": "CREATED",
  "timestamp": "2024-08-30T10:30:00",
  "source": "order-service"
}
```

### 이벤트 발행 로그
```
Kafka 이벤트 발행 완료: 토픽=mininbss-orders-topic, 주문ID=1, 고객ID=1
```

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
curl -X POST http://localhost:8083/order/api/order/create \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -d '{"phoneNumber": "010-1234-5678", "customerId": 1, "planCode": "PLAN001"}'
```

## DDL ↔ Entity 1:1 매핑

### usr3.ddl 테이블 구조

#### orders 테이블
```sql
CREATE TABLE orders (
  id                   BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '주문 PK',
  phone_number         VARCHAR(20)  NOT NULL COMMENT '전화번호(숫자/하이픈)',
  order_no             VARCHAR(64)  NOT NULL COMMENT '주문번호(비즈니스 키, 예: ORD-YYYYMMDD-000001)',
  customer_id          BIGINT       NOT NULL COMMENT '고객 ID',
  plan_code            VARCHAR(50)  NOT NULL COMMENT '요금제 코드(참조용 문자열)',
  device_code          VARCHAR(50)  NULL COMMENT '기기 코드(옵션, 참조용 문자열)',
  addon_service_codes  TEXT         NULL COMMENT '부가서비스 코드 리스트(쉼표 구분: code1,code2,...)',
  quantity             INT          NOT NULL DEFAULT 1 COMMENT '주문 수량',
  submitter_sub        VARCHAR(36)  NULL COMMENT '접수자 Keycloak Subject(UUID)',
  requested_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '주문 접수일시'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='주문 정보';
```

### Entity 매핑
- 모든 컬럼명, 타입, 제약조건이 정확히 매핑됨
- Auto Increment, Primary Key, Unique Key, Index 등 모든 속성 반영
- LocalDateTime 타입으로 날짜/시간 필드 매핑
- TEXT 타입은 columnDefinition으로 매핑

## 로컬 실행 방법

### 1. Maven 빌드
```bash
cd backend-order
mvn clean package
```

### 2. 애플리케이션 실행
```bash
java -jar target/order-1.0.0.jar
```

### 3. 헬스 체크
```bash
curl http://localhost:8083/order/actuator/health
```

### 4. Swagger UI 접속
브라우저에서 `http://localhost:8083/order/swagger-ui.html` 접속

## API 사용 예시

### 주문 생성
```bash
curl -X POST http://localhost:8083/order/api/order/create \
  -H "Content-Type: application/json" \
  -d '{
    "phoneNumber": "010-1234-5678",
    "customerId": 1,
    "planCode": "PLAN001",
    "deviceCode": "DEV001",
    "addonServiceCodes": ["SVC001", "SVC002"],
    "quantity": 1,
    "submitterSub": "550e8400-e29b-41d4-a716-446655440000"
  }'
```

### 주문 조회
```bash
curl -X POST http://localhost:8083/order/api/order/search \
  -H "Content-Type: application/json" \
  -d '{"orderId": 1}'
```

## Kafka 메시지 확인

### Kafka CLI로 메시지 확인
```bash
# Kafka 컨테이너에 접속
docker exec -it kafka /bin/bash

# 토픽 목록 확인
kafka-topics --bootstrap-server kafka:9092 --list

# 메시지 확인
kafka-console-consumer --bootstrap-server kafka:9092 \
  --topic mininbss-orders-topic \
  --from-beginning
```

### 메시지 발행 모니터링
- 주문 생성 API 호출 후 Kafka 이벤트 발행 로그 확인
- 토픽에 메시지가 정상적으로 발행되었는지 확인

## 로그 확인

애플리케이션 로그는 콘솔에 출력되며, Log4j2를 사용하여 다음과 같은 패턴으로 출력됩니다:
```
HH:mm:ss.SSS [thread] LEVEL logger - message
```

### 주요 로그 패턴
- 주문 생성/조회 로그
- Kafka 이벤트 발행 로그
- 보안 설정 로그
- 데이터베이스 연결 로그

## 주문번호 생성 규칙

주문번호는 다음 형식으로 자동 생성됩니다:
- **형식**: `ORD-YYYYMMDD-000001`
- **예시**: `ORD-20240830-000001`
- **생성 로직**: 현재 날짜 + 6자리 랜덤 숫자

## TODO

- [ ] 단위 테스트 작성
- [ ] 통합 테스트 작성
- [ ] 예외 처리 강화
- [ ] 운영 프로파일 설정
- [ ] 메트릭 수집 (Micrometer)
- [ ] API 버전 관리
- [ ] Kafka 메시지 재시도 로직 구현
- [ ] 데드레터 큐 처리
- [ ] 주문번호 생성 로직 개선 (시퀀스/Redis 사용)
- [ ] Kafka 컨슈머 구현
- [ ] 이벤트 소싱 패턴 적용

## 참고 사항

- Keycloak 구성정보는 PROMPT_04.md와 ./docker/keycloak/docker-compose.yml 참조
- MySQL 데이터베이스는 ./docker/mysql/docker-compose.yml로 실행
- Kafka는 ./docker/kafka/docker-compose.yml로 실행
- 주문 데이터는 ./collect/order/ 디렉토리의 SQL 파일로 생성

---

*이 프로젝트는 Cursor AI가 생성했습니다.*

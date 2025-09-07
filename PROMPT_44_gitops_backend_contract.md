# Contract Backend GitOps CI/CD 파이프라인

## 📋 개요

**역할**: 시니어 Spring Boot 엔지니어 & 코드 생성기  
**목표**: GitOps 방법론을 사용하여 Contract Backend 마이크로서비스를 Azure AKS에 배포  
**대상**: 교육용 리소스 제약이 있는 프로덕션 준비 CI/CD 파이프라인

---

## 🎯 프로젝트 범위

### 주요 목표
- [ ] Azure AKS에 대한 GitOps 기반 배포
- [ ] 완전한 CI/CD 파이프라인 (ACR + AKS)
- [ ] 프로덕션 준비 컨테이너 오케스트레이션
- [ ] 교육용 최소 리소스 구성 (1 Pod)
- [ ] Kafka 이벤트 기반 아키텍처 통합 (Consumer)
- [ ] PostgreSQL 데이터베이스 연결
- [ ] 완전한 운영 기능

### 서비스 구성
- **서비스 이름**: `backend-contract`
- **포트**: `8080`
- **네임스페이스**: `mini-nbss`
- **복제본**: 1 (교육 목적)

---

## 🏗️ 아키텍처 및 환경

### Azure 인프라
| 구성 요소 | 값 | 설명 |
|-----------|-------|-------------|
| **구독** | `sub-az01-co001501-sbox-poc-144` | Azure 구독 |
| **리소스 그룹** | `rg-az01-co001501-sbox-poc-144` | 리소스 컨테이너 |
| **AKS 클러스터** | `aks-az01-sbox-poc-144` | Kubernetes 클러스터 |
| **ACR 레지스트리** | `acraz01sbox144` | 컨테이너 레지스트리 |
| **네임스페이스** | `mini-nbss` | Kubernetes 네임스페이스 |

### 의존성
#### PostgreSQL 데이터베이스
- **서비스 URL**: `postgresql.mini-nbss-postgresql.svc.cluster.local:5432`
- **데이터베이스**: `mininbss4`
- **자격 증명**: `usr4` / `new1234!`
- **스키마**: `contract` 테이블

#### Azure Event Hub 메시징 (Consumer)
- **서비스 URL**: `eh-az01-sbox-poc-144.servicebus.windows.net:9093`
- **보안 프로토콜**: `SASL_SSL`
- **인증 방식**: `PLAIN`
- **토픽**: `mininbss-orders-topic`
- **Consumer Group**: `contract-service-group`
- **역할**: 주문 이벤트 수신 및 계약 처리

### 작업 디렉토리
```
./backend-contract/                    # 애플리케이션 소스 및 CI/CD 스크립트
./gitops/k8s/backend-contract/        # Kubernetes 매니페스트 및 GitOps 스크립트
```

---

## 🔧 중요한 문제 해결책

### 1. 플랫폼 호환성 문제 ⚠️
**문제**: Apple Silicon Mac의 ARM64 이미지가 AMD64 AKS 노드에서 실패

**해결책**:
```bash
# AMD64 플랫폼 빌드 강제
docker build --platform linux/amd64 -t [image] .
```

### 2. Docker Maven SSL 인증서 문제 🔒
**문제**: Docker에서 Maven 의존성 다운로드 중 SSL 인증서 실패

**해결책**: 로컬 Maven 빌드 + JAR 복사 접근법
```bash
# 1단계: 로컬 Maven 빌드
mvn clean package -DskipTests

# 2단계: Dockerfile 수정
COPY target/*.jar app.jar
```

### 3. ACR 인증 문제 🔐
**문제**: ACR에서 이미지 풀링 시 401 Unauthorized

**해결책**: 이미지 풀 시크릿 생성
```bash
kubectl create secret docker-registry acr-secret \
  --docker-server=acraz01sbox144.azurecr.io \
  --docker-username=$ACR_USERNAME \
  --docker-password=$ACR_PASSWORD \
  --namespace=mini-nbss
```

### 4. 크로스 네임스페이스 DNS 해결 🗄️
**문제**: 네임스페이스 간 서비스 디스커버리 실패

**해결책**: 전체 FQDN 사용 (Event Hub의 경우 외부 URL 사용)
```yaml
SPRING_DATASOURCE_URL: "jdbc:postgresql://postgresql.mini-nbss-postgresql.svc.cluster.local:5432/mininbss4"
SPRING_KAFKA_BOOTSTRAP_SERVERS: "eh-az01-sbox-poc-144.servicebus.windows.net:9093"
```

### 5. 헬스 체크 최적화 🏥
**문제**: 외부 의존성으로 인한 기본 헬스 체크 실패

**해결책**: 분리된 liveness/readiness 프로브
```yaml
livenessProbe:
  httpGet:
    path: /contract/actuator/health/liveness
    initialDelaySeconds: 120
readinessProbe:
  httpGet:
    path: /contract/actuator/health/readiness
    initialDelaySeconds: 60
```

### 6. JVM 호환성 문제 ☕
**문제**: JDK 17에서 더 이상 사용되지 않는 JVM 옵션

**해결책**: JDK 17 호환 옵션
```dockerfile
ENV JAVA_OPTS="-XX:+UseContainerSupport \
               -XX:MaxRAMPercentage=75.0 \
               -XX:+UseG1GC \
               -XX:+UseStringDeduplication"
```

### 7. 환경 변수 바인딩 문제 🔧
**문제**: Spring Boot가 Kubernetes 환경 변수를 인식하지 못함

**해결책**: 명시적 환경 변수 바인딩
```yaml
spring:
  datasource:
    url: ${SPRING_DATASOURCE_URL:jdbc:postgresql://localhost:5432/mininbss4}
    username: ${SPRING_DATASOURCE_USERNAME:usr4}
    password: ${SPRING_DATASOURCE_PASSWORD:new1234!}
  kafka:
    bootstrap-servers: ${SPRING_KAFKA_BOOTSTRAP_SERVERS:localhost:29092}
```

### 8. PostgreSQL 연결 문제 🐘
**문제**: PostgreSQL 드라이버 및 연결 설정 오류

**해결책**: PostgreSQL 특화 설정
```yaml
SPRING_DATASOURCE_DRIVER_CLASS_NAME: "org.postgresql.Driver"
SPRING_JPA_PROPERTIES_HIBERNATE_DIALECT: "org.hibernate.dialect.PostgreSQLDialect"
```

### 9. Azure Event Hub 연결 문제 📡
**문제**: Azure Event Hub SASL 인증 및 연결 설정 오류

**해결책**: Event Hub 특화 설정
```yaml
SPRING_KAFKA_BOOTSTRAP_SERVERS: "eh-az01-sbox-poc-144.servicebus.windows.net:9093"
SPRING_KAFKA_SECURITY_PROTOCOL: "SASL_SSL"
SPRING_KAFKA_SASL_MECHANISM: "PLAIN"
SPRING_KAFKA_SASL_JAAS_CONFIG: "org.apache.kafka.common.security.plain.PlainLoginModule required username=\"$ConnectionString\" password=\"<Event-Hub-Connection-String>\";"
```

### 10. Event Hub 연결성 문제 🔗
**문제**: AKS에서 Azure Event Hub로의 네트워크 연결 실패

**해결책**: 
1. **방화벽 설정 확인**: Event Hub 네임스페이스에서 AKS IP 대역 허용
2. **아웃바운드 규칙**: AKS 서브넷에서 *.servicebus.windows.net:9093 허용
3. **연결 테스트**: 제공된 연결성 테스트 스크립트 사용
```bash
./test-eventhub-connectivity.sh
```

---

## 📁 파일 구조 및 결과물

### Kubernetes 매니페스트 (`./gitops/k8s/backend-contract/`)
| 파일 | 목적 | 주요 기능 |
|------|---------|--------------|
| `namespace.yaml` | 네임스페이스 정의 | mini-nbss 네임스페이스 |
| `serviceaccount.yaml` | 서비스 계정 | Pod 보안 컨텍스트 |
| `secret.yaml` | 데이터베이스 자격 증명 | Base64 인코딩된 시크릿 |
| `configmap.yaml` | 애플리케이션 설정 | PostgreSQL, Kafka FQDN, JVM 설정 |
| `deployment.yaml` | 메인 배포 | 분리된 헬스 프로브, Kafka Consumer |
| `service.yaml` | ClusterIP 서비스 | 내부 통신 |
| `kustomization.yaml` | Kustomize 설정 | 리소스 관리 |
| `setup-eventhub-secret.sh` | Event Hub 설정 | 연결 문자열 시크릿 생성 |
| `test-eventhub-connectivity.sh` | 연결성 테스트 | AKS-Event Hub 연결 확인 |
| `README.md` | 운영 가이드 | 완전한 문서화 |

### CI/CD 스크립트 (`./backend-contract/`)
| 파일 | 목적 | 주요 기능 |
|------|---------|--------------|
| `Dockerfile` | 컨테이너 이미지 | JDK 17, JAR 복사 접근법 |
| `azure-pipelines.yml` | Azure DevOps 파이프라인 | 다단계 CI/CD |
| `build-and-push-acr.sh` | ACR 빌드/푸시 | linux/amd64 플랫폼 |
| `create-acr-secret.sh` | ACR 인증 | 시크릿 관리 |
| `deploy-to-aks.sh` | AKS 배포 | 완전한 배포 |
| `undeploy-from-aks.sh` | 정리 | 리소스 제거 |

### GitOps 스크립트 (`./gitops/k8s/backend-contract/`)
| 파일 | 목적 | 주요 기능 |
|------|---------|--------------|
| `deploy-to-aks.sh` | GitOps 배포 | 선언적 배포 |
| `undeploy-from-aks.sh` | GitOps 정리 | 리소스 정리 |

---

## ⚙️ 구성 사양

### 리소스 제한 (교육용)
```yaml
resources:
  requests:
    memory: "512Mi"
    cpu: "300m"
  limits:
    memory: "1Gi"
    cpu: "600m"
```

### 헬스 체크 구성
```yaml
livenessProbe:
  httpGet:
    path: /contract/actuator/health/liveness
    port: 8080
  initialDelaySeconds: 120
  periodSeconds: 30
  timeoutSeconds: 10
  failureThreshold: 3

readinessProbe:
  httpGet:
    path: /contract/actuator/health/readiness
    port: 8080
  initialDelaySeconds: 60
  periodSeconds: 10
  timeoutSeconds: 5
  failureThreshold: 3
```

### Azure Event Hub Consumer 구성
```yaml
spring:
  kafka:
    bootstrap-servers: eh-az01-sbox-poc-144.servicebus.windows.net:9093
    security:
      protocol: SASL_SSL
    sasl:
      mechanism: PLAIN
      jaas:
        config: org.apache.kafka.common.security.plain.PlainLoginModule required username="$ConnectionString" password="<Event-Hub-Connection-String>";
    consumer:
      group-id: contract-service-group
      auto-offset-reset: latest
      key-deserializer: org.apache.kafka.common.serialization.StringDeserializer
      value-deserializer: org.springframework.kafka.support.serializer.JsonDeserializer
      properties:
        spring.json.trusted.packages: "*"
        spring.json.type.mapping: "orderEvent:com.kt.mininbss.contract.order.payload.OrderEventPayload"
        security.protocol: SASL_SSL

kafka:
  topics:
    orders: mininbss-orders-topic
```

### PostgreSQL 구성
```yaml
spring:
  datasource:
    url: jdbc:postgresql://postgresql.mini-nbss-postgresql.svc.cluster.local:5432/mininbss4
    username: usr4
    password: new1234!
    driver-class-name: org.postgresql.Driver
  jpa:
    properties:
      hibernate:
        dialect: org.hibernate.dialect.PostgreSQLDialect
```

---

## 🚀 배포 워크플로우

### 빠른 시작 명령어
```bash
# 1. ACR에 빌드 및 푸시
cd backend-contract
./build-and-push-acr.sh

# 2. ACR 시크릿 생성
./create-acr-secret.sh

# 3. Event Hub 연결 설정
cd ../gitops/k8s/backend-contract
./setup-eventhub-secret.sh

# 4. Event Hub 연결성 테스트 (선택사항)
./test-eventhub-connectivity.sh

# 5. AKS에 배포
./deploy-to-aks.sh
```

### 상세 실행 단계
1. **Maven 빌드**: `mvn clean package -DskipTests` (로컬 실행)
2. **Docker 빌드**: `--platform linux/amd64` (AKS 호환성을 위해 필수)
3. **ACR 푸시**: Azure Container Registry에 이미지 업로드
4. **시크릿 생성**: ACR 액세스 자격 증명
5. **Event Hub 설정**: 연결 문자열 시크릿 생성
6. **연결성 테스트**: Azure Event Hub 네트워크 연결 확인
7. **매니페스트 적용**: `kubectl apply -k .`
8. **배포 검증**: 헬스 체크, PostgreSQL 연결, Event Hub Consumer 상태 검증

---

## ✅ 검증 체크리스트

### 배포 검증
- [ ] Pod 상태: `1/1 Running`
- [ ] Liveness 프로브: `/contract/actuator/health/liveness`가 200 반환
- [ ] Readiness 프로브: `/contract/actuator/health/readiness`가 200 반환
- [ ] PostgreSQL 연결성: 헬스 체크에서 `UP` 표시
- [ ] Azure Event Hub 연결성: mininbss-orders-topic 구독 확인
- [ ] Event Hub 인증: SASL_SSL 연결 성공
- [ ] Docker 이미지: ACR 푸시 성공
- [ ] 이미지 풀 시크릿: `ImagePullBackOff` 오류 없음
- [ ] 서비스 접근성: 내부 클러스터 통신
- [ ] Swagger UI: `/contract/swagger-ui.html` 접근 가능
- [ ] Contract CRUD API: 모든 엔드포인트 기능적
- [ ] Event Hub Consumer: 주문 이벤트 수신 확인
- [ ] Event Processing: 주문 이벤트 → 계약 생성 플로우 확인
- [ ] 연결성 테스트: `test-eventhub-connectivity.sh` 성공

### 헬스 엔드포인트
- **Liveness**: `http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health/liveness`
- **Readiness**: `http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health/readiness`
- **Health**: `http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/actuator/health`
- **Swagger**: `http://backend-contract.mini-nbss.svc.cluster.local:8080/contract/swagger-ui.html`

### Azure Event Hub Consumer 검증
- **Bootstrap Servers**: `eh-az01-sbox-poc-144.servicebus.windows.net:9093`
- **Security Protocol**: `SASL_SSL` 인증 성공
- **Topic**: `mininbss-orders-topic` 구독 및 메시지 수신
- **Consumer Group**: `contract-service-group` 등록 확인
- **Message Processing**: 주문 이벤트 처리 로그 확인
- **Connectivity Test**: `./test-eventhub-connectivity.sh` 통과

### PostgreSQL 연결성 검증
- **Database URL**: `postgresql.mini-nbss-postgresql.svc.cluster.local:5432/mininbss4`
- **Connection Pool**: 연결 풀 상태 확인
- **Query Execution**: 기본 쿼리 실행 테스트

---

## 🚫 제약사항 및 요구사항

### 개발 제약사항
- ❌ **Java 코드 수정 금지** (설정 파일만)
- ❌ **외부 디렉토리 작업 금지**
- ✅ **네이밍 규칙**: mini-nbss 서비스 표준과 일치해야 함

### 기술 요구사항
- ✅ **Docker 플랫폼**: `linux/amd64` 빌드 필수
- ✅ **Maven 접근법**: 로컬 빌드 + JAR 복사 (SSL 문제 해결)
- ✅ **PostgreSQL 연결**: 크로스 네임스페이스 FQDN 사용
- ✅ **Kafka 연결**: 크로스 네임스페이스 FQDN 사용
- ✅ **헬스 프로브**: 분리된 liveness/readiness 구성
- ✅ **이벤트 기반**: Kafka Consumer 통합

---

## 🎯 성공 기준

### 주요 목표
✅ **완전 자동화된 GitOps CI/CD 파이프라인**  
✅ **프로덕션 수준 컨테이너 오케스트레이션**  
✅ **교육용 최소 리소스 구현**  
✅ **실제 프로덕션 문제 해결 경험**  
✅ **완전한 Contract 마이크로서비스 배포 및 운영**  
✅ **이벤트 기반 아키텍처 통합 (Kafka Consumer)**  
✅ **PostgreSQL 데이터베이스 통합**

### 품질 메트릭
- **배포 시간**: < 7분 (PostgreSQL + Kafka 연결 포함)
- **리소스 효율성**: 최소 교육용 공간
- **신뢰성**: 99.9% 가동 시간 목표
- **보안**: 비루트 사용자, 시크릿 관리
- **관찰 가능성**: 포괄적인 헬스 모니터링
- **이벤트 처리**: Kafka 메시지 수신 성공률 > 99%
- **데이터베이스 성능**: PostgreSQL 연결 풀 효율성 > 95%

---

## 📡 이벤트 기반 아키텍처

### Kafka Consumer 역할
```yaml
Contract Service (Consumer):
├── Topic: mininbss-orders-topic
├── Consumer Group: contract-service-group
├── Processing:
│   ├── ORDER_CREATED → 계약 생성
│   ├── ORDER_UPDATED → 계약 수정
│   └── ORDER_CANCELLED → 계약 취소
└── Database: PostgreSQL (mininbss4)
```

### 처리하는 이벤트 페이로드 예시
```json
{
  "eventType": "ORDER_CREATED",
  "orderId": "ORD-12345",
  "customerId": "CUST-001",
  "products": [
    {
      "productId": "PROD-001",
      "quantity": 1,
      "price": 29.99
    }
  ],
  "totalAmount": 29.99,
  "orderStatus": "PENDING",
  "timestamp": "2025-09-07T17:30:00Z",
  "metadata": {
    "source": "order-service",
    "version": "1.0"
  }
}
```

### 생성되는 계약 데이터 예시
```json
{
  "contractId": "CONT-67890",
  "orderId": "ORD-12345",
  "customerId": "CUST-001",
  "contractType": "SERVICE_AGREEMENT",
  "status": "DRAFT",
  "terms": {
    "duration": "12_MONTHS",
    "monthlyFee": 29.99,
    "products": ["PROD-001"]
  },
  "createdAt": "2025-09-07T17:30:05Z",
  "effectiveDate": "2025-09-07T00:00:00Z"
}
```

---

## 📚 추가 리소스

### 문제 해결 가이드
- Pod 로그 확인: `kubectl logs -n mini-nbss -l app=backend-contract -f`
- 테스트용 포트 포워딩: `kubectl port-forward -n mini-nbss svc/backend-contract 8080:8080`
- 리소스 모니터링: `kubectl top pods -n mini-nbss -l app=backend-contract`
- PostgreSQL 연결 테스트: `kubectl exec -n mini-nbss-postgresql postgresql-0 -- psql -U usr4 -d mininbss4 -c "SELECT 1"`
- Event Hub Consumer 상태: Azure Portal에서 Consumer Group 모니터링 또는 애플리케이션 로그 확인
- Event Hub 연결성 테스트: `./test-eventhub-connectivity.sh`

### 유용한 명령어
```bash
# 배포 상태 확인
kubectl get deployment backend-contract -n mini-nbss

# Pod 상태 확인
kubectl get pods -n mini-nbss -l app=backend-contract

# 서비스 확인
kubectl get service backend-contract -n mini-nbss

# 배포 설명
kubectl describe deployment backend-contract -n mini-nbss

# PostgreSQL 연결 테스트
kubectl port-forward -n mini-nbss-postgresql svc/postgresql 5432:5432
psql -h localhost -U usr4 -d mininbss4

# Kafka Consumer Group 확인
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-consumer-groups.sh \
  --bootstrap-server localhost:9092 --list
```

### Azure Event Hub 테스트 명령어
```bash
# Event Hub 연결성 테스트
./test-eventhub-connectivity.sh

# Event Hub Consumer 로그 확인
kubectl logs -n mini-nbss -l app=backend-contract -f | grep -i event

# Event Hub 연결 문자열 시크릿 확인
kubectl get secret backend-contract-secret -n mini-nbss -o yaml

# Consumer Group 상태 (Azure Portal 또는 Azure CLI)
az eventhubs consumergroup show \
  --resource-group rg-az01-co001501-sbox-poc-144 \
  --namespace-name eh-az01-sbox-poc-144 \
  --eventhub-name mininbss-orders-topic \
  --name contract-service-group

# Event Hub 메트릭 확인 (Azure CLI)
az monitor metrics list \
  --resource /subscriptions/sub-az01-co001501-sbox-poc-144/resourceGroups/rg-az01-co001501-sbox-poc-144/providers/Microsoft.EventHub/namespaces/eh-az01-sbox-poc-144/eventhubs/mininbss-orders-topic \
  --metric IncomingMessages,OutgoingMessages
```

### PostgreSQL 관리 명령어
```bash
# 데이터베이스 상태 확인
kubectl exec -n mini-nbss-postgresql postgresql-0 -- pg_isready -U usr4 -d mininbss4

# 테이블 확인
kubectl exec -n mini-nbss-postgresql postgresql-0 -- psql -U usr4 -d mininbss4 -c "\dt"

# 계약 테이블 레코드 수 확인
kubectl exec -n mini-nbss-postgresql postgresql-0 -- psql -U usr4 -d mininbss4 -c "SELECT COUNT(*) FROM contract;"
```

---

*이 문서는 일반적인 프로덕션 문제와 교육용 리소스 제약에 대한 해결책과 함께 Azure AKS에서 GitOps 방법론을 사용하여 Contract Backend 마이크로서비스를 배포하는 포괄적인 가이드 역할을 합니다. PostgreSQL 데이터베이스와 Kafka Consumer를 통한 이벤트 기반 아키텍처 통합이 포함되어 있습니다.*
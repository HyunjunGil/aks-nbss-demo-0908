# Mini-NBSS MVP 교육 가이드

> **이 프로젝트는 Cursor를 기반으로 구현된 통신 BSS(Business Support System) MVP입니다.**

## 📋 개요

본 교육 가이드는 Cursor AI를 활용하여 마이크로서비스 아키텍처 기반의 통신 BSS 시스템을 단계별로 구축하는 과정을 다룹니다. 교육용으로 설계되어 최소 리소스로 실제 프로덕션 환경과 유사한 경험을 제공합니다.

## 🎯 교육 목표

- **마이크로서비스 아키텍처** 이해 및 구현
- **Docker 컨테이너화** 및 오케스트레이션
- **Spring Boot 백엔드** 개발 (Java 17, JPA, Security)
- **Vue.js 프론트엔드** 개발 (TypeScript, Element Plus)
- **GitOps 기반 CI/CD** 파이프라인 구축
- **Azure AKS** 클라우드 배포 및 운영
- **이벤트 기반 아키텍처** (Kafka) 구현

## 🏗️ 시스템 아키텍처

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────────┐
│   Frontend      │    │   API Gateway    │    │   Backend Services  │
│   (Vue.js)      │───▶│   (Spring Cloud  │───▶│                     │
│   Port: 3000    │    │    Gateway)      │    │  ┌─────────────────┐ │
└─────────────────┘    │   Port: 8080     │    │  │ Customer (8081) │ │
                       └──────────────────┘    │  │ Product  (8082) │ │
                                              │  │ Order    (8083) │ │
┌─────────────────┐    ┌──────────────────┐    │  │ Contract (8084) │ │
│   Databases     │    │   Message Queue  │    │  └─────────────────┘ │
│                 │    │                  │    └─────────────────────┘
│  ┌─────────────┐│    │  ┌─────────────┐ │
│  │ MySQL       ││    │  │ Kafka       │ │
│  │ PostgreSQL  ││    │  │ (Events)    │ │
│  │ Redis       ││    │  └─────────────┘ │
│  └─────────────┘│    └──────────────────┘
└─────────────────┘
```

## 📚 교육 단계별 가이드

### 1단계: 인프라 환경 구성 (PROMPT_0?_docker*.md)

로컬 개발 환경을 위한 Docker 기반 인프라를 구축합니다.

#### 1.1 MySQL 설치 및 설정
- **파일**: `PROMPT_01_docker_mysql.md`
- **목적**: 고객, 상품 데이터베이스 구축
- **주요 작업**:
  - `./docker/mysql/docker-compose.yml`로 MySQL 컨테이너 실행
  - 다중 데이터베이스 및 사용자 계정 생성 (`usr1`, `usr2`, `usr3`)
  - DDL 스크립트 실행으로 테이블 생성
  - 한글 캐릭터셋 설정 (UTF-8)

#### 1.2 PostgreSQL 설치 및 설정
- **파일**: `PROMPT_02_docker_postgresql.md`
- **목적**: 계약 데이터베이스 구축
- **주요 작업**:
  - PostgreSQL 컨테이너 실행
  - `usr4` 계정으로 `mininbss4` 데이터베이스 생성
  - Contract 테이블 스키마 생성

#### 1.3 Kafka 메시징 시스템
- **파일**: `PROMPT_03_docker_kafka.md`
- **목적**: 마이크로서비스 간 이벤트 기반 통신
- **주요 작업**:
  - Kafka + Zookeeper 컨테이너 실행
  - `mininbss-orders-topic` 토픽 생성
  - Producer/Consumer 테스트

#### 1.4 Redis 캐시 시스템
- **파일**: `PROMPT_04_docker_redis.md`
- **목적**: 성능 최적화를 위한 캐싱
- **주요 작업**:
  - Redis 컨테이너 실행
  - TTL 설정 테스트
  - 캐시 동작 확인

#### 1.5 Keycloak 인증 서버
- **파일**: `PROMPT_05_docker_keycloak.md`
- **목적**: OAuth2/JWT 기반 인증 시스템
- **주요 작업**:
  - Keycloak 서버 실행
  - `mininbss` Realm 생성
  - 사용자 및 클라이언트 설정
  - JWT 토큰 발급 테스트

### 2단계: 데이터 준비 (PROMPT_1?_data*.md)

시스템에서 사용할 테스트 데이터를 생성하고 저장합니다.

#### 2.1 고객 데이터 생성
- **파일**: `PROMPT_11_data_customer.md`
- **목적**: 실제와 유사한 고객 데이터 100개 생성
- **데이터 특성**:
  - 한국인 보편적 이름
  - 생년월일: 1970-2010년 범위
  - 이메일: 과일.색상@도시.com 형태
- **저장 위치**: `./collect/customer/`

#### 2.2 상품 데이터 수집
- **파일**: `PROMPT_12_data_product.md`
- **목적**: KT 웹사이트에서 실제 상품 정보 수집
- **수집 항목**:
  - 디바이스 50개
  - 요금제 70개  
  - 부가서비스 100개
- **저장 위치**: `./collect/product/`

### 3단계: 백엔드 마이크로서비스 개발 (PROMPT_2?_*.md)

Spring Boot 기반의 마이크로서비스들을 개발합니다.

#### 3.1 Customer 백엔드 서비스
- **파일**: `PROMPT_21_backend_customer.md`
- **기술 스택**: Spring Boot 3.3.x, JPA, MySQL, OAuth2, Swagger
- **포트**: 8081, Context Path: `/customer`
- **주요 API**:
  - 고객명 Like 조회: `POST /api/customer/search/name`
  - 생년월일 Like 조회: `POST /api/customer/search/birthdate`
  - 이메일 Like 조회: `POST /api/customer/search/email`
  - 고객 생성: `POST /api/customer/create`
  - 고객 변경: `POST /api/customer/update`

#### 3.2 Product 백엔드 서비스
- **파일**: `PROMPT_22_backend_product.md`
- **기술 스택**: Spring Boot 3.3.x, JPA, MySQL, Redis Cache, OAuth2
- **포트**: 8082, Context Path: `/product`
- **특징**: Redis 캐시어사이드 패턴 적용 (TTL 1시간)
- **주요 API**:
  - 핸드폰 조회: `POST /api/product/search/phone`, `POST /api/product/all/phones`
  - 부가서비스 조회: `POST /api/product/search/service`, `POST /api/product/all/services`
  - 요금제 조회: `POST /api/product/search/plan`, `POST /api/product/all/plans`

#### 3.3 Order 백엔드 서비스
- **파일**: `PROMPT_23_backend_order.md`
- **기술 스택**: Spring Boot 3.3.x, JPA, MySQL, Kafka Producer, OAuth2
- **포트**: 8083, Context Path: `/order`
- **특징**: Kafka를 통한 주문 이벤트 발행
- **주요 API**:
  - 주문 조회: `POST /api/order/search`
  - 주문 생성: `POST /api/order/create` (Kafka 이벤트 발행)

#### 3.4 Contract 백엔드 서비스
- **파일**: `PROMPT_24_backend_contract.md`
- **기술 스택**: Spring Boot 3.3.x, JPA, PostgreSQL, Kafka Consumer, OAuth2
- **포트**: 8084, Context Path: `/contract`
- **특징**: Kafka 주문 이벤트 구독 및 계약 자동 생성
- **주요 API**:
  - 계약 조회: `POST /api/contract/search`
  - 계약 생성: `POST /api/contract/create`
  - 계약 변경: `POST /api/contract/update`

#### 3.5 API Gateway
- **파일**: `PROMPT_25_apigw.md`
- **기술 스택**: Spring Cloud Gateway, WebFlux Security, OAuth2
- **포트**: 8080
- **라우팅 규칙**:
  - `/customer/**` → backend-customer:8081
  - `/product/**` → backend-product:8082
  - `/order/**` → backend-order:8083
  - `/contract/**` → backend-contract:8084

### 4단계: 프론트엔드 개발 (PROMPT_26_frontend.md)

Vue.js 기반의 모바일 상품 가입·변경 웹 애플리케이션을 개발합니다.

#### 4.1 기술 스택
- **Frontend**: Vue 3, TypeScript, Element Plus
- **상태관리**: Pinia
- **라우팅**: Vue Router
- **HTTP**: Axios
- **개발서버**: Vite

#### 4.2 주요 기능
- **고객 관리**: 조회, 생성, 선택
- **상품 선택**: 핸드폰, 요금제, 부가서비스
- **신규 가입**: 전체 상품 선택 후 주문
- **서비스 변경**: 기존 상품 기준 변경사항만 주문
- **실시간 가격 계산**: 선택 상품별 월납입금 표시

#### 4.3 UI/UX 특징
- Full-screen 레이아웃
- 반응형 디자인
- Element Plus 팝업 다이얼로그
- API Gateway 연동 (프록시 설정)

### 5단계: 클라우드 인프라 배포 (PROMPT_3?_gitops*.md)

Azure AKS에 인프라 컴포넌트들을 Helm Chart로 배포합니다.

#### 5.1 MySQL 클러스터 배포
- **파일**: `PROMPT_31_gitops_mysql.md`
- **네임스페이스**: `mini-nbss-mysql`
- **특징**: 교육용 최소 리소스 설정, 기본 스토리지 클래스 사용

#### 5.2 PostgreSQL 클러스터 배포
- **파일**: `PROMPT_32_gitops_postgresql.md`
- **네임스페이스**: `mini-nbss-postgresql`
- **용도**: Contract 서비스 전용 데이터베이스

#### 5.3 Redis 클러스터 배포
- **파일**: `PROMPT_33_gitops_redis.md`
- **네임스페이스**: `mini-nbss-redis`
- **용도**: Product 서비스 캐싱

#### 5.4 Kafka 클러스터 배포
- **파일**: `PROMPT_34_gitops_kafka.md`
- **네임스페이스**: `mini-nbss-kafka`
- **특징**: `mininbss-orders-topic` 토픽 자동 생성

### 6단계: 애플리케이션 GitOps 배포 (PROMPT_4?_gitops*.md)

개발한 마이크로서비스들을 Azure AKS에 GitOps 방식으로 배포합니다.

#### 6.1 공통 GitOps 구성요소

**Azure 인프라 정보**:
- **구독**: `sub-az01-co001501-sbox-poc-144`
- **리소스 그룹**: `rg-az01-co001501-sbox-poc-144`
- **AKS 클러스터**: `aks-az01-sbox-poc-144`
- **ACR 레지스트리**: `acraz01sbox144`
- **네임스페이스**: `mini-nbss`

**주요 해결 문제들**:
- **플랫폼 호환성**: ARM64 → AMD64 빌드 (`--platform linux/amd64`)
- **Maven SSL 인증서**: 로컬 빌드 + JAR 복사 방식
- **ACR 인증**: 이미지 풀 시크릿 생성
- **크로스 네임스페이스 DNS**: FQDN 사용
- **헬스 체크 최적화**: liveness/readiness 분리
- **JVM 호환성**: JDK 17 최적화 옵션

#### 6.2 Customer 서비스 배포
- **파일**: `PROMPT_41_gitops_backend_customer.md`
- **포트**: 8080 (클러스터 내부)
- **데이터베이스**: `mysql.mini-nbss-mysql.svc.cluster.local:3306/mininbss1`
- **리소스**: CPU 250m-500m, Memory 256Mi-512Mi

#### 6.3 Product 서비스 배포
- **파일**: `PROMPT_42_gitops_backend_product.md`
- **포트**: 8080 (클러스터 내부)
- **데이터베이스**: `mysql.mini-nbss-mysql.svc.cluster.local:3306/mininbss2`
- **캐시**: `redis-master.mini-nbss-redis.svc.cluster.local:6379`

#### 6.4 Order 서비스 배포
- **파일**: `PROMPT_43_gitops_backend_order.md`
- **포트**: 8080 (클러스터 내부)
- **데이터베이스**: `mysql.mini-nbss-mysql.svc.cluster.local:3306/mininbss3`
- **메시징**: `kafka.mini-nbss-kafka.svc.cluster.local:9092`
- **특징**: Kafka Producer 역할

#### 6.5 Contract 서비스 배포
- **파일**: `PROMPT_44_gitops_backend_contract.md`
- **포트**: 8080 (클러스터 내부)
- **데이터베이스**: `postgresql.mini-nbss-postgresql.svc.cluster.local:5432/mininbss4`
- **메시징**: `kafka.mini-nbss-kafka.svc.cluster.local:9092`
- **특징**: Kafka Consumer 역할 (주문 이벤트 → 계약 생성)

#### 6.6 API Gateway 배포
- **파일**: `PROMPT_45_gitops_apigw.md`
- **포트**: 8080 (외부 접근 가능)
- **라우팅**: 4개 백엔드 서비스로 트래픽 분산
- **특징**: Spring Cloud Gateway, WebFlux Security

#### 6.7 Frontend 배포
- **파일**: `PROMPT_46_gitops_frontend.md`
- **포트**: 80 (Nginx)
- **접근**: `mini-nbss.20.249.154.255.nip.io`
- **특징**: 
  - Multi-stage Docker 빌드 (Node.js + Nginx)
  - SPA 라우팅 지원
  - API Gateway 프록시 설정
  - SSL 인증서 문제 해결 (npm 설정 최적화)

## 🚀 빠른 시작 가이드

### 전제조건
- Docker & Docker Compose
- Node.js 18+, npm
- Java 17+, Maven 3.8+
- kubectl, Azure CLI
- Git

### 1. 로컬 개발 환경 구축

```bash
# 1. 저장소 클론
git clone <repository-url>
cd mini-nbss

# 2. 인프라 컨테이너 실행
cd docker/mysql && docker-compose up -d
cd ../postgres && docker-compose up -d
cd ../kafka && docker-compose up -d
cd ../redis && docker-compose up -d
cd ../keycloak && docker-compose up -d

# 3. 데이터 준비
# Customer 데이터 생성 (PROMPT_11 참조)
# Product 데이터 수집 (PROMPT_12 참조)

# 4. 백엔드 서비스 실행
cd backend-customer && mvn spring-boot:run
cd ../backend-product && mvn spring-boot:run
cd ../backend-order && mvn spring-boot:run
cd ../backend-contract && mvn spring-boot:run
cd ../apigw && mvn spring-boot:run

# 5. 프론트엔드 실행
cd frontend
npm install
npm run dev
```

### 2. Azure AKS 배포

```bash
# 1. 인프라 배포
cd gitops/mysql && ./deploy-to-aks.sh
cd ../postgresql && ./deploy-to-aks.sh
cd ../redis && ./deploy-to-aks.sh
cd ../kafka && ./deploy-to-aks.sh

# 2. 애플리케이션 빌드 및 배포
cd ../../backend-customer && ./build-and-push-acr.sh && ./create-acr-secret.sh
cd ../gitops/k8s/backend-customer && ./deploy-to-aks.sh

# 3. 다른 서비스들도 동일하게 배포
# (product, order, contract, apigw, frontend)
```

## 📊 서비스 포트 및 접근 정보

| 서비스 | 로컬 포트 | AKS 포트 | 접근 경로 |
|--------|-----------|----------|-----------|
| MySQL | 3306 | - | `mysql.mini-nbss-mysql.svc.cluster.local:3306` |
| PostgreSQL | 5432 | - | `postgresql.mini-nbss-postgresql.svc.cluster.local:5432` |
| Redis | 6379 | - | `redis-master.mini-nbss-redis.svc.cluster.local:6379` |
| Kafka | 29092 | - | `kafka.mini-nbss-kafka.svc.cluster.local:9092` |
| Keycloak | 8090 | - | `keycloak.mini-nbss-keycloak.svc.cluster.local:8080` |
| Customer | 8081 | 8080 | `/customer/**` |
| Product | 8082 | 8080 | `/product/**` |
| Order | 8083 | 8080 | `/order/**` |
| Contract | 8084 | 8080 | `/contract/**` |
| API Gateway | 8080 | 8080 | `apigw.mini-nbss.svc.cluster.local:8080` |
| Frontend | 3000 | 80 | `mini-nbss.20.249.154.255.nip.io` |

## 🔧 주요 기술적 해결 사항

### 1. 플랫폼 호환성
- **문제**: Apple Silicon Mac에서 빌드한 ARM64 이미지가 AKS AMD64 노드에서 실행 실패
- **해결**: `docker build --platform linux/amd64` 강제 지정

### 2. Maven SSL 인증서
- **문제**: Docker 내에서 Maven 의존성 다운로드 중 SSL 인증서 오류
- **해결**: 로컬 Maven 빌드 후 JAR 파일을 Docker로 복사하는 방식

### 3. npm 의존성 문제
- **문제**: "vite: not found" 오류, SSL 인증서 문제
- **해결**: npm 설정 최적화 및 의존성 재설치
```dockerfile
RUN npm config set strict-ssl false && \
    npm config set registry https://registry.npmjs.org/ && \
    rm -rf node_modules package-lock.json && \
    npm install
```

### 4. 크로스 네임스페이스 통신
- **문제**: Kubernetes 네임스페이스 간 서비스 디스커버리 실패
- **해결**: 전체 FQDN 사용 (`service.namespace.svc.cluster.local`)

### 5. 헬스 체크 최적화
- **문제**: 외부 의존성으로 인한 헬스 체크 실패
- **해결**: liveness/readiness 프로브 분리 및 초기 지연 시간 설정

## 📈 모니터링 및 운영

### 헬스 체크 엔드포인트
```bash
# 로컬 환경
curl http://localhost:8081/customer/actuator/health
curl http://localhost:8082/product/actuator/health
curl http://localhost:8083/order/actuator/health
curl http://localhost:8084/contract/actuator/health
curl http://localhost:8080/actuator/health

# AKS 환경 (포트 포워딩 후)
kubectl port-forward -n mini-nbss svc/backend-customer 8080:8080
curl http://localhost:8080/customer/actuator/health
```

### Swagger 문서
```bash
# 로컬 환경
http://localhost:8081/customer/swagger-ui.html
http://localhost:8082/product/swagger-ui.html
http://localhost:8083/order/swagger-ui.html
http://localhost:8084/contract/swagger-ui.html
```

### Kafka 모니터링
```bash
# 토픽 확인
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-topics.sh --bootstrap-server localhost:9092 --list

# 메시지 확인
kubectl exec -n mini-nbss-kafka kafka-controller-0 -- kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 --topic mininbss-orders-topic --from-beginning
```

## 🎓 학습 포인트

### 1. 마이크로서비스 아키텍처
- 서비스 분리 및 독립적 배포
- API Gateway를 통한 통합 진입점
- 서비스 간 통신 (동기/비동기)

### 2. 이벤트 기반 아키텍처
- Kafka를 통한 비동기 메시징
- Producer/Consumer 패턴
- 이벤트 소싱 및 CQRS 개념

### 3. 컨테이너 오케스트레이션
- Docker 멀티스테이지 빌드
- Kubernetes 배포 전략
- 헬스 체크 및 리소스 관리

### 4. CI/CD 파이프라인
- GitOps 방법론
- Azure Container Registry 연동
- 자동화된 배포 스크립트

### 5. 보안 및 인증
- OAuth2/JWT 기반 인증
- Keycloak 통합
- 마이크로서비스 보안 설계

## 🚫 제약사항 및 주의사항

### 개발 제약사항
- 교육용 목적으로 Happy Path만 구현
- 예외 처리 최소화
- 모든 API는 POST 방식만 사용

### 리소스 제약사항
- 교육용 최소 리소스 설정
- 단일 Pod 배포 (고가용성 미고려)
- 기본 스토리지 클래스 사용

### 보안 제약사항
- 기본적으로 인증 비활성화 (`auth.enabled=false`)
- 개발 환경 설정 우선
- SSL/TLS 설정 생략

## 📚 참고 자료

### 공식 문서
- [Spring Boot Reference](https://docs.spring.io/spring-boot/docs/current/reference/html/)
- [Vue.js Guide](https://vuejs.org/guide/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Azure AKS Documentation](https://docs.microsoft.com/en-us/azure/aks/)

### 추가 학습 자료
- [마이크로서비스 패턴](https://microservices.io/patterns/)
- [12-Factor App](https://12factor.net/)
- [GitOps 가이드](https://www.gitops.tech/)

## 🤝 기여 방법

1. 이슈 등록 및 토론
2. 포크 후 기능 브랜치 생성
3. 변경사항 커밋 및 푸시
4. Pull Request 생성

## 📄 라이선스

이 프로젝트는 교육 목적으로 제공되며, MIT 라이선스 하에 배포됩니다.

---
# Cursor 기반 바이브 코딩 활용 방법
🎯 목적
Cursor를 활용하여 효율적으로 개발 및 실험을 수행하기 위해, 프롬프트 작성 → 실행 → 피드백 → 개선의 반복 사이클을 정립한다.

🔄 방법론 개요
프롬프트 초안 작성
아이디어, 기능 요구사항, 목적을 기반으로 대략적인 프롬프트 초안을 작성한다.
프롬프트는 완벽할 필요가 없으며, 방향성을 제시하는 수준이면 충분하다.
ChatGPT로 보완
초안 프롬프트를 ChatGPT에 전달하여 구조·표현·세부화를 보완받는다.
누락된 요소, 더 명확한 표현, 실행 가능한 형태로 개선한다.
Cursor 실행 및 피드백
Cursor에서 보완된 프롬프트를 실행한다.
생성된 결과물에 대해 실행 테스트 → 피드백 작성 → 추가 질문 과정을 반복한다.
이 과정에서 Cursor의 장점(코드 실행/편집 통합)을 활용한다.
프롬프트 업데이트
최종 목적 달성 시, Cursor에서 주고받은 피드백/교훈/실험 결과를 정리하여 프롬프트에 반영한다.
ChatGPT에 “이 피드백을 토대로 프롬프트 업데이트”를 요청하여 재사용 가능한 개선된 프롬프트를 완성한다.

📈 장점
점진적 완성: 한 번에 완벽한 프롬프트를 만들 필요 없이, 피드백을 반영하며 개선 가능.
협업적 접근: ChatGPT를 보조 설계자, Cursor를 실행 환경으로 활용하여 역할 분리.
재사용성 확보: 개선된 프롬프트를 지속적으로 업데이트하여, 같은 유형의 작업에 빠르게 재활용 가능.
애자일 방식 유사: 빠른 반복 사이클을 통해 목적 달성 속도와 품질을 함께 높임.

📌 활용 팁
로그 기록: 피드백과 개선 사항을 간단히 기록해두면 프롬프트 자산으로 축적 가능.
실패 허용: 처음 실행에서 결과가 맞지 않아도 정상적인 과정으로 받아들이고, 개선에 초점.
범위 축소: 너무 큰 요구사항보다는 작은 단위로 쪼개서 반복하는 것이 효율적.ß

*이 교육 가이드는 Cursor AI를 활용하여 실제 프로덕션 환경에서 발생할 수 있는 다양한 문제들을 해결하면서 마이크로서비스 아키텍처를 학습할 수 있도록 구성되었습니다.*

# API Gateway GitOps CI/CD 파이프라인

## 📋 개요

**역할**: 시니어 Spring Boot 엔지니어 & 코드 생성기  
**목표**: GitOps 방법론을 사용하여 API Gateway 마이크로서비스를 Azure AKS에 배포  
**대상**: 교육용 리소스 제약이 있는 프로덕션 준비 CI/CD 파이프라인

---

## 🎯 프로젝트 범위

### 주요 목표
- [ ] Azure AKS에 대한 GitOps 기반 배포
- [ ] 완전한 CI/CD 파이프라인 (ACR + AKS)
- [ ] 프로덕션 준비 컨테이너 오케스트레이션
- [ ] 교육용 최소 리소스 구성 (1 Pod)
- [ ] 완전한 운영 기능

### 서비스 구성
- **서비스 이름**: `apigw`
- **포트**: `8080`
- **네임스페이스**: `mini-nbss`
- **복제본**: 1 (교육 목적)
- **역할**: API Gateway 및 라우팅 허브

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
#### Backend 마이크로서비스
- **Customer 서비스**: `backend-customer.mini-nbss.svc.cluster.local:8080`
- **Product 서비스**: `backend-product.mini-nbss.svc.cluster.local:8080`
- **Order 서비스**: `backend-order.mini-nbss.svc.cluster.local:8080`
- **Contract 서비스**: `backend-contract.mini-nbss.svc.cluster.local:8080`

#### Keycloak 인증 (선택적)
- **서비스 URL**: `keycloak.mini-nbss-keycloak.svc.cluster.local:8080`
- **Realm**: `mininbss`
- **Client ID**: `apigw`
- **인증 토글**: `auth.enabled` (기본값: false)

### 작업 디렉토리
```
./apigw/                              # 애플리케이션 소스 및 CI/CD 스크립트
./gitops/k8s/apigw/                  # Kubernetes 매니페스트 및 GitOps 스크립트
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

### 4. 크로스 네임스페이스 서비스 디스커버리 🗄️
**문제**: 네임스페이스 간 서비스 디스커버리 실패

**해결책**: 전체 FQDN 사용
```yaml
spring:
  cloud:
    gateway:
      routes:
        - id: customer-route
          uri: http://backend-customer.mini-nbss.svc.cluster.local:8080
          predicates:
            - Path=/customer/**
```

### 5. 헬스 체크 최적화 🏥
**문제**: Gateway 시작 시간 및 라우트 초기화 지연

**해결책**: 분리된 liveness/readiness 프로브
```yaml
livenessProbe:
  httpGet:
    path: /actuator/health/liveness
    initialDelaySeconds: 60
readinessProbe:
  httpGet:
    path: /actuator/health/readiness
    initialDelaySeconds: 30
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

### 7. Spring Cloud Gateway 호환성 문제 🌐
**문제**: Spring Boot 3.3.0과 Spring Cloud 2023.0.0 호환성 검사 실패

**해결책**: 호환성 검증 비활성화
```yaml
spring:
  cloud:
    compatibility-verifier:
      enabled: false
```

### 8. WebFlux 보안 설정 문제 🔐
**문제**: 전통적인 Spring Security가 아닌 WebFlux Security 필요

**해결책**: ReactiveSecurityWebFilterChain 사용
```java
@EnableWebFluxSecurity
public class SecurityConfig {
    @Bean
    public SecurityWebFilterChain springSecurityFilterChain(ServerHttpSecurity http) {
        // WebFlux 보안 설정
    }
}
```

---

## 📁 파일 구조 및 결과물

### Kubernetes 매니페스트 (`./gitops/k8s/apigw/`)
| 파일 | 목적 | 주요 기능 |
|------|---------|--------------|
| `namespace.yaml` | 네임스페이스 정의 | mini-nbss 네임스페이스 |
| `serviceaccount.yaml` | 서비스 계정 | Pod 보안 컨텍스트 |
| `configmap.yaml` | 애플리케이션 설정 | Gateway 라우팅, 인증 설정 |
| `deployment.yaml` | 메인 배포 | Gateway 전용 헬스 프로브 |
| `service.yaml` | ClusterIP 서비스 | 내부 통신 및 라우팅 |
| `ingress.yaml` | 외부 접근 | 외부 트래픽 진입점 (선택적) |
| `kustomization.yaml` | Kustomize 설정 | 리소스 관리 |
| `README.md` | 운영 가이드 | 완전한 문서화 |

### CI/CD 스크립트 (`./apigw/`)
| 파일 | 목적 | 주요 기능 |
|------|---------|--------------|
| `Dockerfile` | 컨테이너 이미지 | JDK 17, JAR 복사 접근법 |
| `azure-pipelines.yml` | Azure DevOps 파이프라인 | 다단계 CI/CD |
| `build-and-push-acr.sh` | ACR 빌드/푸시 | linux/amd64 플랫폼 |
| `create-acr-secret.sh` | ACR 인증 | 시크릿 관리 |
| `deploy-to-aks.sh` | AKS 배포 | 완전한 배포 |
| `undeploy-from-aks.sh` | 정리 | 리소스 제거 |

### GitOps 스크립트 (`./gitops/k8s/apigw/`)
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
    memory: "256Mi"
    cpu: "250m"
  limits:
    memory: "512Mi"
    cpu: "500m"
```

### 헬스 체크 구성
```yaml
livenessProbe:
  httpGet:
    path: /actuator/health/liveness
    port: 8080
  initialDelaySeconds: 60
  periodSeconds: 30
  timeoutSeconds: 10
  failureThreshold: 3

readinessProbe:
  httpGet:
    path: /actuator/health/readiness
    port: 8080
  initialDelaySeconds: 30
  periodSeconds: 10
  timeoutSeconds: 5
  failureThreshold: 3
```

### Gateway 라우팅 구성
```yaml
spring:
  cloud:
    gateway:
      routes:
        - id: customer-route
          uri: http://backend-customer.mini-nbss.svc.cluster.local:8080
          predicates:
            - Path=/customer/**
        - id: product-route
          uri: http://backend-product.mini-nbss.svc.cluster.local:8080
          predicates:
            - Path=/product/**
        - id: order-route
          uri: http://backend-order.mini-nbss.svc.cluster.local:8080
          predicates:
            - Path=/order/**
        - id: contract-route
          uri: http://backend-contract.mini-nbss.svc.cluster.local:8080
          predicates:
            - Path=/contract/**
```

---

## 🚀 배포 워크플로우

### 빠른 시작 명령어
```bash
# 1. ACR에 빌드 및 푸시
cd apigw
./build-and-push-acr.sh

# 2. ACR 시크릿 생성
./create-acr-secret.sh

# 3. AKS에 배포
cd ../gitops/k8s/apigw
./deploy-to-aks.sh
```

### 상세 실행 단계
1. **Maven 빌드**: `mvn clean package -DskipTests` (로컬 실행)
2. **Docker 빌드**: `--platform linux/amd64` (AKS 호환성을 위해 필수)
3. **ACR 푸시**: Azure Container Registry에 이미지 업로드
4. **시크릿 생성**: ACR 액세스 자격 증명
5. **매니페스트 적용**: `kubectl apply -k .`
6. **배포 검증**: 헬스 체크 및 라우팅 검증

---

## ✅ 검증 체크리스트

### 배포 검증
- [ ] Pod 상태: `1/1 Running`
- [ ] Liveness 프로브: `/actuator/health/liveness`가 200 반환
- [ ] Readiness 프로브: `/actuator/health/readiness`가 200 반환
- [ ] Gateway 라우팅: 모든 4개 라우트 정상 로드
- [ ] Docker 이미지: ACR 푸시 성공
- [ ] 이미지 풀 시크릿: `ImagePullBackOff` 오류 없음
- [ ] 서비스 접근성: 내부 클러스터 통신
- [ ] 라우팅 테스트: 각 백엔드 서비스로 트래픽 전달 확인

### Gateway 라우팅 검증
- [ ] Customer 라우팅: `/customer/**` → backend-customer
- [ ] Product 라우팅: `/product/**` → backend-product  
- [ ] Order 라우팅: `/order/**` → backend-order
- [ ] Contract 라우팅: `/contract/**` → backend-contract

### 헬스 엔드포인트
- **Liveness**: `http://apigw.mini-nbss.svc.cluster.local:8080/actuator/health/liveness`
- **Readiness**: `http://apigw.mini-nbss.svc.cluster.local:8080/actuator/health/readiness`
- **Health**: `http://apigw.mini-nbss.svc.cluster.local:8080/actuator/health`
- **Gateway Routes**: `http://apigw.mini-nbss.svc.cluster.local:8080/actuator/gateway/routes`

### 인증 검증 (auth.enabled=true 시)
- [ ] Keycloak JWT 토큰 검증
- [ ] 보호된 엔드포인트 접근 제어
- [ ] 공개 엔드포인트 (/actuator, /swagger-ui) 접근 가능

---

## 🚫 제약사항 및 요구사항

### 개발 제약사항
- ❌ **Java 코드 수정 금지** (설정 파일만)
- ❌ **외부 디렉토리 작업 금지**
- ✅ **네이밍 규칙**: mini-nbss 서비스 표준과 일치해야 함

### 기술 요구사항
- ✅ **Docker 플랫폼**: `linux/amd64` 빌드 필수
- ✅ **Maven 접근법**: 로컬 빌드 + JAR 복사 (SSL 문제 해결)
- ✅ **서비스 디스커버리**: 크로스 네임스페이스 FQDN 사용
- ✅ **헬스 프로브**: Gateway 전용 liveness/readiness 구성
- ✅ **WebFlux Security**: ReactiveSecurityWebFilterChain 사용

---

## 🎯 성공 기준

### 주요 목표
✅ **완전 자동화된 GitOps CI/CD 파이프라인**  
✅ **프로덕션 수준 컨테이너 오케스트레이션**  
✅ **교육용 최소 리소스 구현**  
✅ **실제 프로덕션 문제 해결 경험**  
✅ **완전한 API Gateway 배포 및 운영**

### 품질 메트릭
- **배포 시간**: < 5분
- **리소스 효율성**: 최소 교육용 공간
- **신뢰성**: 99.9% 가동 시간 목표
- **보안**: 비루트 사용자, 시크릿 관리
- **관찰 가능성**: 포괄적인 헬스 모니터링
- **라우팅 성능**: < 50ms 추가 지연시간

---

## 📚 추가 리소스

### 문제 해결 가이드
- Pod 로그 확인: `kubectl logs -n mini-nbss -l app=apigw -f`
- 테스트용 포트 포워딩: `kubectl port-forward -n mini-nbss svc/apigw 8080:8080`
- 리소스 모니터링: `kubectl top pods -n mini-nbss -l app=apigw`
- Gateway 라우트 확인: `curl http://localhost:8080/actuator/gateway/routes`

### 유용한 명령어
```bash
# 배포 상태 확인
kubectl get deployment apigw -n mini-nbss

# Pod 상태 확인
kubectl get pods -n mini-nbss -l app=apigw

# 서비스 확인
kubectl get service apigw -n mini-nbss

# 배포 설명
kubectl describe deployment apigw -n mini-nbss

# Gateway 라우트 확인
kubectl port-forward -n mini-nbss svc/apigw 8080:8080
curl http://localhost:8080/actuator/gateway/routes
```

### 라우팅 테스트
```bash
# Customer 서비스 테스트
curl http://localhost:8080/customer/actuator/health

# Product 서비스 테스트  
curl http://localhost:8080/product/actuator/health

# Order 서비스 테스트
curl http://localhost:8080/order/actuator/health

# Contract 서비스 테스트
curl http://localhost:8080/contract/actuator/health
```

---

*이 문서는 일반적인 프로덕션 문제와 교육용 리소스 제약에 대한 해결책과 함께 Azure AKS에서 GitOps 방법론을 사용하여 API Gateway 마이크로서비스를 배포하는 포괄적인 가이드 역할을 합니다.*

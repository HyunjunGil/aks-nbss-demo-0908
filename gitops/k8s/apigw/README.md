# API Gateway Kubernetes Deployment

## 📋 개요

이 디렉토리는 Mini NBSS API Gateway 마이크로서비스를 Azure AKS에 배포하기 위한 Kubernetes 매니페스트를 포함합니다.

## 🏗️ 아키텍처

### 서비스 구성
- **서비스 이름**: `apigw`
- **네임스페이스**: `mini-nbss`
- **포트**: `8080`
- **복제본**: 1 (교육 목적)
- **역할**: API Gateway 및 라우팅 허브

### Gateway 라우팅
| 경로 | 대상 서비스 | 설명 |
|------|-------------|------|
| `/customer/**` | `backend-customer.mini-nbss.svc.cluster.local:8080` | Customer 서비스 |
| `/product/**` | `backend-product.mini-nbss.svc.cluster.local:8080` | Product 서비스 |
| `/order/**` | `backend-order.mini-nbss.svc.cluster.local:8080` | Order 서비스 |
| `/contract/**` | `backend-contract.mini-nbss.svc.cluster.local:8080` | Contract 서비스 |

## 📁 파일 구조

| 파일 | 목적 | 주요 기능 |
|------|------|-----------|
| `namespace.yaml` | 네임스페이스 정의 | mini-nbss 네임스페이스 생성 |
| `serviceaccount.yaml` | 서비스 계정 | Pod 보안 컨텍스트 |
| `configmap.yaml` | 애플리케이션 설정 | Gateway 라우팅, 인증 설정 |
| `deployment.yaml` | 메인 배포 | Gateway 전용 헬스 프로브 |
| `service.yaml` | ClusterIP 서비스 | 내부 통신 및 라우팅 |
| `ingress.yaml` | 외부 접근 | 외부 트래픽 진입점 (선택적) |
| `kustomization.yaml` | Kustomize 설정 | 리소스 관리 |

## 🚀 배포 방법

### 1. Kustomize를 사용한 배포 (권장)
```bash
# 현재 디렉토리에서 실행
kubectl apply -k .

# 또는 특정 경로에서
kubectl apply -k ./gitops/k8s/apigw/
```

### 2. 개별 파일 배포
```bash
kubectl apply -f namespace.yaml
kubectl apply -f serviceaccount.yaml
kubectl apply -f configmap.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml
```

### 3. GitOps 스크립트 사용
```bash
./deploy-to-aks.sh
```

## ⚙️ 구성 사양

### 리소스 제한
```yaml
resources:
  requests:
    memory: "256Mi"
    cpu: "250m"
  limits:
    memory: "512Mi"
    cpu: "500m"
```

### 헬스 체크
- **Liveness Probe**: `/actuator/health/liveness` (60초 초기 지연)
- **Readiness Probe**: `/actuator/health/readiness` (30초 초기 지연)
- **Startup Probe**: `/actuator/health/liveness` (3분 최대 대기)

### 보안 설정
- 비루트 사용자 실행 (UID: 1001)
- 읽기 전용 루트 파일시스템 비활성화 (Spring Boot 임시 파일 필요)
- 모든 권한 삭제
- 권한 상승 비허용

## ✅ 배포 검증

### 1. Pod 상태 확인
```bash
kubectl get pods -n mini-nbss -l app=apigw
```

### 2. 서비스 상태 확인
```bash
kubectl get service apigw -n mini-nbss
```

### 3. 헬스 체크
```bash
# 포트 포워딩
kubectl port-forward -n mini-nbss svc/apigw 8080:8080

# 헬스 체크
curl http://localhost:8080/actuator/health
curl http://localhost:8080/actuator/health/liveness
curl http://localhost:8080/actuator/health/readiness
```

### 4. Gateway 라우트 확인
```bash
curl http://localhost:8080/actuator/gateway/routes
```

### 5. 라우팅 테스트
```bash
# 각 백엔드 서비스 테스트
curl http://localhost:8080/customer/actuator/health
curl http://localhost:8080/product/actuator/health
curl http://localhost:8080/order/actuator/health
curl http://localhost:8080/contract/actuator/health
```

## 🔧 문제 해결

### Pod 시작 실패
```bash
# Pod 로그 확인
kubectl logs -n mini-nbss -l app=apigw -f

# Pod 상세 정보
kubectl describe pod -n mini-nbss -l app=apigw
```

### 이미지 풀 실패
```bash
# ACR 시크릿 확인
kubectl get secret acr-secret -n mini-nbss

# 시크릿 재생성 (apigw 디렉토리에서)
cd ../../../apigw
./create-acr-secret.sh
```

### 라우팅 문제
```bash
# Gateway 라우트 상태 확인
kubectl port-forward -n mini-nbss svc/apigw 8080:8080
curl http://localhost:8080/actuator/gateway/routes

# 백엔드 서비스 상태 확인
kubectl get pods -n mini-nbss
kubectl get services -n mini-nbss
```

### 헬스 프로브 실패
```bash
# 헬스 엔드포인트 직접 테스트
kubectl exec -n mini-nbss -it deployment/apigw -- curl localhost:8080/actuator/health
```

## 📊 모니터링

### 메트릭 수집
- **Prometheus 스크래핑**: `/actuator/prometheus`
- **헬스 메트릭**: `/actuator/health`
- **Gateway 메트릭**: `/actuator/gateway/routes`

### 로그 수집
```bash
# 실시간 로그 모니터링
kubectl logs -n mini-nbss -l app=apigw -f

# 로그 검색
kubectl logs -n mini-nbss deployment/apigw --since=1h | grep ERROR
```

## 🔄 업데이트 및 롤백

### 이미지 업데이트
```bash
# 새 이미지로 업데이트
kubectl set image deployment/apigw apigw=acraz01sbox144.azurecr.io/apigw:v1.1.0 -n mini-nbss

# 롤아웃 상태 확인
kubectl rollout status deployment/apigw -n mini-nbss
```

### 롤백
```bash
# 이전 버전으로 롤백
kubectl rollout undo deployment/apigw -n mini-nbss

# 롤아웃 히스토리
kubectl rollout history deployment/apigw -n mini-nbss
```

## 🧹 정리

### 리소스 제거
```bash
# Kustomize로 제거
kubectl delete -k .

# 또는 GitOps 스크립트 사용
./undeploy-from-aks.sh

# 네임스페이스 전체 제거 (주의!)
kubectl delete namespace mini-nbss
```

## 📚 추가 리소스

### 유용한 명령어
```bash
# 리소스 사용량 모니터링
kubectl top pods -n mini-nbss -l app=apigw

# 이벤트 확인
kubectl get events -n mini-nbss --sort-by='.lastTimestamp'

# 설정 확인
kubectl get configmap apigw-config -n mini-nbss -o yaml
```

### 관련 문서
- [Spring Cloud Gateway 문서](https://docs.spring.io/spring-cloud-gateway/docs/current/reference/html/)
- [Kubernetes 배포 가이드](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
- [Kustomize 사용법](https://kustomize.io/)

---

*이 문서는 Azure AKS에서 API Gateway 마이크로서비스를 운영하기 위한 완전한 가이드입니다.*

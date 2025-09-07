# Frontend GitOps Deployment Guide

## 📋 개요

이 디렉토리는 Vue.js Frontend 애플리케이션을 Azure AKS에 배포하기 위한 GitOps 방법론을 구현합니다.

### 주요 구성 요소
- **애플리케이션**: Vue.js 기반 모바일 상품 가입·변경 웹 애플리케이션
- **서버**: Nginx (정적 파일 서빙 + API 프록시)
- **배포 방식**: GitOps (선언적 배포)
- **네임스페이스**: `mini-nbss`
- **복제본**: 1 (교육용)

## 🏗️ 아키텍처

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────────┐
│   External      │    │     Ingress      │    │    Frontend Pod     │
│   Traffic       │───▶│   (nip.io)      │───▶│                     │
│                 │    │                  │    │  ┌─────────────────┐│
└─────────────────┘    └──────────────────┘    │  │  Nginx Server   ││
                                               │  │                 ││
                                               │  │ ┌─────────────┐ ││
                                               │  │ │ Vue.js SPA  │ ││
                                               │  │ │ (Static)    │ ││
                                               │  │ └─────────────┘ ││
                                               │  │                 ││
                                               │  │ API Proxy       ││
                                               │  │      ↓          ││
                                               │  └─────────────────┘│
                                               └─────────────────────┘
                                                         │
                                                         ▼
                                               ┌─────────────────────┐
                                               │   API Gateway       │
                                               │   (apigw service)   │
                                               └─────────────────────┘
```

## 📁 파일 구조

```
./gitops/k8s/frontend/
├── namespace.yaml          # 네임스페이스 정의
├── serviceaccount.yaml     # 서비스 계정
├── configmap.yaml         # Nginx 설정
├── deployment.yaml        # 메인 배포 매니페스트
├── service.yaml          # ClusterIP 서비스
├── ingress.yaml          # 외부 접근 설정
├── kustomization.yaml    # Kustomize 설정
├── deploy-to-aks.sh      # GitOps 배포 스크립트
├── undeploy-from-aks.sh  # 정리 스크립트
└── README.md            # 이 문서
```

## 🚀 빠른 시작

### 전제 조건
1. Azure CLI 로그인 완료
2. kubectl이 AKS 클러스터에 연결됨
3. ACR에 frontend 이미지가 푸시되어 있음

### 배포 명령어
```bash
# 1. 이 디렉토리로 이동
cd gitops/k8s/frontend

# 2. GitOps 배포 실행
./deploy-to-aks.sh
```

### 전체 워크플로우 (처음부터)
```bash
# 1. 이미지 빌드 및 ACR 푸시
cd frontend
./build-and-push-acr.sh

# 2. ACR 시크릿 생성
./create-acr-secret.sh

# 3. GitOps 배포
cd ../gitops/k8s/frontend
./deploy-to-aks.sh
```

## ⚙️ 구성 설정

### 리소스 제한 (교육용)
```yaml
resources:
  requests:
    memory: "128Mi"
    cpu: "100m"
  limits:
    memory: "256Mi"
    cpu: "200m"
```

### 헬스 체크
- **Liveness Probe**: `/health` (30초 간격)
- **Readiness Probe**: `/health` (10초 간격)
- **초기 지연**: Liveness 30초, Readiness 10초

### Nginx 설정 주요 기능
1. **SPA 라우팅**: `try_files $uri $uri/ /index.html`
2. **API 프록시**: `/api/*` → API Gateway
3. **정적 자산 캐싱**: 1년 만료
4. **CORS 처리**: 프리플라이트 요청 지원
5. **보안 헤더**: XSS, Frame Options 등

## 🔧 문제 해결

### 일반적인 문제들

#### 1. ImagePullBackOff 오류
```bash
# ACR 시크릿 확인
kubectl get secret acr-secret -n mini-nbss
kubectl describe secret acr-secret -n mini-nbss

# 시크릿 재생성
cd ../../../frontend
./create-acr-secret.sh
```

#### 2. Pod가 Ready 상태가 되지 않음
```bash
# Pod 로그 확인
kubectl logs -l app=frontend -n mini-nbss -f

# Pod 상세 정보
kubectl describe pod -l app=frontend -n mini-nbss

# 헬스 체크 테스트
POD_NAME=$(kubectl get pods -l app=frontend -n mini-nbss -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n mini-nbss $POD_NAME -- curl -f http://localhost/health
```

#### 3. 외부 접근 불가
```bash
# Ingress 상태 확인
kubectl get ingress frontend -n mini-nbss
kubectl describe ingress frontend -n mini-nbss

# 서비스 엔드포인트 확인
kubectl get endpoints frontend -n mini-nbss

# 포트 포워딩으로 직접 테스트
kubectl port-forward -n mini-nbss svc/frontend 8080:80
curl http://localhost:8080/health
```

#### 4. API 호출 실패
```bash
# API Gateway 서비스 확인
kubectl get service apigw -n mini-nbss

# Nginx 설정 확인
kubectl exec -n mini-nbss $POD_NAME -- nginx -t

# API 프록시 테스트
kubectl exec -n mini-nbss $POD_NAME -- curl -f http://apigw.mini-nbss.svc.cluster.local:8080/actuator/health
```

### 디버깅 명령어

```bash
# 전체 리소스 상태
kubectl get all -l app=frontend -n mini-nbss

# 이벤트 확인
kubectl get events -n mini-nbss --sort-by='.lastTimestamp'

# 리소스 사용량
kubectl top pods -l app=frontend -n mini-nbss

# 네트워크 정책 확인
kubectl get networkpolicies -n mini-nbss

# ConfigMap 내용 확인
kubectl get configmap frontend-config -n mini-nbss -o yaml
```

## ✅ 검증 체크리스트

### 배포 후 확인사항
- [ ] Pod 상태: `1/1 Running`
- [ ] Service 엔드포인트: 정상 연결
- [ ] Ingress: 외부 도메인 접근 가능
- [ ] 헬스 체크: `/health` 200 응답
- [ ] 정적 파일: CSS/JS 로딩 정상
- [ ] API 프록시: `/api/*` 요청 정상 라우팅
- [ ] SPA 라우팅: 직접 URL 접근 정상

### 기능 테스트
```bash
# 헬스 체크
curl http://mini-nbss.20.249.154.255.nip.io/health

# 메인 페이지
curl -I http://mini-nbss.20.249.154.255.nip.io/

# API 프록시 테스트
curl http://mini-nbss.20.249.154.255.nip.io/api/customer/actuator/health
curl http://mini-nbss.20.249.154.255.nip.io/api/product/actuator/health
```

### 브라우저 테스트
1. 메인 애플리케이션: http://mini-nbss.20.249.154.255.nip.io/
2. 모바일 페이지: http://mini-nbss.20.249.154.255.nip.io/mobile
3. 개발자 도구 네트워크 탭에서 API 호출 확인

## 📊 모니터링

### 주요 메트릭
- **응답 시간**: < 100ms (정적 파일)
- **가용성**: 99.9% 목표
- **리소스 사용률**: CPU < 80%, Memory < 80%

### 로그 수집
```bash
# 애플리케이션 로그
kubectl logs -l app=frontend -n mini-nbss -f

# Nginx 액세스 로그
kubectl exec -n mini-nbss $POD_NAME -- tail -f /var/log/nginx/access.log

# Nginx 에러 로그
kubectl exec -n mini-nbss $POD_NAME -- tail -f /var/log/nginx/error.log
```

## 🔄 업데이트 프로세스

### 새 버전 배포
1. 새 이미지를 ACR에 푸시
2. `kustomization.yaml`에서 이미지 태그 업데이트
3. `kubectl apply -k .` 실행
4. 롤아웃 상태 확인: `kubectl rollout status deployment/frontend -n mini-nbss`

### 롤백
```bash
# 이전 버전으로 롤백
kubectl rollout undo deployment/frontend -n mini-nbss

# 특정 리비전으로 롤백
kubectl rollout undo deployment/frontend -n mini-nbss --to-revision=2

# 롤아웃 히스토리 확인
kubectl rollout history deployment/frontend -n mini-nbss
```

## 🚫 정리

### 애플리케이션 제거
```bash
./undeploy-from-aks.sh
```

### 수동 정리
```bash
# 리소스 제거
kubectl delete -k .

# 또는 개별 제거
kubectl delete ingress frontend -n mini-nbss
kubectl delete service frontend -n mini-nbss
kubectl delete deployment frontend -n mini-nbss
kubectl delete configmap frontend-config -n mini-nbss
kubectl delete serviceaccount frontend -n mini-nbss
```

## 📚 참고 자료

### 관련 문서
- [PROMPT_46_gitops_frontend.md](../../../PROMPT_46_gitops_frontend.md): 상세 구현 가이드
- [Vue.js 공식 문서](https://vuejs.org/)
- [Nginx 설정 가이드](https://nginx.org/en/docs/)
- [Kubernetes 공식 문서](https://kubernetes.io/docs/)

### 유용한 링크
- Azure AKS 대시보드
- Azure Container Registry 콘솔
- Kubernetes 대시보드 (kubectl proxy)

---

*이 문서는 mini-nbss Frontend 애플리케이션의 GitOps 배포를 위한 완전한 운영 가이드입니다.*

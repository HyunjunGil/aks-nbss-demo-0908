# Frontend GitOps CI/CD 파이프라인

## 📋 개요

**역할**: 시니어 프론트엔드 엔지니어 & 코드 생성기  
**목표**: GitOps 방법론을 사용하여 Vue.js Frontend 애플리케이션을 Azure AKS에 배포  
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
- **서비스 이름**: `frontend`
- **포트**: `80`
- **네임스페이스**: `mini-nbss`
- **복제본**: 1 (교육 목적)
- **역할**: Vue.js 기반 모바일 상품 가입·변경 웹 애플리케이션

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
#### API Gateway 연동
- **API Gateway**: `apigw.mini-nbss.svc.cluster.local:8080`
- **외부 접근**: `mini-nbss.20.249.154.255.nip.io` (Ingress 호스트)

#### Backend 마이크로서비스 (API Gateway 경유)
- **Customer API**: `/customer/**` → backend-customer
- **Product API**: `/product/**` → backend-product
- **Order API**: `/order/**` → backend-order
- **Contract API**: `/contract/**` → backend-contract

### 작업 디렉토리
```
./frontend/                              # Vue.js 애플리케이션 소스
./gitops/k8s/frontend/                  # Kubernetes 매니페스트 및 GitOps 스크립트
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

### 2. Nginx 기반 정적 파일 서빙 🌐
**문제**: Vue.js SPA의 효율적인 정적 파일 서빙 및 라우팅

**해결책**: Multi-stage Docker 빌드 + Nginx + SSL/의존성 문제 해결
```dockerfile
# Stage 1: Build Vue.js application
FROM node:18-alpine AS builder

# Set working directory
WORKDIR /app

# Copy package files first for better layer caching
COPY package.json package-lock.json ./

# Configure npm and install dependencies
RUN npm config set strict-ssl false && \
    npm config set registry https://registry.npmjs.org/ && \
    npm config set fetch-retry-mintimeout 20000 && \
    npm config set fetch-retry-maxtimeout 120000 && \
    rm -rf node_modules package-lock.json && \
    npm install

# Copy source code (this layer changes more frequently)  
COPY . .

# Build the application with optimizations
ENV NODE_OPTIONS="--max-old-space-size=1024"
ENV NODE_ENV=production
RUN npm run build

# Stage 2: Serve with Nginx
FROM nginx:alpine
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/nginx.conf
EXPOSE 80
```

### 3. SPA 라우팅 문제 🛣️
**문제**: Vue Router의 history 모드에서 직접 URL 접근 시 404 오류

**해결책**: Nginx fallback 설정
```nginx
location / {
    try_files $uri $uri/ /index.html;
}
```

### 4. API Gateway 프록시 설정 🔄
**문제**: 개발 환경과 프로덕션 환경의 API 엔드포인트 차이

**해결책**: 환경별 API 기본 URL 설정
```typescript
const API_BASE_URL = process.env.NODE_ENV === 'production' 
  ? '/api' 
  : 'http://localhost:8080';
```

### 5. CORS 및 API 통신 문제 🌐
**문제**: 브라우저에서 API Gateway로의 CORS 요청 실패

**해결책**: Nginx 리버스 프록시 설정
```nginx
location /api/ {
    proxy_pass http://apigw.mini-nbss.svc.cluster.local:8080/;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
}
```

### 6. 정적 자산 캐싱 최적화 📦
**문제**: 정적 자산의 효율적인 캐싱 전략

**해결책**: Nginx 캐시 헤더 설정
```nginx
location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
    expires 1y;
    add_header Cache-Control "public, immutable";
}
```

### 7. 헬스 체크 최적화 🏥
**문제**: Frontend 애플리케이션의 헬스 체크 엔드포인트

**해결책**: Nginx 헬스 체크 엔드포인트
```nginx
location /health {
    access_log off;
    return 200 "healthy\n";
    add_header Content-Type text/plain;
}
```

### 8. npm 의존성 및 SSL 인증서 문제 🔒
**문제**: Docker 빌드 중 "vite: not found" 오류 및 SSL 인증서 문제

**원인**:
- SSL 인증서 검증 실패로 인한 npm 패키지 다운로드 실패
- ARM64 아키텍처에서 Rollup 네이티브 바이너리 의존성 누락
- package-lock.json과 실제 설치된 의존성 간 불일치

**해결책**: npm 설정 최적화 및 의존성 재설치
```dockerfile
# Configure npm and install dependencies
RUN npm config set strict-ssl false && \
    npm config set registry https://registry.npmjs.org/ && \
    npm config set fetch-retry-mintimeout 20000 && \
    npm config set fetch-retry-maxtimeout 120000 && \
    rm -rf node_modules package-lock.json && \
    npm install
```

**핵심 해결 포인트**:
- `strict-ssl false`: SSL 인증서 검증 비활성화
- `fetch-retry-*`: 네트워크 재시도 설정 증가  
- `rm -rf node_modules package-lock.json`: 기존 의존성 완전 제거
- `npm install` (not `npm ci`): 의존성 재해결 허용

---

## 📁 파일 구조 및 결과물

### Kubernetes 매니페스트 (`./gitops/k8s/frontend/`)
| 파일 | 목적 | 주요 기능 |
|------|---------|--------------|
| `namespace.yaml` | 네임스페이스 정의 | mini-nbss 네임스페이스 |
| `serviceaccount.yaml` | 서비스 계정 | Pod 보안 컨텍스트 |
| `configmap.yaml` | Nginx 설정 | 리버스 프록시, 캐싱 설정 |
| `deployment.yaml` | 메인 배포 | Nginx + Vue.js 정적 파일 |
| `service.yaml` | ClusterIP 서비스 | 내부 통신 |
| `ingress.yaml` | 외부 접근 | 외부 트래픽 진입점 |
| `kustomization.yaml` | Kustomize 설정 | 리소스 관리 |
| `README.md` | 운영 가이드 | 완전한 문서화 |

### CI/CD 스크립트 (`./frontend/`)
| 파일 | 목적 | 주요 기능 |
|------|---------|--------------|
| `Dockerfile` | 컨테이너 이미지 | Multi-stage build, Nginx |
| `nginx.conf` | Nginx 설정 | SPA 라우팅, API 프록시 |
| `azure-pipelines.yml` | Azure DevOps 파이프라인 | 다단계 CI/CD |
| `build-and-push-acr.sh` | ACR 빌드/푸시 | linux/amd64 플랫폼 |
| `create-acr-secret.sh` | ACR 인증 | 시크릿 관리 |
| `deploy-to-aks.sh` | AKS 배포 | 완전한 배포 |
| `undeploy-from-aks.sh` | 정리 | 리소스 제거 |

### GitOps 스크립트 (`./gitops/k8s/frontend/`)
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
    memory: "128Mi"
    cpu: "100m"
  limits:
    memory: "256Mi"
    cpu: "200m"
```

### 헬스 체크 구성
```yaml
livenessProbe:
  httpGet:
    path: /health
    port: 80
  initialDelaySeconds: 30
  periodSeconds: 30
  timeoutSeconds: 5
  failureThreshold: 3

readinessProbe:
  httpGet:
    path: /health
    port: 80
  initialDelaySeconds: 10
  periodSeconds: 10
  timeoutSeconds: 5
  failureThreshold: 3
```

### Nginx 설정
```nginx
events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    
    server {
        listen 80;
        server_name localhost;
        root /usr/share/nginx/html;
        index index.html;
        
        # SPA 라우팅 지원
        location / {
            try_files $uri $uri/ /index.html;
        }
        
        # API 프록시
        location /api/ {
            proxy_pass http://apigw.mini-nbss.svc.cluster.local:8080/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
        
        # 정적 자산 캐싱
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
        
        # 헬스 체크
        location /health {
            access_log off;
            return 200 "healthy\n";
            add_header Content-Type text/plain;
        }
    }
}
```

### Ingress 설정
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: frontend
  namespace: mini-nbss
spec:
  rules:
  - host: mini-nbss.20.249.154.255.nip.io
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend
            port:
              number: 80
```

---

## 🚀 배포 워크플로우

### 빠른 시작 명령어
```bash
# 1. ACR에 빌드 및 푸시
cd frontend
./build-and-push-acr.sh

# 2. ACR 시크릿 생성
./create-acr-secret.sh

# 3. AKS에 배포
cd ../gitops/k8s/frontend
./deploy-to-aks.sh
```

### 상세 실행 단계
1. **의존성 설치**: Docker 내에서 npm 설정 최적화 및 의존성 재설치
2. **Node.js 빌드**: `npm run build` (정적 파일 생성)
3. **Docker 빌드**: `--platform linux/amd64` (AKS 호환성을 위해 필수)
4. **ACR 푸시**: Azure Container Registry에 이미지 업로드
5. **시크릿 생성**: ACR 액세스 자격 증명
6. **매니페스트 적용**: `kubectl apply -k .`
7. **배포 검증**: 헬스 체크 및 웹 애플리케이션 접근 확인

### Docker 빌드 주의사항 ⚠️
```bash
# SSL 인증서 문제가 있는 환경에서는 다음 설정이 필요:
# 1. npm config set strict-ssl false
# 2. package-lock.json 제거 후 npm install 사용
# 3. 충분한 재시도 설정 (fetch-retry-*)
```

---

## ✅ 검증 체크리스트

### 배포 검증
- [ ] Pod 상태: `1/1 Running`
- [ ] Liveness 프로브: `/health`가 200 반환
- [ ] Readiness 프로브: `/health`가 200 반환
- [ ] Nginx 서버: 정적 파일 서빙 정상
- [ ] Docker 이미지: ACR 푸시 성공
- [ ] 이미지 풀 시크릿: `ImagePullBackOff` 오류 없음
- [ ] 서비스 접근성: 내부 클러스터 통신
- [ ] Ingress 접근: 외부 도메인을 통한 웹 애플리케이션 접근

### Docker 빌드 검증
- [ ] npm 의존성 설치: SSL 인증서 문제 없이 완료
- [ ] Vite 빌드: "vite: not found" 오류 없음
- [ ] Rollup 네이티브 바이너리: ARM64 아키텍처 의존성 정상 설치
- [ ] 빌드 아티팩트: `dist/` 디렉토리 생성 및 정적 파일 존재
- [ ] 플랫폼 호환성: `linux/amd64` 이미지 빌드 성공

### Frontend 기능 검증
- [ ] 웹 애플리케이션 로딩: 메인 페이지 정상 표시
- [ ] SPA 라우팅: Vue Router 경로 변경 정상
- [ ] API 통신: API Gateway를 통한 백엔드 호출 정상
- [ ] 고객 조회: 고객 검색 및 선택 기능
- [ ] 상품 선택: 핸드폰, 요금제, 부가서비스 선택
- [ ] 주문 생성: 신규 가입 및 변경 주문 처리

### 헬스 엔드포인트
- **Health**: `http://frontend.mini-nbss.svc.cluster.local/health`
- **External Access**: `http://mini-nbss.20.249.154.255.nip.io/`

### API 프록시 검증
- [ ] Customer API: `/api/customer/**` → API Gateway
- [ ] Product API: `/api/product/**` → API Gateway
- [ ] Order API: `/api/order/**` → API Gateway
- [ ] Contract API: `/api/contract/**` → API Gateway

---

## 🚫 제약사항 및 요구사항

### 개발 제약사항
- ❌ **Backend 코드 수정 금지** (Frontend만 수정)
- ❌ **외부 디렉토리 작업 금지**
- ✅ **네이밍 규칙**: mini-nbss 서비스 표준과 일치해야 함

### 기술 요구사항
- ✅ **Docker 플랫폼**: `linux/amd64` 빌드 필수
- ✅ **Multi-stage Build**: Node.js 빌드 + Nginx 서빙
- ✅ **SPA 라우팅**: Nginx fallback 설정
- ✅ **API 프록시**: Nginx 리버스 프록시 설정
- ✅ **정적 자산 최적화**: 캐싱 헤더 설정

---

## 🎯 성공 기준

### 주요 목표
✅ **완전 자동화된 GitOps CI/CD 파이프라인**  
✅ **프로덕션 수준 컨테이너 오케스트레이션**  
✅ **교육용 최소 리소스 구현**  
✅ **실제 프로덕션 문제 해결 경험**  
✅ **완전한 Frontend 배포 및 운영**

### 품질 메트릭
- **배포 시간**: < 3분
- **리소스 효율성**: 최소 교육용 공간
- **신뢰성**: 99.9% 가동 시간 목표
- **보안**: 비루트 사용자, 시크릿 관리
- **관찰 가능성**: 포괄적인 헬스 모니터링
- **성능**: < 100ms 초기 로딩 시간

---

## 📚 추가 리소스

### 문제 해결 가이드
- Pod 로그 확인: `kubectl logs -n mini-nbss -l app=frontend -f`
- 테스트용 포트 포워딩: `kubectl port-forward -n mini-nbss svc/frontend 8080:80`
- 리소스 모니터링: `kubectl top pods -n mini-nbss -l app=frontend`
- Nginx 설정 확인: `kubectl exec -n mini-nbss [pod-name] -- nginx -t`

### Docker 빌드 문제 해결
```bash
# "vite: not found" 오류 해결
docker build --no-cache -t test-frontend .

# SSL 인증서 문제 로컬 테스트
npm config set strict-ssl false
npm config set registry https://registry.npmjs.org/
rm -rf node_modules package-lock.json
npm install

# ARM64 의존성 문제 확인
npm ls @rollup/rollup-linux-arm64-musl

# 빌드 로그 상세 확인
docker build --progress=plain -t test-frontend .
```

### 유용한 명령어
```bash
# 배포 상태 확인
kubectl get deployment frontend -n mini-nbss

# Pod 상태 확인
kubectl get pods -n mini-nbss -l app=frontend

# 서비스 확인
kubectl get service frontend -n mini-nbss

# Ingress 확인
kubectl get ingress frontend -n mini-nbss

# 배포 설명
kubectl describe deployment frontend -n mini-nbss
```

### 기능 테스트
```bash
# 헬스 체크 테스트
curl http://mini-nbss.20.249.154.255.nip.io/health

# 메인 페이지 접근 테스트
curl -I http://mini-nbss.20.249.154.255.nip.io/

# API 프록시 테스트
curl http://mini-nbss.20.249.154.255.nip.io/api/customer/actuator/health
```

### 브라우저 테스트
```
# 메인 애플리케이션 접근
http://mini-nbss.20.249.154.255.nip.io/

# 고객 관리 페이지
http://mini-nbss.20.249.154.255.nip.io/mobile

# 개발자 도구에서 네트워크 탭 확인
- API 호출이 /api/* 경로로 정상 라우팅되는지 확인
- 정적 자산 로딩 정상 확인
```

---

*이 문서는 일반적인 프로덕션 문제와 교육용 리소스 제약에 대한 해결책과 함께 Azure AKS에서 GitOps 방법론을 사용하여 Vue.js Frontend 애플리케이션을 배포하는 포괄적인 가이드 역할을 합니다.*

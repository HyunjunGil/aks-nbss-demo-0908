# Redis Deployment for Mini NBSS

이 디렉터리는 Azure AKS에 Redis를 배포하기 위한 Helm Chart 및 스크립트를 포함합니다.

## 파일 구조

```
gitops/redis/
├── namespace.yaml          # mini-nbss-redis 네임스페이스 정의
├── redis-values.yaml       # Redis Helm Chart 값 파일 (최소 리소스 설정)
├── deploy-redis.sh         # Redis 배포 스크립트
├── undeploy-redis.sh       # Redis 제거 스크립트
└── README.md              # 이 파일
```

## 사전 요구사항

- Azure AKS 클러스터에 접근 가능
- `kubectl` 설치 및 구성
- `helm` 설치 (v3.x)
- AKS 클러스터에 대한 적절한 권한

## Redis 배포

### 1. Redis 배포 실행

```bash
cd gitops/redis
./deploy-redis.sh
```

이 스크립트는 다음 작업을 수행합니다:
- Bitnami Helm 저장소 추가
- `mini-nbss-redis` 네임스페이스 생성
- Redis Helm Chart 배포 (최소 리소스 설정)
- 배포 상태 확인

### 2. 배포 확인

```bash
# Pod 상태 확인
kubectl get pods -n mini-nbss-redis

# 서비스 확인
kubectl get svc -n mini-nbss-redis

# Redis 로그 확인
kubectl logs -n mini-nbss-redis -l app.kubernetes.io/name=redis
```

## Redis 연결

### 클러스터 내부에서 연결

```
Host: mini-nbss-redis-master.mini-nbss-redis.svc.cluster.local
Port: 6379
```

### 로컬에서 연결 (포트 포워딩)

```bash
kubectl port-forward -n mini-nbss-redis svc/mini-nbss-redis-master 6379:6379
```

그 후 로컬에서 `localhost:6379`로 연결 가능

## 설정 정보

### 리소스 설정 (교육용 최소 설정)

- **CPU**: 50m (요청), 100m (제한)
- **메모리**: 64Mi (요청), 128Mi (제한)
- **스토리지**: 1Gi
- **StorageClass**: "" (기본 스토리지 클래스 사용)

### 보안 설정

- 인증 비활성화 (교육용)
- 네트워크 정책 비활성화
- Pod Security Policy 비활성화

### 아키텍처

- **모드**: Standalone (단일 인스턴스)
- **복제본**: 0개 (교육용 단순화)
- **메트릭**: 비활성화

## Redis 제거

```bash
cd gitops/redis
./undeploy-redis.sh
```

이 스크립트는 다음 작업을 수행합니다:
- Redis Helm 릴리스 제거
- Pod 종료 대기
- 네임스페이스 정리 (다른 리소스가 없는 경우)
- 고아 PersistentVolume 정리

## 문제 해결

### 일반적인 문제

1. **Pod가 Pending 상태**: 리소스 부족 또는 스토리지 클래스 문제
2. **연결 실패**: 네트워크 정책 또는 방화벽 확인
3. **스토리지 문제**: 기본 스토리지 클래스 확인

### 로그 확인

```bash
# Redis 로그
kubectl logs -n mini-nbss-redis -l app.kubernetes.io/name=redis

# 이벤트 확인
kubectl get events -n mini-nbss-redis --sort-by=.metadata.creationTimestamp
```

### 디버깅

```bash
# Pod 상세 정보
kubectl describe pod -n mini-nbss-redis -l app.kubernetes.io/name=redis

# 서비스 상세 정보
kubectl describe svc -n mini-nbss-redis
```

## 참고사항

- 이 설정은 교육 목적으로 최소 리소스와 보안 설정을 사용합니다
- 프로덕션 환경에서는 인증, 리소스 한도, 백업 등을 적절히 설정해야 합니다
- 기본 스토리지 클래스가 없는 경우 `redis-values.yaml`에서 적절한 스토리지 클래스를 지정하세요

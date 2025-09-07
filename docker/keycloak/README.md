# Keycloak Docker Setup

이 문서는 로컬 Docker 환경에서 Keycloak을 설치하고 설정하는 방법을 설명합니다.

## 개요

- **Keycloak 버전**: 26.0
- **포트**: 8090 (호스트) → 8080 (컨테이너)
- **데이터베이스**: PostgreSQL
- **모드**: 개발 모드 (start-dev)

## 설치 및 실행

### 1. 컨테이너 시작
```bash
cd docker/keycloak
docker-compose up -d
```

### 2. 컨테이너 상태 확인
```bash
docker-compose ps
```

### 3. Keycloak 접속 확인
```bash
curl -s -o /dev/null -w "%{http_code}" http://localhost:8090
```

## 관리자 콘솔

### 접속 정보
- **URL**: http://localhost:8090
- **관리자 계정**: admin
- **관리자 비밀번호**: admin1234@

### 관리자 콘솔 접속
1. 브라우저에서 http://localhost:8090 접속
2. 우측 상단 "Administration Console" 클릭
3. 관리자 계정으로 로그인

## 데이터베이스 연결

### PostgreSQL 연결 정보
- **JDBC URL**: jdbc:postgresql://localhost:5432/keycloak
- **사용자**: keycloak
- **비밀번호**: new1234!
- **데이터베이스**: keycloak

### 연결 확인
```bash
# PostgreSQL 컨테이너에서 데이터베이스 확인
docker exec postgres psql -U keycloak -d keycloak -c "\dt"
```

## Realm 설정

### mininbss Realm
- **Realm 이름**: mininbss
- **표시명**: Mini NBSS
- **상태**: 활성화됨

## 사용자 계정

### 생성된 사용자 목록

| 사용자명 | 이메일 | 이름 | 비밀번호 |
|----------|--------|------|----------|
| ord | ord@kt.com | Kim Order | new1234! |
| bill | bcc@kt.com | Lee Billing | new1234! |
| b2c | b2c@kt.com | Park Crm | new1234! |
| rds | rds@kt.com | Choi Rds | new1234! |

### 사용자 로그인 테스트
```bash
# 사용자 토큰 획득 예시
curl -X POST http://localhost:8090/realms/mininbss/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=ord&password=new1234!&grant_type=password&client_id=frontend"
```

## 클라이언트 설정

### 1. backend 클라이언트
- **Client ID**: backend
- **Name**: BackEnd
- **Access Type**: bearer-only
- **Standard Flow**: 비활성화
- **Implicit Flow**: 비활성화
- **Direct Access Grants**: 비활성화

### 2. apigw 클라이언트
- **Client ID**: apigw
- **Name**: API Gateway
- **Access Type**: confidential
- **Redirect URIs**: http://localhost:8080/login/oauth2/code/keycloak
- **Base URL**: http://localhost:8080
- **Standard Flow**: 활성화
- **Service Accounts**: 비활성화

### 3. frontend 클라이언트
- **Client ID**: frontend
- **Name**: FrontEnd
- **Access Type**: public
- **Valid Redirect URIs**: 
  - http://localhost:3000/callback
  - http://localhost:3000/silent-check-sso.html
  - http://localhost:3000/*
- **Web Origins**: http://localhost:3000
- **Base URL**: http://localhost:3000
- **Standard Flow**: 활성화
- **Implicit Flow**: 비활성화

## 자동 설정 스크립트

### setup-keycloak.sh
- Realm, 사용자, 클라이언트를 자동으로 생성하는 스크립트
- 실행 방법:
```bash
chmod +x setup-keycloak.sh
./setup-keycloak.sh
```

### 스크립트 실행 결과
- mininbss Realm 생성
- 4명의 사용자 생성 (ord, bill, b2c, rds)
- 3개의 클라이언트 생성 (backend, apigw, frontend)

## REST API 사용

### 관리자 토큰 획득
```bash
curl -X POST http://localhost:8090/realms/master/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=admin&password=admin1234@&grant_type=password&client_id=admin-cli"
```

### Realm 정보 조회
```bash
curl -X GET http://localhost:8090/admin/realms/mininbss \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

### 사용자 목록 조회
```bash
curl -X GET http://localhost:8090/admin/realms/mininbss/users \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

### 클라이언트 목록 조회
```bash
curl -X GET http://localhost:8090/admin/realms/mininbss/clients \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

## 설정 파일

### docker-compose.yml
- **이미지**: quay.io/keycloak/keycloak:26.0
- **포트**: 8090:8080
- **환경변수**: 관리자 계정, 데이터베이스 연결 정보
- **명령어**: start-dev (개발 모드)
- **네트워크**: postgres_default (PostgreSQL 연결)

## 개발 모드 특징

### 장점
- 빠른 시작
- 설정 변경 시 자동 재시작
- 개발용 최적화

### 제한사항
- 프로덕션 환경에는 부적합
- 메모리 사용량 증가
- 보안 설정 완화

## 문제 해결

### 컨테이너가 시작되지 않는 경우
```bash
docker-compose logs keycloak
```

### 데이터베이스 연결 실패
```bash
# PostgreSQL 컨테이너 상태 확인
docker-compose ps postgres

# PostgreSQL 연결 테스트
docker exec postgres psql -U keycloak -d keycloak -c "SELECT 1;"
```

### 관리자 콘솔 접속 불가
```bash
# Keycloak 상태 확인
curl -v http://localhost:8090

# 컨테이너 로그 확인
docker logs keycloak
```

### 사용자 로그인 실패
```bash
# 사용자 존재 여부 확인
curl -X GET http://localhost:8090/admin/realms/mininbss/users \
  -H "Authorization: Bearer $ACCESS_TOKEN" | jq '.[] | select(.username=="ord")'
```

## 보안 고려사항

### 개발 환경
- 기본 비밀번호 사용 (admin1234@)
- HTTP 프로토콜 사용
- 개발 모드 활성화

### 프로덕션 환경 권장사항
- 강력한 비밀번호 사용
- HTTPS 프로토콜 사용
- 프로덕션 모드 사용
- 외부 네트워크 접근 제한

## 모니터링

### 헬스체크
```bash
curl -s http://localhost:8090/health
```

### 메트릭스 (개발 모드)
```bash
curl -s http://localhost:8090/metrics
```

---

*이 문서는 Cursor AI가 생성했습니다.*

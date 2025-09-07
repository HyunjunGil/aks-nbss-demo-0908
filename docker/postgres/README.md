# PostgreSQL Docker Setup

이 문서는 로컬 Docker 환경에서 PostgreSQL을 설치하고 설정하는 방법을 설명합니다.

## 개요

- **PostgreSQL 버전**: 16
- **포트**: 5432
- **타임존**: Asia/Seoul
- **인코딩**: UTF8

## 설치 및 실행

### 1. 컨테이너 시작
```bash
cd docker/postgres
docker-compose up -d
```

### 2. 컨테이너 상태 확인
```bash
docker-compose ps
```

## 데이터베이스 및 사용자 정보

### 데이터베이스
- `mininbss4`: 계약 정보 (usr4 사용자)
- `keycloak`: Keycloak 인증 서비스 (keycloak 사용자)

### 사용자 계정
| 사용자 | 비밀번호 | 데이터베이스 | 권한 |
|--------|----------|--------------|------|
| postgres | rootpass | 모든 DB | 슈퍼유저 |
| usr4 | new1234! | mininbss4 | 소유자 |
| keycloak | new1234! | keycloak | 소유자 |

## 테이블 구조

### mininbss4 (계약 정보)
- `contract`: 계약 정보
  - `id`: BIGSERIAL PRIMARY KEY (자동 증가)
  - `order_id`: 주문 ID (BIGINT)
  - `customer_id`: 고객 ID (BIGINT)
  - `created_at`: 생성일시 (TIMESTAMP)

### 인덱스
- `idx_contract_order_id`: 주문 ID 인덱스
- `idx_contract_customer_id`: 고객 ID 인덱스

## 연결 테스트

### 슈퍼유저로 연결
```bash
docker exec postgres psql -U postgres
```

### usr4 사용자로 연결
```bash
docker exec postgres psql -U usr4 -d mininbss4
```

### 데이터베이스 목록 확인
```bash
docker exec postgres psql -U postgres -c "\l"
```

### 사용자 목록 확인
```bash
docker exec postgres psql -U postgres -c "\du"
```

## DDL 실행

### usr4.ddl 실행
```bash
docker exec -i postgres psql -U usr4 -d mininbss4 < ./ddl/usr4.ddl
```

### 테이블 확인
```bash
docker exec postgres psql -U usr4 -d mininbss4 -c "\dt"
```

### 테이블 구조 확인
```bash
docker exec postgres psql -U usr4 -d mininbss4 -c "\d contract"
```

## 설정 파일

- `docker-compose.yml`: 컨테이너 설정
- `init/00-create-dbs-and-users.sql`: 초기화 스크립트 (데이터베이스 및 사용자 생성)
- `ddl/usr4.ddl`: 테이블 생성 DDL 파일

## PostgreSQL 특징

1. **BIGSERIAL**: MySQL의 AUTO_INCREMENT와 동일한 기능
2. **인덱스 생성**: MySQL의 KEY 키워드 대신 CREATE INDEX 사용
3. **타임존**: 데이터베이스별로 타임존 설정 가능
4. **소유권**: 데이터베이스와 테이블의 소유자 개념

## 주의사항

1. **데이터 영속성**: 호스트의 `../../data/postgres` 디렉토리에 데이터가 저장됩니다.
2. **초기화**: 컨테이너 최초 실행 시 자동으로 데이터베이스와 사용자가 생성됩니다.
3. **DDL 실행**: 테이블 생성은 별도로 DDL 파일을 실행해야 합니다.

## 문제 해결

### 컨테이너가 시작되지 않는 경우
```bash
docker-compose logs postgres
```

### 데이터베이스 접속이 안 되는 경우
```bash
docker exec postgres pg_isready -U postgres
```

### 권한 문제가 있는 경우
```bash
docker exec postgres psql -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE mininbss4 TO usr4;"
```

---

*이 문서는 Cursor AI가 생성했습니다.*

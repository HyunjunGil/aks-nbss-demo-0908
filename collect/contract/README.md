# Contract Backend MS Database Schema

## 개요
Contract Backend MS를 위한 PostgreSQL 데이터베이스 스키마입니다.

## 데이터베이스 정보
- **데이터베이스**: mininbss4
- **사용자**: usr4
- **비밀번호**: new1234!
- **호스트**: postgresql.mini-nbss-postgresql.svc.cluster.local
- **포트**: 5432

## 테이블 구조

### 1. contracts (계약 테이블)
계약의 기본 정보를 저장하는 메인 테이블입니다.

| 컬럼명 | 타입 | 제약조건 | 설명 |
|--------|------|----------|------|
| id | BIGSERIAL | PRIMARY KEY | 고유 식별자 |
| contract_number | VARCHAR(50) | UNIQUE, NOT NULL | 계약 번호 |
| customer_id | BIGINT | NOT NULL | 고객 ID |
| product_id | BIGINT | NOT NULL | 상품 ID |
| contract_type | VARCHAR(50) | NOT NULL | 계약 유형 (SERVICE, PRODUCT, BUNDLE) |
| status | VARCHAR(50) | NOT NULL, DEFAULT 'DRAFT' | 계약 상태 |
| contract_amount | DECIMAL(10,2) | NOT NULL | 계약 금액 |
| start_date | DATE | NOT NULL | 계약 시작일 |
| end_date | DATE | NULL | 계약 종료일 |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 생성일시 |
| updated_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 수정일시 |
| created_by | VARCHAR(100) | NULL | 생성자 |
| updated_by | VARCHAR(100) | NULL | 수정자 |

### 2. contract_items (계약 상품 테이블)
계약에 포함된 상품들의 상세 정보를 저장합니다.

| 컬럼명 | 타입 | 제약조건 | 설명 |
|--------|------|----------|------|
| id | BIGSERIAL | PRIMARY KEY | 고유 식별자 |
| contract_id | BIGINT | NOT NULL, FOREIGN KEY | 계약 ID |
| product_id | BIGINT | NOT NULL | 상품 ID |
| quantity | INTEGER | NOT NULL, DEFAULT 1 | 수량 |
| unit_price | DECIMAL(10,2) | NOT NULL | 단가 |
| total_price | DECIMAL(10,2) | NOT NULL | 총 가격 |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 생성일시 |
| updated_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 수정일시 |

### 3. contract_status_history (계약 상태 이력 테이블)
계약 상태 변경 이력을 추적합니다.

| 컬럼명 | 타입 | 제약조건 | 설명 |
|--------|------|----------|------|
| id | BIGSERIAL | PRIMARY KEY | 고유 식별자 |
| contract_id | BIGINT | NOT NULL, FOREIGN KEY | 계약 ID |
| old_status | VARCHAR(50) | NULL | 이전 상태 |
| new_status | VARCHAR(50) | NOT NULL | 새로운 상태 |
| changed_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 변경일시 |
| changed_by | VARCHAR(100) | NULL | 변경자 |
| reason | TEXT | NULL | 변경 사유 |

### 4. contract_payments (계약 결제 테이블)
계약 관련 결제 정보를 관리합니다.

| 컬럼명 | 타입 | 제약조건 | 설명 |
|--------|------|----------|------|
| id | BIGSERIAL | PRIMARY KEY | 고유 식별자 |
| contract_id | BIGINT | NOT NULL, FOREIGN KEY | 계약 ID |
| payment_amount | DECIMAL(10,2) | NOT NULL | 결제 금액 |
| payment_date | DATE | NOT NULL | 결제일 |
| payment_method | VARCHAR(50) | NULL | 결제 방법 |
| payment_status | VARCHAR(50) | NOT NULL, DEFAULT 'PENDING' | 결제 상태 |
| transaction_id | VARCHAR(100) | NULL | 거래 ID |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 생성일시 |
| updated_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 수정일시 |

### 5. contract_documents (계약 문서 테이블)
계약 관련 문서 파일 정보를 관리합니다.

| 컬럼명 | 타입 | 제약조건 | 설명 |
|--------|------|----------|------|
| id | BIGSERIAL | PRIMARY KEY | 고유 식별자 |
| contract_id | BIGINT | NOT NULL, FOREIGN KEY | 계약 ID |
| document_type | VARCHAR(50) | NOT NULL | 문서 유형 |
| document_name | VARCHAR(255) | NOT NULL | 문서명 |
| file_path | VARCHAR(500) | NULL | 파일 경로 |
| file_size | BIGINT | NULL | 파일 크기 |
| mime_type | VARCHAR(100) | NULL | MIME 타입 |
| uploaded_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | 업로드일시 |
| uploaded_by | VARCHAR(100) | NULL | 업로드자 |

## 뷰

### contract_summary
계약과 계약 상품 정보를 조합한 요약 뷰입니다.

## 인덱스
성능 최적화를 위한 인덱스들이 자동으로 생성됩니다:
- 고객 ID, 상품 ID, 상태별 인덱스
- 계약 번호 인덱스
- 외래 키 인덱스

## 트리거
- `updated_at` 컬럼 자동 업데이트
- 계약 상태 변경 시 이력 자동 기록

## 샘플 데이터
테스트를 위한 샘플 계약 데이터가 포함되어 있습니다:
- CTR-2024-001: 서비스 계약 (99.99)
- CTR-2024-002: 상품 계약 (199.99)
- CTR-2024-003: 번들 계약 (299.99)

## 사용법

### 1. 데이터베이스 연결
```bash
# PostgreSQL 컨테이너에 직접 연결
kubectl exec -it postgresql-0 -n mini-nbss-postgresql -- psql -U usr4 -d mininbss4

# 또는 포트 포워딩 후 로컬 연결
kubectl port-forward svc/postgresql 5432:5432 -n mini-nbss-postgresql
psql -h localhost -U usr4 -d mininbss4
```

### 2. 스키마 적용
```bash
# SQL 파일 실행
psql -h localhost -U usr4 -d mininbss4 -f contract.sql
```

### 3. 테이블 확인
```sql
-- 테이블 목록 확인
\dt+ contracts*

-- 뷰 확인
\dv+ contract_summary

-- 샘플 데이터 확인
SELECT * FROM contracts;
SELECT * FROM contract_items;
```

## 주의사항
- 모든 테이블은 `usr4` 사용자에게 권한이 부여됩니다
- 외래 키 제약조건으로 데이터 무결성이 보장됩니다
- `updated_at` 컬럼은 자동으로 업데이트됩니다
- 계약 상태 변경 시 이력이 자동으로 기록됩니다

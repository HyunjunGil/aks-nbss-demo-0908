# Product Data Collection

이 문서는 KT 통신사의 상품 데이터 수집 및 저장 과정을 설명합니다.

## 개요

- **데이터베이스**: mininbss2
- **사용자**: usr2
- **생성된 레코드 수**: 
  - 디바이스: 50개
  - 요금제: 70개
  - 부가서비스: 100개
- **캐릭터셋**: utf8mb4 (한글 지원)
- **데이터 소스**: KT 통신사 (https://www.kt.com/)

## 데이터베이스 연결 정보

### MySQL 연결
- **JDBC URL**: jdbc:mysql://localhost:3306/mininbss2
- **사용자**: usr2
- **비밀번호**: new1234!
- **포트**: 3306

### 연결 테스트
```bash
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT 1;"
```

## 테이블 구조

### device 테이블 (기기)
```sql
CREATE TABLE device (
  id             BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '기기 PK',
  device_code    VARCHAR(50)  NOT NULL COMMENT '기기 코드(비즈니스 키)',
  name           VARCHAR(120) NOT NULL COMMENT '기기명',
  model          VARCHAR(120) NULL COMMENT '모델명',
  manufacturer   VARCHAR(120) NULL COMMENT '제조사',
  price          INT          NOT NULL COMMENT '출고가(원)',
  status         VARCHAR(30)  NOT NULL DEFAULT 'ACTIVE' COMMENT '상태값 예: ACTIVE/INACTIVE',
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  updated_at     DATETIME     NULL     ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시',
  UNIQUE KEY uk_device_code (device_code),
  KEY idx_device_status (status),
  KEY idx_device_manufacturer (manufacturer)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='기기 정보';
```

### plan_product 테이블 (요금제)
```sql
CREATE TABLE plan_product (
  id            BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '요금제 상품 PK',
  plan_code     VARCHAR(50)  NOT NULL COMMENT '요금제 코드(비즈니스 키)',
  name          VARCHAR(120) NOT NULL COMMENT '요금제명',
  description   VARCHAR(500) NULL COMMENT '요금제 설명',
  monthly_fee   INT          NOT NULL COMMENT '월 요금(원)',
  status        VARCHAR(30)  NOT NULL DEFAULT 'ACTIVE' COMMENT '상태값 예: ACTIVE/INACTIVE',
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  updated_at    DATETIME     NULL     ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시',
  UNIQUE KEY uk_plan_code (plan_code),
  KEY idx_plan_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='요금제 상품 정보';
```

### addon_service_product 테이블 (부가서비스)
```sql
CREATE TABLE addon_service_product (
  id             BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '부가서비스 상품 PK',
  service_code   VARCHAR(50)  NOT NULL COMMENT '부가서비스 코드(비즈니스 키)',
  name           VARCHAR(120) NOT NULL COMMENT '부가서비스명',
  description    VARCHAR(500) NULL COMMENT '부가서비스 설명',
  monthly_fee    INT          NOT NULL COMMENT '월 요금(원)',
  status         VARCHAR(30)  NOT NULL DEFAULT 'ACTIVE' COMMENT '상태값 예: ACTIVE/INACTIVE',
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  updated_at     DATETIME     NULL     ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시',
  UNIQUE KEY uk_addon_service_code (service_code),
  KEY idx_addon_service_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='부가서비스 상품 정보';
```

## 데이터 생성 규칙

### 1. 디바이스 (device)
- **제조사**: Samsung, Apple, LG, Google, Xiaomi, OnePlus, Nothing
- **기기 종류**: 스마트폰, 태블릿, 웨어러블, 이어버드, 노트북
- **가격 범위**: 180,000원 ~ 2,200,000원
- **상태**: ACTIVE (신제품), INACTIVE (단종 제품)

#### 주요 제조사별 기기
- **Samsung**: Galaxy S24 시리즈, Galaxy Z Fold/Flip, Galaxy Tab, Galaxy Watch, Galaxy Buds
- **Apple**: iPhone 14/15 시리즈, iPad 시리즈, Apple Watch, AirPods, MacBook
- **LG**: V50/V60 ThinQ, Wing, Velvet (단종 제품)
- **Google**: Pixel 시리즈, Pixel Tablet
- **Xiaomi**: Xiaomi 14 시리즈, Redmi Note 시리즈
- **OnePlus**: OnePlus 12 시리즈, Nord 시리즈
- **Nothing**: Nothing Phone 시리즈

### 2. 요금제 (plan_product)
- **기본 구조**: KT 5G + [등급] + [버전]
- **등급**: 슬림, 라이트, 스탠다드, 프리미엄, 언리미티드
- **버전**: 기본, 플러스, 프로, 맥스, 엘리트, VIP, 골드, 다이아몬드, 플래티넘, 로얄, 임페리얼, 레전드, 마스터, 챔피언
- **데이터 용량**: 1GB ~ 무제한
- **월 요금**: 22,000원 ~ 127,050원

#### 요금제 예시
- KT 5G 슬림: 22,000원 (1GB)
- KT 5G 언리미티드 챔피언: 127,050원 (무제한)

### 3. 부가서비스 (addon_service_product)
- **서비스 종류**: 데이터 추가, 통화 추가, 문자 추가, 와이파이, 해외 로밍, 클라우드, 스트리밍, 보안, 결제, 알림, 백업, 번역, 네비게이션, 날씨, 뉴스, 쇼핑, 헬스, 교육
- **버전**: 기본, 플러스, 프로, 맥스, 언리미티드
- **월 요금**: 1,100원 ~ 77,000원

#### 부가서비스 예시
- KT 5G 데이터 추가: 11,000원 (5GB)
- KT 해외 로밍 언리미티드: 66,000원 (전 세계 로밍 + 무제한 데이터)

## 데이터 파일

### device.sql
- 위치: `./collect/product/device.sql`
- 내용: 50개의 디바이스 데이터 INSERT 문
- 생성자: Cursor AI

### plan_product.sql
- 위치: `./collect/product/plan_product.sql`
- 내용: 70개의 요금제 데이터 INSERT 문
- 생성자: Cursor AI

### addon_service_product.sql
- 위치: `./collect/product/addon_service_product.sql`
- 내용: 100개의 부가서비스 데이터 INSERT 문
- 생성자: Cursor AI

### 파일 실행
```bash
# 디바이스 데이터 삽입
docker exec -i mysql mysql -uusr2 -pnew1234! mininbss2 < collect/product/device.sql

# 요금제 데이터 삽입
docker exec -i mysql mysql -uusr2 -pnew1234! mininbss2 < collect/product/plan_product.sql

# 부가서비스 데이터 삽입
docker exec -i mysql mysql -uusr2 -pnew1234! mininbss2 < collect/product/addon_service_product.sql
```

## 데이터 검증

### 레코드 수 확인
```bash
# 디바이스 수 확인
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT COUNT(*) as device_count FROM device;"

# 요금제 수 확인
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT COUNT(*) as plan_count FROM plan_product;"

# 부가서비스 수 확인
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT COUNT(*) as addon_count FROM addon_service_product;"
```

### 샘플 데이터 확인
```bash
# 디바이스 샘플
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT device_code, name, manufacturer, price FROM device LIMIT 5;"

# 요금제 샘플
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT plan_code, name, monthly_fee FROM plan_product LIMIT 5;"

# 부가서비스 샘플
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT service_code, name, monthly_fee FROM addon_service_product LIMIT 5;"
```

### 데이터 품질 확인
```bash
# 제조사별 디바이스 수
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT manufacturer, COUNT(*) as count FROM device GROUP BY manufacturer;"

# 요금제별 평균 요금
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT AVG(monthly_fee) as avg_fee FROM plan_product;"

# 부가서비스별 평균 요금
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT AVG(monthly_fee) as avg_fee FROM addon_service_product;"
```

## 캐릭터셋 확인

### MySQL 캐릭터셋 설정
```bash
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SHOW VARIABLES LIKE 'character_set%';"
```

### 한글 데이터 확인
```bash
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SELECT name FROM plan_product WHERE name REGEXP '[가-힣]' LIMIT 5;"
```

## 인덱스 정보

### 생성된 인덱스
- **device**: `uk_device_code`, `idx_device_status`, `idx_device_manufacturer`
- **plan_product**: `uk_plan_code`, `idx_plan_status`
- **addon_service_product**: `uk_addon_service_code`, `idx_addon_service_status`

### 인덱스 확인
```bash
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SHOW INDEX FROM device;"
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SHOW INDEX FROM plan_product;"
docker exec mysql mysql -uusr2 -pnew1234! mininbss2 -e "SHOW INDEX FROM addon_service_product;"
```

## 작업 완료 확인

### 데이터 삽입 완료
- ✅ 50개의 디바이스 레코드 생성
- ✅ 70개의 요금제 레코드 생성
- ✅ 100개의 부가서비스 레코드 생성
- ✅ 한글 상품명 정상 저장
- ✅ utf8mb4 캐릭터셋으로 한글 깨짐 방지
- ✅ KT 통신사 특성에 맞는 현실적인 데이터 생성

### 파일 생성 완료
- ✅ `collect/product/device.sql` 생성
- ✅ `collect/product/plan_product.sql` 생성
- ✅ `collect/product/addon_service_product.sql` 생성
- ✅ `collect/product/README.md` 생성

---

*이 문서는 Cursor AI가 생성했습니다.*

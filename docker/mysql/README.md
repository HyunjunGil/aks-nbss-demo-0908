# MySQL Docker Setup

이 문서는 로컬 Docker 환경에서 MySQL을 설치하고 설정하는 방법을 설명합니다.

## 개요

- **MySQL 버전**: 8.4
- **포트**: 3306
- **캐릭터셋**: utf8mb4 (한글 지원)
- **타임존**: Asia/Seoul

## 설치 및 실행

### 1. 컨테이너 시작
```bash
cd docker/mysql
docker-compose up -d
```

### 2. 컨테이너 상태 확인
```bash
docker-compose ps
```

## 데이터베이스 및 사용자 정보

### 데이터베이스
- `mininbss1`: 고객 정보 (usr1 사용자)
- `mininbss2`: 상품 정보 (usr2 사용자)  
- `mininbss3`: 주문 정보 (usr3 사용자)

### 사용자 계정
| 사용자 | 비밀번호 | 데이터베이스 | 권한 |
|--------|----------|--------------|------|
| root | admin1234@ | 모든 DB | 모든 권한 |
| usr1 | new1234! | mininbss1 | 모든 권한 |
| usr2 | new1234! | mininbss2 | 모든 권한 |
| usr3 | new1234! | mininbss3 | 모든 권한 |

## 테이블 구조

### mininbss1 (고객 정보)
- `customer`: 고객 기본 정보

### mininbss2 (상품 정보)
- `plan_product`: 요금제 상품
- `addon_service_product`: 부가서비스 상품
- `device`: 기기 정보

### mininbss3 (주문 정보)
- `orders`: 주문 정보

## 연결 테스트

### Root 계정으로 연결
```bash
docker exec mysql mysql -uroot -padmin1234@
```

### 사용자별 연결 테스트
```bash
# usr1 연결 (고객 DB)
docker exec mysql mysql -uusr1 -pnew1234! mininbss1

# usr2 연결 (상품 DB)
docker exec mysql mysql -uusr2 -pnew1234! mininbss2

# usr3 연결 (주문 DB)
docker exec mysql mysql -uusr3 -pnew1234! mininbss3
```

## 캐릭터셋 확인

한글 데이터가 정상적으로 처리되는지 확인:
```bash
docker exec mysql mysql -uroot -padmin1234@ -e "SHOW VARIABLES LIKE 'character_set%';"
```

## 설정 파일

- `docker-compose.yml`: 컨테이너 설정
- `my.cnf`: MySQL 설정 (캐릭터셋, 타임존 등)
- `init/01-init-all.sh`: 초기화 스크립트
- `init/ddl/`: 테이블 생성 DDL 파일들

## 주의사항

1. **캐릭터셋**: utf8mb4로 설정되어 있어 한글이 정상적으로 처리됩니다.
2. **데이터 영속성**: 호스트의 `../../data/mysql` 디렉토리에 데이터가 저장됩니다.
3. **초기화**: 컨테이너 최초 실행 시 자동으로 데이터베이스, 사용자, 테이블이 생성됩니다.

## 문제 해결

### 컨테이너가 시작되지 않는 경우
```bash
docker-compose logs mysql
```

### 데이터베이스 접속이 안 되는 경우
```bash
docker exec mysql mysqladmin ping -padmin1234@
```

---

*이 문서는 Cursor AI가 생성했습니다.*

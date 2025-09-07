# Customer Data Collection

이 문서는 고객 데이터 수집 및 저장 과정을 설명합니다.

## 개요

- **테이블**: customer (고객 정보)
- **데이터베이스**: mininbss1
- **사용자**: usr1
- **생성된 레코드 수**: 100개
- **캐릭터셋**: utf8mb4 (한글 지원)

## 데이터베이스 연결 정보

### MySQL 연결
- **JDBC URL**: jdbc:mysql://localhost:3306/mininbss1
- **사용자**: usr1
- **비밀번호**: new1234!
- **포트**: 3306

### 연결 테스트
```bash
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SELECT 1;"
```

## 테이블 구조

### customer 테이블
```sql
CREATE TABLE customer (
  id            BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '고객 PK',
  name          VARCHAR(100) NOT NULL COMMENT '고객 이름',
  birthday      VARCHAR(8)   NOT NULL COMMENT '생년월일',
  email         VARCHAR(100) NULL COMMENT '이메일 주소',
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  KEY idx_customer_name (name),
  KEY idx_customer_birthday (birthday),
  KEY idx_customer_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='고객 정보';
```

## 데이터 생성 규칙

### 1. 이름 (name)
- 한국인의 보편적인 이름에서 선정
- 성씨: 김, 이, 박, 최, 정, 강, 윤, 임, 한, 송, 조, 신, 오, 류, 백, 남, 문, 양, 구, 손, 배, 홍, 유, 전, 고, 남궁 등
- 이름: 철수, 영희, 민수, 지영, 현우, 수진, 동현, 서연, 준호, 미영, 성민, 혜진, 태현, 지은, 준영, 소영, 현석, 은지, 민재, 예진, 준수, 은영, 민석, 지현 등

### 2. 생년월일 (birthday)
- 범위: 1970년 1월 1일 ~ 2010년 12월 31일
- 형식: YYYYMMDD (8자리 문자열)
- 예시: 19850315, 19920722, 20010508

### 3. 이메일 (email)
- 과일 + 색상 + 도시 조합으로 생성
- 형식: [과일].[색상]@[도시].com
- 예시: apple.blue@seoul.com, banana.red@busan.com

#### 사용된 과일 목록
- apple, banana, orange, grape, strawberry, mango, pineapple, watermelon, kiwi, peach, pear, cherry, lemon, lime, coconut, avocado, fig, date, prune, raisin, apricot, plum, nectarine, papaya, guava, lychee, dragonfruit, starfruit, passionfruit, pomegranate

#### 사용된 색상 목록
- blue, red, green, yellow, purple, white, black, pink, brown, gray, orange, cyan, indigo, magenta, teal, maroon, navy, olive, tan, gold, silver, bronze, copper, platinum, rose, lavender, coral, amber, emerald, ruby, sapphire, diamond, pearl, opal, jade, onyx, quartz, garnet, topaz, amethyst, agate, jasper, malachite, azurite, carnelian, obsidian, fluorite, hematite, moonstone, sunstone, tiger_eye, cat_eye, hawk_eye, eagle_eye, bull_eye, snake_eye, dragon_eye, phoenix_eye, unicorn_eye, griffin_eye, pegasus_eye, centaur_eye, minotaur_eye, sphinx_eye, medusa_eye, cyclops_eye, hydra_eye, cerberus_eye, chimera_eye, basilisk_eye, kraken_eye, leviathan_eye, behemoth_eye, ziz_eye, roc_eye, simurgh_eye, garuda_eye

#### 사용된 도시 목록
- seoul, busan, incheon, daegu, daejeon, gwangju, suwon, ulsan, seongnam, bucheon, goyang, ansan, jeonju, anyang, pohang, changwon, jeju, cheongju, jinju, gangneung, suncheon, gumi, iksan, jeongeup, gimhae, yeosu, gunsan, yangju, pyeongtaek, andong, gimpo, tongyeong, naju, sacheon, gongju, namwon, miryang, sunchang, boseong, gochang, haman, hadong, sancheong, hamyang, geochang, hapcheon, changnyeong, uiryeong, yangpyeong, yeoju, icheon, anseong, osan, yongin, paju, dongducheon, uiwang, siheung, gunpo, uijeongbu, namyangju, gwangmyeong, hanam, pocheon, gapyeong, yeoncheon, cheorwon, hwachon, yanggu, inje, hongcheon, hoengseong, yeongwol, pyeongchang, jeongseon, taebaek, sokcho, donghae, samcheok

## 데이터 파일

### customer.sql
- 위치: `./collect/customer/customer.sql`
- 내용: 100개의 고객 데이터 INSERT 문
- 생성자: Cursor AI

### 파일 실행
```bash
# 데이터 삽입
docker exec -i mysql mysql -uusr1 -pnew1234! mininbss1 < collect/customer/customer.sql
```

## 데이터 검증

### 레코드 수 확인
```bash
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SELECT COUNT(*) as total_customers FROM customer;"
```

### 샘플 데이터 확인
```bash
# 최근 5개 레코드
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SELECT id, name, birthday, email FROM customer ORDER BY id DESC LIMIT 5;"

# 특정 성씨 검색
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SELECT id, name, birthday, email FROM customer WHERE name LIKE '김%' LIMIT 3;"
```

### 데이터 품질 확인
```bash
# 생년월일 범위 확인
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SELECT MIN(birthday) as min_birthday, MAX(birthday) as max_birthday FROM customer;"

# 이메일 중복 확인
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SELECT email, COUNT(*) as count FROM customer GROUP BY email HAVING count > 1;"
```

## 캐릭터셋 확인

### MySQL 캐릭터셋 설정
```bash
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SHOW VARIABLES LIKE 'character_set%';"
```

### 한글 데이터 확인
```bash
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SELECT name FROM customer WHERE name REGEXP '[가-힣]' LIMIT 5;"
```

## 인덱스 정보

### 생성된 인덱스
- `idx_customer_name`: 고객 이름 인덱스
- `idx_customer_birthday`: 생년월일 인덱스
- `idx_customer_email`: 이메일 인덱스

### 인덱스 확인
```bash
docker exec mysql mysql -uusr1 -pnew1234! mininbss1 -e "SHOW INDEX FROM customer;"
```

## 작업 완료 확인

### 데이터 삽입 완료
- ✅ 100개의 고객 레코드 생성
- ✅ 한글 이름 정상 저장
- ✅ 생년월일 범위 준수 (1970-2010)
- ✅ 고유한 이메일 주소 생성 (과일.색상@도시.com 형식)
- ✅ utf8mb4 캐릭터셋으로 한글 깨짐 방지

### 파일 생성 완료
- ✅ `collect/customer/customer.sql` 생성
- ✅ `collect/customer/README.md` 생성

---

*이 문서는 Cursor AI가 생성했습니다.*

# Redis Docker Setup

이 문서는 로컬 Docker 환경에서 Redis를 설치하고 설정하는 방법을 설명합니다.

## 개요

- **Redis 버전**: 7
- **포트**: 6379
- **인증**: 비밀번호 인증 활성화
- **지속성**: AOF (Append Only File) 활성화

## 설치 및 실행

### 1. 컨테이너 시작
```bash
cd docker/redis
docker-compose up -d
```

### 2. 컨테이너 상태 확인
```bash
docker-compose ps
```

### 3. Redis 연결 테스트
```bash
docker exec redis redis-cli -a new1234! PING
```

## 연결 정보

### 기본 연결
- **호스트**: localhost
- **포트**: 6379
- **비밀번호**: new1234!

### Docker 컨테이너 내부 연결
```bash
docker exec redis redis-cli -a new1234!
```

### 외부 클라이언트 연결
```bash
redis-cli -h localhost -p 6379 -a new1234!
```

## 기본 명령어

### 키-값 조작
```bash
# 키 설정 (TTL 없음)
SET key value

# 키 설정 (TTL 10분)
SET key value EX 600

# 키 설정 (TTL 1시간)
SET key value EX 3600

# 키 조회
GET key

# 키 삭제
DEL key

# 키 존재 여부 확인
EXISTS key

# 모든 키 조회
KEYS *
```

### TTL (Time To Live) 관리
```bash
# TTL 설정 (초 단위)
EXPIRE key 600

# TTL 확인
TTL key

# TTL 제거 (영구 보존)
PERSIST key
```

### 데이터 타입별 명령어

#### String
```bash
SET key value
GET key
INCR key
DECR key
```

#### List
```bash
LPUSH key value
RPUSH key value
LPOP key
RPOP key
LRANGE key start stop
```

#### Set
```bash
SADD key member
SMEMBERS key
SREM key member
SISMEMBER key member
```

#### Hash
```bash
HSET key field value
HGET key field
HGETALL key
HDEL key field
```

#### Sorted Set
```bash
ZADD key score member
ZRANGE key start stop
ZSCORE key member
ZREM key member
```

## 설정 파일

### docker-compose.yml
- **이미지**: redis:7
- **비밀번호**: new1234! (--requirepass 옵션)
- **AOF**: 활성화 (--appendonly yes)
- **포트**: 6379
- **볼륨**: ../../data/redis/data:/data
- **헬스체크**: redis-cli PING 명령어

## 데이터 영속성

### AOF (Append Only File)
- 모든 쓰기 작업이 로그 파일에 기록됩니다.
- 컨테이너 재시작 시 데이터가 복구됩니다.
- 데이터 위치: `../../data/redis/data`

### 백업 및 복원
```bash
# 데이터 백업
docker exec redis redis-cli -a new1234! BGSAVE

# 백업 파일 확인
docker exec redis ls -la /data/
```

## 모니터링

### Redis 정보 확인
```bash
# 서버 정보
docker exec redis redis-cli -a new1234! INFO

# 메모리 사용량
docker exec redis redis-cli -a new1234! INFO memory

# 클라이언트 연결 정보
docker exec redis redis-cli -a new1234! CLIENT LIST
```

### 성능 모니터링
```bash
# 실시간 명령어 모니터링
docker exec redis redis-cli -a new1234! MONITOR

# 느린 쿼리 로그
docker exec redis redis-cli -a new1234! SLOWLOG GET 10
```

## 문제 해결

### 컨테이너가 시작되지 않는 경우
```bash
docker-compose logs redis
```

### 연결이 안 되는 경우
```bash
# 컨테이너 상태 확인
docker-compose ps

# Redis 프로세스 확인
docker exec redis ps aux | grep redis

# 포트 확인
docker exec redis netstat -tlnp
```

### 메모리 부족 문제
```bash
# 메모리 사용량 확인
docker exec redis redis-cli -a new1234! INFO memory

# 메모리 정리
docker exec redis redis-cli -a new1234! FLUSHALL
```

## 보안 설정

### 비밀번호 변경
```bash
# Redis 설정 파일에서 비밀번호 변경
# docker-compose.yml의 --requirepass 옵션 수정
```

### 네트워크 보안
- 기본적으로 모든 IP에서 접근 가능
- 프로덕션 환경에서는 방화벽 설정 필요

## 개발 환경 팁

### Redis Insight (GUI 도구)
- Redis 데이터를 시각적으로 관리할 수 있는 웹 기반 도구
- https://redis.com/redis-enterprise/redis-insight/

### Redis Commander (웹 클라이언트)
```bash
# Redis Commander 컨테이너 추가
docker run --rm -p 8081:8081 rediscommander/redis-commander --redis-host localhost --redis-port 6379 --redis-password new1234!
```

---

*이 문서는 Cursor AI가 생성했습니다.*

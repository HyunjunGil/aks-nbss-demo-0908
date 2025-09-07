# Kafka Docker Setup

이 문서는 로컬 Docker 환경에서 Apache Kafka를 설치하고 설정하는 방법을 설명합니다.

## 개요

- **Kafka 버전**: 7.4.0 (Confluent Platform)
- **Zookeeper 버전**: 7.4.0 (Confluent Platform)
- **Kafka 포트**: 29092 (외부 접속용)
- **Zookeeper 포트**: 2181
- **타임존**: Asia/Seoul

## 아키텍처

```
┌─────────────┐    ┌─────────────┐
│  Zookeeper  │    │    Kafka    │
│   Port:2181 │    │  Port:29092 │
└─────────────┘    └─────────────┘
```

## 설치 및 실행

### 1. 컨테이너 시작
```bash
cd docker/kafka
docker-compose up -d
```

### 2. 컨테이너 상태 확인
```bash
docker-compose ps
```

### 3. 서비스 상태 확인
```bash
# Zookeeper 상태 확인
docker exec zookeeper echo ruok | nc localhost 2181

# Kafka 상태 확인
docker exec kafka kafka-topics --bootstrap-server localhost:9092 --list
```

## Topic 관리

### Topic 생성
```bash
docker exec kafka bash -c "kafka-topics --bootstrap-server kafka:9092 --create --topic mininbss-orders-topic --partitions 1 --replication-factor 1"
```

### Topic 목록 확인
```bash
docker exec kafka bash -c "kafka-topics --bootstrap-server kafka:9092 --list"
```

### Topic 상세 정보 확인
```bash
docker exec kafka bash -c "kafka-topics --bootstrap-server kafka:9092 --describe --topic mininbss-orders-topic"
```

### Topic 삭제
```bash
docker exec kafka bash -c "kafka-topics --bootstrap-server kafka:9092 --delete --topic mininbss-orders-topic"
```

## 메시지 생산 및 소비

### 메시지 생산 (Producer)
```bash
# 단일 메시지 생산
docker exec kafka bash -c "echo 'test message' | kafka-console-producer --bootstrap-server kafka:9092 --topic mininbss-orders-topic"

# 대화형 생산자
docker exec -it kafka bash -c "kafka-console-producer --bootstrap-server kafka:9092 --topic mininbss-orders-topic"
```

### 메시지 소비 (Consumer)
```bash
# 처음부터 메시지 소비
docker exec kafka bash -c "kafka-console-consumer --bootstrap-server kafka:9092 --topic mininbss-orders-topic --from-beginning"

# 실시간 메시지 소비
docker exec kafka bash -c "kafka-console-consumer --bootstrap-server kafka:9092 --topic mininbss-orders-topic"

# 특정 개수만큼 메시지 소비
docker exec kafka bash -c "kafka-console-consumer --bootstrap-server kafka:9092 --topic mininbss-orders-topic --from-beginning --max-messages 5"
```

## 설정 파일

### docker-compose.yml
- **Zookeeper**: 분산 조정 서비스
- **Kafka**: 메시지 브로커
- **볼륨 마운트**: 데이터 영속성을 위한 호스트 디렉토리 연결
- **헬스체크**: 서비스 상태 모니터링

### kafka.sh
- Topic 생성 및 확인을 위한 스크립트
- 기본 설정으로 `mininbss-orders-topic` 생성

## 연결 정보

### 내부 연결 (컨테이너 간)
- **Kafka**: `kafka:9092`
- **Zookeeper**: `zookeeper:2181`

### 외부 연결 (호스트에서)
- **Kafka**: `localhost:29092`
- **Zookeeper**: `localhost:2181`

## 데이터 영속성

- **Kafka 데이터**: `../../data/kafka`
- **Zookeeper 데이터**: `../../data/zookeeper`

## 주의사항

1. **의존성**: Kafka는 Zookeeper에 의존하므로 Zookeeper가 먼저 시작됩니다.
2. **Topic 자동 생성**: `KAFKA_AUTO_CREATE_TOPICS_ENABLE: "false"`로 설정되어 있어 수동으로 Topic을 생성해야 합니다.
3. **단일 브로커**: 개발 환경용으로 단일 브로커로 구성되어 있습니다.
4. **복제 팩터**: 단일 브로커이므로 복제 팩터는 1로 설정됩니다.

## 문제 해결

### 컨테이너가 시작되지 않는 경우
```bash
docker-compose logs zookeeper
docker-compose logs kafka
```

### Topic 생성이 안 되는 경우
```bash
# Kafka 브로커 상태 확인
docker exec kafka kafka-broker-api-versions --bootstrap-server localhost:9092
```

### 메시지 전송이 안 되는 경우
```bash
# Topic 존재 여부 확인
docker exec kafka kafka-topics --bootstrap-server kafka:9092 --list

# Topic 상세 정보 확인
docker exec kafka kafka-topics --bootstrap-server kafka:9092 --describe --topic mininbss-orders-topic
```

## 모니터링

### Consumer Group 확인
```bash
docker exec kafka bash -c "kafka-consumer-groups --bootstrap-server kafka:9092 --list"
```

### Consumer Group 상세 정보
```bash
docker exec kafka bash -c "kafka-consumer-groups --bootstrap-server kafka:9092 --describe --group [group-name]"
```

---

*이 문서는 Cursor AI가 생성했습니다.*

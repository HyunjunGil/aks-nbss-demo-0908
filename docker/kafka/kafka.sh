# topic 생성
kafka-topics --bootstrap-server kafka:9092 --create --topic mininbss-orders-topic --partitions 1 --replication-factor 1

# topic 확인
kafka-topics --bootstrap-server kafka:9092 --list


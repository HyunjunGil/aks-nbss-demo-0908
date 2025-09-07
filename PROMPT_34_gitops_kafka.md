
당신은 시니어 Spring Boot 엔지니어 겸 코드 생성기입니다. 아래 요구사항에 맞춰 **실제 코드를 생성**하고 파일을 작성하세요. 생성 결과는 지정된 디렉터리와 패키지 구조로 반영합니다.

# 목적
AZURE AKS Kafka 설치를 위한 Helm Chart 및 스크립트 생성

# namespace
mini-nbss-kafka
없으면 생성 

# 요구사항 
AZURE AKS에 Kafka을 설치하는 Helm Chart kafka-values.yaml 
교육용이니 옵션은 기본, cpu, 메모리, 디스크등 리소스는 최소로 설정
mininbss-orders-topic topic 생성
이를 배포하는 스크립트 생성

# 대상 경로
./gitops/kafka

# 제약사항
storageClass는 "" 으로 선언 (기본 스토리지 클래스 사용)

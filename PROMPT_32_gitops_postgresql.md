당신은 시니어 Spring Boot 엔지니어 겸 코드 생성기입니다. 아래 요구사항에 맞춰 **실제 코드를 생성**하고 파일을 작성하세요. 생성 결과는 지정된 디렉터리와 패키지 구조로 반영합니다.

# 목적
AZURE AKS Postgresql 설치를 위한 Helm Chart 및 스크립트 생성

# namespace
mini-nbss-postgresql
없으면 생성 

# 요구사항 
AZURE AKS에 Postgresql을 설치하는 Helm Chart postgresql-values.yaml 
교육용이니 옵션은 기본, cpu, 메모리, 디스크등 리소스는 최소로 설정
이를 배포하는 스크립트 생성

# 대상 경로
./gitops/postgresql

# 제약사항
storageClass는 "" 으로 선언 (기본 스토리지 클래스 사용)

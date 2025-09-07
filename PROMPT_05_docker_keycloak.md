# 목적
로컬 Docker에 Keycloak 설치

# DB 접속 정보
jdbc:postgresql://localhost:5432/keycloak
keycloak / new1234!

# 요구사항 - Keycloak 설치
./docker/keycloak/docker-compose.yml 로 설치하고 
keycloak admin 페이지가 정상 기동되어 있는지 확인

# 요구사항 
REST API를 사용하여 다음과 같이 Keycloak 설정
./docker/keycloak/README.md 작성, 기존에 있다면 삭제하고 새로 작성, Cursor가 생성했다고 기술

# 요구사항 - Realm 생성
Realm: mininbss
표시명: Mini NBSS
상태: 활성화됨

# 요구사항 - 사용자 생성
1. ord
email: ord@kt.com
name: Kim Order
password: new1234!

2. bill
email: bcc@kt.com
name: Lee Billing
password: new1234!

3. b2c
email: b2c@kt.com
name: Park Crm
password: new1234!

4. rds
email: rds@kt.com
name: Choi Rds
password: new1234!

# 요구사항 - 클라이언트 생성
1. backend
Client ID: backend
Name: BackEnd
bearerOnly: true
standardFlowEnabled: false
implicitFlowEnabled: false
directAccessGrantsEnabled: false

2. apigw
Client ID: apigw
Name: API Gateway
publicClient: false
redirectUris: ["http://localhost:8080/login/oauth2/code/keycloak"]
baseUrl: http://localhost:8080
standardFlowEnabled: true
serviceAccountsEnabled: false

3. frontend
Client ID: frontend
Name: FrontEnd
publicClient: true
Valid redirect URIs: ["http://localhost:3000/callback", "http://localhost:3000/silent-check-sso.html", "http://localhost:3000/*"]
webOrigins: ["http://localhost:3000"]
baseUrl: http://localhost:3000
standardFlowEnabled: true
implicitFlowEnabled: false

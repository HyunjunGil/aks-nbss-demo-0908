# 목적
로컬 Docker에 PostgreSql 설치

# 요구사항
./docker/postgres/docker-compose.yml 로 설치하고 
./docker/postgres/init/00-create-dbs-and-users.sql 에 정의된 
usr4 계정으로 접속하여 ./docker/postgres/ddl/usr4.ddl 실행하여 테이블을 생성한다.
./docker/postgres/README.md 작성, 기존에 있다면 삭제하고 새로 작성, Cursor가 생성했다고 기술

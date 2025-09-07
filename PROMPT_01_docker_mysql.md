# 목적
로컬 Docker에 Mysql 설치

# 요구사항
./docker/mysql/docker-compose.yml 로 설치하고 
./docker/mysql/init/01-init-all.sh 에 정의된 접속계정으로 하나씩 접속한 후
./docker/mysql/init/ddl 에 정의된 계정별 테이블이 정상 생성되어 있는지 확인
./docker/mysql/README.md 작성, 기존에 있다면 삭제하고 새로 작성, Cursor가 생성했다고 기술

# 제약사항
mysql 캐릭터셋을 확인해서 ddl 실행시 한글이 깨지지 않게 할것
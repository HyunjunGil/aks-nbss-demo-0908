# 목적
Customer 정보 생성

# 공통 요구사항, 제약사항
PROMPT_00_COMMON.md

# DB 접속 정보
jdbc:mysql://localhost:3306/mininbss1
usr1 / new1234!

# 요구사항 - 데이터 수집
./docker/mysql/init/ddl/usr1.ddl 에 정의된 테이블 특성에 맞게
name 은 한국인의 보편적인 이름에서 선정
birthday 는 19700101 ~ 20101231 범위에서 선정
email 은 과일.색상@도시.com 을 조합하여 영어로 선정
정보가 중복되지 않게 100개를 생성한다.
테이블명.sql로 명명하여 ./collect/customer 아래에 저장한다.
만약 ./collect/customer 에 테이블명.sql이 있으면 해당 테이블은 데이터 수집 skip

# 요구사항 - 데이터 저장
./collect/customer 에 sql을 모두 실행하여 데이터를 저장한다.

# 요구사항 - README.md
./collect/customer/README.md 작성, 기존에 있다면 삭제하고 새로 작성, Cursor가 생성했다고 기술

# 제약사항
mysql 캐릭터셋을 확인해서 한글이 깨지지 않게 할것
테이블 스키마를 변경하지 말것
작업이 완료되면 작업을 위해 만들었던 파일은 제거할 것
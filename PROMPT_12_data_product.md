# 목적
Product 정보 생성

# DB 접속 정보
jdbc:mysql://localhost:3306/mininbss2
usr2 / new1234!

# 요구사항 - 데이터 수집
./mysql/init/ddl/usr2.ddl 에 정의된 테이블 특성에 맞게
통신사 kt 에 접속하여 디바이스 50개, 요금 70개, 부가서비스 100개 데이터를 수집하여 
url : https://www.kt.com/
테이블명.sql로 명명하여 ./collect/product 아래에 저장한다.
만약 ./collect/product 에 테이블명.sql이 있으면 해당 테이블은 데이터 수집 skip

# 요구사항 - 데이터 저장
./collect/prodcut 에 sql을 모두 실행하여 데이터를 저장한다.

# 요구사항 - README.md
./collect/prodcut/README.md 작성, 기존에 있다면 삭제하고 새로 작성, Cursor가 생성했다고 기술

# 제약사항
mysql 캐릭터셋을 확인해서 한글이 깨지지 않게 할것
테이블 스키마를 변경하지 말것
작업이 완료되면 작업을 위해 만들었던 파일은 제거할 것

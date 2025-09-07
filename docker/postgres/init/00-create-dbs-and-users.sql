-- mininbss4 DB/계정
CREATE ROLE usr4 LOGIN PASSWORD 'new1234!';
CREATE DATABASE mininbss4 OWNER usr4;
ALTER DATABASE mininbss4 SET timezone TO 'Asia/Seoul';

-- keycloak DB/계정
CREATE ROLE keycloak LOGIN PASSWORD 'new1234!';
CREATE DATABASE keycloak OWNER keycloak;
ALTER DATABASE keycloak SET timezone TO 'Asia/Seoul';

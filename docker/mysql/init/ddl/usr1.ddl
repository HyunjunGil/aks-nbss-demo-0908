-- 1) 고객
CREATE TABLE customer (
  id            BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '고객 PK',
  name          VARCHAR(100) NOT NULL COMMENT '고객 이름',
  birthday      VARCHAR(8)   NOT NULL COMMENT '생년월일',
  email         VARCHAR(100) NULL COMMENT '이메일 주소',
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  KEY idx_customer_name (name),
  KEY idx_customer_birthday (birthday),
  KEY idx_customer_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='고객 정보';
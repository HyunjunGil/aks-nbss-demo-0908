
-- 5) 주문
CREATE TABLE orders (
  id                   BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '주문 PK',
  phone_number         VARCHAR(20)  NOT NULL COMMENT '전화번호(숫자/하이픈)',
  order_no             VARCHAR(64)  NOT NULL COMMENT '주문번호(비즈니스 키, 예: ORD-YYYYMMDD-000001)',
  customer_id          BIGINT       NOT NULL COMMENT '고객 ID',
  plan_code            VARCHAR(50)  NOT NULL COMMENT '요금제 코드(참조용 문자열)',
  device_code          VARCHAR(50)  NULL COMMENT '기기 코드(옵션, 참조용 문자열)',
  addon_service_codes  TEXT         NULL COMMENT '부가서비스 코드 리스트(쉼표 구분: code1,code2,...)',
  quantity             INT          NOT NULL DEFAULT 1 COMMENT '주문 수량',
  submitter_sub        VARCHAR(36)  NULL COMMENT '접수자 Keycloak Subject(UUID)',
  requested_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '주문 접수일시',
  UNIQUE KEY uk_orders_order_no (order_no),
  KEY idx_orders_phone_number (phone_number),
  KEY idx_orders_customer_id (customer_id),
  KEY idx_orders_plan_code (plan_code),
  KEY idx_orders_device_code (device_code),
  KEY idx_orders_submitter (submitter_sub)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='주문 정보';

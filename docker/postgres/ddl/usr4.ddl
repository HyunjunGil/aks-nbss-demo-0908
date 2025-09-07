-- 6) 계약
CREATE TABLE contract (
  id              BIGSERIAL PRIMARY KEY,                          -- PostgreSQL은 AUTO_INCREMENT 대신 BIGSERIAL 사용
  order_id        BIGINT       NOT NULL,                          -- 주문 ID
  customer_id     BIGINT       NOT NULL,                          -- 고객 ID
  created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP -- 등록일시
);

-- 인덱스는 별도 선언 (Postgres는 KEY 키워드 대신 CREATE INDEX)
CREATE INDEX idx_contract_order_id ON contract(order_id);
CREATE INDEX idx_contract_customer_id ON contract(customer_id);

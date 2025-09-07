-- Contract Backend MS PostgreSQL Database Schema
-- Database: mininbss4
-- User: usr4

-- 계약 테이블
CREATE TABLE IF NOT EXISTS contracts (
    id BIGSERIAL PRIMARY KEY,
    contract_number VARCHAR(50) UNIQUE NOT NULL,
    customer_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    contract_type VARCHAR(50) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'DRAFT',
    contract_amount DECIMAL(10,2) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100),
    updated_by VARCHAR(100)
);

-- 계약 상품 테이블
CREATE TABLE IF NOT EXISTS contract_items (
    id BIGSERIAL PRIMARY KEY,
    contract_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INTEGER NOT NULL DEFAULT 1,
    unit_price DECIMAL(10,2) NOT NULL,
    total_price DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (contract_id) REFERENCES contracts(id) ON DELETE CASCADE
);

-- 계약 상태 이력 테이블
CREATE TABLE IF NOT EXISTS contract_status_history (
    id BIGSERIAL PRIMARY KEY,
    contract_id BIGINT NOT NULL,
    old_status VARCHAR(50),
    new_status VARCHAR(50) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    changed_by VARCHAR(100),
    reason TEXT,
    FOREIGN KEY (contract_id) REFERENCES contracts(id) ON DELETE CASCADE
);

-- 계약 결제 테이블
CREATE TABLE IF NOT EXISTS contract_payments (
    id BIGSERIAL PRIMARY KEY,
    contract_id BIGINT NOT NULL,
    payment_amount DECIMAL(10,2) NOT NULL,
    payment_date DATE NOT NULL,
    payment_method VARCHAR(50),
    payment_status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    transaction_id VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (contract_id) REFERENCES contracts(id) ON DELETE CASCADE
);

-- 계약 문서 테이블
CREATE TABLE IF NOT EXISTS contract_documents (
    id BIGSERIAL PRIMARY KEY,
    contract_id BIGINT NOT NULL,
    document_type VARCHAR(50) NOT NULL,
    document_name VARCHAR(255) NOT NULL,
    file_path VARCHAR(500),
    file_size BIGINT,
    mime_type VARCHAR(100),
    uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    uploaded_by VARCHAR(100),
    FOREIGN KEY (contract_id) REFERENCES contracts(id) ON DELETE CASCADE
);

-- 인덱스 생성
CREATE INDEX IF NOT EXISTS idx_contracts_customer_id ON contracts(customer_id);
CREATE INDEX IF NOT EXISTS idx_contracts_product_id ON contracts(product_id);
CREATE INDEX IF NOT EXISTS idx_contracts_status ON contracts(status);
CREATE INDEX IF NOT EXISTS idx_contracts_contract_number ON contracts(contract_number);
CREATE INDEX IF NOT EXISTS idx_contract_items_contract_id ON contract_items(contract_id);
CREATE INDEX IF NOT EXISTS idx_contract_status_history_contract_id ON contract_status_history(contract_id);
CREATE INDEX IF NOT EXISTS idx_contract_payments_contract_id ON contract_payments(contract_id);
CREATE INDEX IF NOT EXISTS idx_contract_documents_contract_id ON contract_documents(contract_id);

-- 시퀀스 확인
CREATE SEQUENCE IF NOT EXISTS contracts_id_seq;
CREATE SEQUENCE IF NOT EXISTS contract_items_id_seq;
CREATE SEQUENCE IF NOT EXISTS contract_status_history_id_seq;
CREATE SEQUENCE IF NOT EXISTS contract_payments_id_seq;
CREATE SEQUENCE IF NOT EXISTS contract_documents_id_seq;

-- 샘플 데이터 삽입 (테스트용)
INSERT INTO contracts (contract_number, customer_id, product_id, contract_type, status, contract_amount, start_date, end_date, created_by) VALUES
('CTR-2024-001', 1, 1, 'SERVICE', 'ACTIVE', 99.99, '2024-01-01', '2024-12-31', 'system'),
('CTR-2024-002', 2, 2, 'PRODUCT', 'DRAFT', 199.99, '2024-01-15', '2024-12-31', 'system'),
('CTR-2024-003', 3, 3, 'BUNDLE', 'ACTIVE', 299.99, '2024-02-01', '2024-12-31', 'system')
ON CONFLICT (contract_number) DO NOTHING;

INSERT INTO contract_items (contract_id, product_id, quantity, unit_price, total_price) VALUES
(1, 1, 1, 99.99, 99.99),
(2, 2, 1, 199.99, 199.99),
(3, 3, 1, 299.99, 299.99)
ON CONFLICT DO NOTHING;

-- 뷰 생성
CREATE OR REPLACE VIEW contract_summary AS
SELECT 
    c.id,
    c.contract_number,
    c.customer_id,
    c.product_id,
    c.contract_type,
    c.status,
    c.contract_amount,
    c.start_date,
    c.end_date,
    c.created_at,
    COUNT(ci.id) as item_count,
    SUM(ci.total_price) as total_items_price
FROM contracts c
LEFT JOIN contract_items ci ON c.id = ci.contract_id
GROUP BY c.id, c.contract_number, c.customer_id, c.product_id, c.contract_type, c.status, c.contract_amount, c.start_date, c.end_date, c.created_at;

-- 함수 생성
CREATE OR REPLACE FUNCTION update_contract_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 트리거 생성
CREATE TRIGGER trigger_update_contracts_updated_at
    BEFORE UPDATE ON contracts
    FOR EACH ROW
    EXECUTE FUNCTION update_contract_updated_at();

CREATE TRIGGER trigger_update_contract_items_updated_at
    BEFORE UPDATE ON contract_items
    FOR EACH ROW
    EXECUTE FUNCTION update_contract_updated_at();

CREATE TRIGGER trigger_update_contract_payments_updated_at
    BEFORE UPDATE ON contract_payments
    FOR EACH ROW
    EXECUTE FUNCTION update_contract_updated_at();

-- 권한 설정
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO usr4;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO usr4;
GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public TO usr4;

-- 테이블 정보 출력
\dt+ contracts*
\dv+ contract_summary

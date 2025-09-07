-- 2) 요금제 상품
CREATE TABLE plan_product (
  id            BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '요금제 상품 PK',
  plan_code     VARCHAR(50)  NOT NULL COMMENT '요금제 코드(비즈니스 키)',
  name          VARCHAR(120) NOT NULL COMMENT '요금제명',
  description   VARCHAR(500) NULL COMMENT '요금제 설명',
  monthly_fee   INT          NOT NULL COMMENT '월 요금(원)',
  status        VARCHAR(30)  NOT NULL DEFAULT 'ACTIVE' COMMENT '상태값 예: ACTIVE/INACTIVE',
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  updated_at    DATETIME     NULL     ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시',
  UNIQUE KEY uk_plan_code (plan_code),
  KEY idx_plan_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='요금제 상품 정보';

-- 3) 부가서비스 상품
CREATE TABLE addon_service_product (
  id             BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '부가서비스 상품 PK',
  service_code   VARCHAR(50)  NOT NULL COMMENT '부가서비스 코드(비즈니스 키)',
  name           VARCHAR(120) NOT NULL COMMENT '부가서비스명',
  description    VARCHAR(500) NULL COMMENT '부가서비스 설명',
  monthly_fee    INT          NOT NULL COMMENT '월 요금(원)',
  status         VARCHAR(30)  NOT NULL DEFAULT 'ACTIVE' COMMENT '상태값 예: ACTIVE/INACTIVE',
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  updated_at     DATETIME     NULL     ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시',
  UNIQUE KEY uk_addon_service_code (service_code),
  KEY idx_addon_service_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='부가서비스 상품 정보';

-- 4) 기기
CREATE TABLE device (
  id             BIGINT AUTO_INCREMENT PRIMARY KEY COMMENT '기기 PK',
  device_code    VARCHAR(50)  NOT NULL COMMENT '기기 코드(비즈니스 키)',
  name           VARCHAR(120) NOT NULL COMMENT '기기명',
  model          VARCHAR(120) NULL COMMENT '모델명',
  manufacturer   VARCHAR(120) NULL COMMENT '제조사',
  price          INT          NOT NULL COMMENT '출고가(원)',
  status         VARCHAR(30)  NOT NULL DEFAULT 'ACTIVE' COMMENT '상태값 예: ACTIVE/INACTIVE',
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '등록일시',
  updated_at     DATETIME     NULL     ON UPDATE CURRENT_TIMESTAMP COMMENT '수정일시',
  UNIQUE KEY uk_device_code (device_code),
  KEY idx_device_status (status),
  KEY idx_device_manufacturer (manufacturer)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='기기 정보';

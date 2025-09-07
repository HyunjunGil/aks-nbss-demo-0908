package com.kt.mininbss.product.payload;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * 상품 이벤트 페이로드 클래스
 * 이벤트/비동기 메시지 모델용 플레이스홀더
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ProductEventPayload {

    private Long productId;
    private String productType; // PLAN, SERVICE, PHONE
    private String eventType; // CREATED, UPDATED, DELETED
    private String productName;
    private String productCode;
    private LocalDateTime timestamp;
    private String source;
}

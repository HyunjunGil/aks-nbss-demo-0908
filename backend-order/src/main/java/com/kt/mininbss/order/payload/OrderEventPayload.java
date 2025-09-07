package com.kt.mininbss.order.payload;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * 주문 이벤트 페이로드 클래스
 * Kafka 메시지 발행용
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class OrderEventPayload {

    private Long orderId;
    private Long customerId;
    private String orderNo;
    private String phoneNumber;
    private String eventType; // CREATED, UPDATED, CANCELLED
    private LocalDateTime timestamp;
    private String source;
}

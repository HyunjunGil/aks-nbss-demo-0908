package com.kt.mininbss.contract.payload;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * 계약 이벤트 페이로드 클래스
 * 이벤트/비동기 메시지 모델용 플레이스홀더
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ContractEventPayload {

    private Long contractId;
    private Long orderId;
    private Long customerId;
    private String eventType; // CREATED, UPDATED, CANCELLED
    private LocalDateTime timestamp;
    private String source;
}

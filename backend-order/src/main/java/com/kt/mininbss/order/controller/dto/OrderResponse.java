package com.kt.mininbss.order.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 주문 응답 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "주문 응답")
public class OrderResponse {

    @Schema(description = "주문 ID", example = "1")
    private Long id;

    @Schema(description = "전화번호", example = "010-1234-5678")
    private String phoneNumber;

    @Schema(description = "주문번호", example = "ORD-20240830-000001")
    private String orderNo;

    @Schema(description = "고객 ID", example = "1")
    private Long customerId;

    @Schema(description = "요금제 코드", example = "PLAN001")
    private String planCode;

    @Schema(description = "기기 코드", example = "DEV001")
    private String deviceCode;

    @Schema(description = "부가서비스 코드 리스트", example = "[\"SVC001\", \"SVC002\"]")
    private List<String> addonServiceCodes;

    @Schema(description = "주문 수량", example = "1")
    private Integer quantity;

    @Schema(description = "접수자 Keycloak Subject(UUID)", example = "550e8400-e29b-41d4-a716-446655440000")
    private String submitterSub;

    @Schema(description = "주문 접수일시", example = "2024-08-30T10:30:00")
    private LocalDateTime requestedAt;
}

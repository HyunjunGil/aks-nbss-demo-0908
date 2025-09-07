package com.kt.mininbss.contract.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * 계약 응답 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "계약 응답")
public class ContractResponse {

    @Schema(description = "계약 ID", example = "123")
    private Long id;

    @Schema(description = "주문 ID", example = "456")
    private Long orderId;

    @Schema(description = "고객 ID", example = "789")
    private Long customerId;

    @Schema(description = "생성일시", example = "2024-01-01T10:00:00")
    private LocalDateTime createdAt;
}

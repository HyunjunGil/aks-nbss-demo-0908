package com.kt.mininbss.contract.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import jakarta.validation.constraints.NotNull;

/**
 * 계약 변경 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "계약 변경 요청")
public class ContractUpdateRequest {

    @NotNull(message = "계약 ID는 필수입니다")
    @Schema(description = "계약 ID", example = "123")
    private Long contractId;

    @Schema(description = "주문 ID (선택사항)", example = "456")
    private Long orderId;

    @Schema(description = "고객 ID (선택사항)", example = "789")
    private Long customerId;
}

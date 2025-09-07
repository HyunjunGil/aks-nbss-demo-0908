package com.kt.mininbss.contract.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import jakarta.validation.constraints.NotNull;

/**
 * 계약 생성 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "계약 생성 요청")
public class ContractCreateRequest {

    @NotNull(message = "주문 ID는 필수입니다")
    @Schema(description = "주문 ID", example = "456")
    private Long orderId;

    @NotNull(message = "고객 ID는 필수입니다")
    @Schema(description = "고객 ID", example = "789")
    private Long customerId;
}

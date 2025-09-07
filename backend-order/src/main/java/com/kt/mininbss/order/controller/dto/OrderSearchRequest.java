package com.kt.mininbss.order.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 주문 검색 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "주문 검색 요청")
public class OrderSearchRequest {

    @Schema(description = "주문 ID", example = "123", required = true)
    @NotNull(message = "주문 ID는 필수입니다")
    private Long orderId;
}

package com.kt.mininbss.order.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 주문 생성 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "주문 생성 요청")
public class OrderCreateRequest {

    @Schema(description = "전화번호", example = "010-1234-5678", required = true)
    @NotBlank(message = "전화번호는 필수입니다")
    private String phoneNumber;

    @Schema(description = "고객 ID", example = "1", required = true)
    @NotNull(message = "고객 ID는 필수입니다")
    private Long customerId;

    @Schema(description = "요금제 코드", example = "PLAN001", required = true)
    @NotBlank(message = "요금제 코드는 필수입니다")
    private String planCode;

    @Schema(description = "기기 코드", example = "DEV001")
    private String deviceCode;

    @Schema(description = "부가서비스 코드 리스트", example = "[\"SVC001\", \"SVC002\"]")
    private List<String> addonServiceCodes;

    @Schema(description = "주문 수량", example = "1")
    private Integer quantity;

    @Schema(description = "접수자 Keycloak Subject(UUID)", example = "550e8400-e29b-41d4-a716-446655440000")
    private String submitterSub;
}

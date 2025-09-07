package com.kt.mininbss.customer.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 고객 수정 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "고객 수정 요청")
public class CustomerUpdateRequest {

    @Schema(description = "고객 ID", example = "1", required = true)
    @NotNull(message = "고객 ID는 필수입니다")
    private Long customerId;

    @Schema(description = "고객 이름", example = "김철수")
    private String name;

    @Schema(description = "생년월일 (YYYYMMDD)", example = "19850315")
    private String birthDate;

    @Schema(description = "이메일 주소", example = "apple.blue@seoul.com")
    private String email;
}

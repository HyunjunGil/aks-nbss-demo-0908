package com.kt.mininbss.customer.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 고객 생성 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "고객 생성 요청")
public class CustomerCreateRequest {

    @Schema(description = "고객 이름", example = "김철수", required = true)
    @NotBlank(message = "고객명은 필수입니다")
    private String name;

    @Schema(description = "생년월일 (YYYYMMDD)", example = "19850315", required = true)
    @NotBlank(message = "생년월일은 필수입니다")
    private String birthDate;

    @Schema(description = "이메일 주소", example = "apple.blue@seoul.com")
    private String email;
}

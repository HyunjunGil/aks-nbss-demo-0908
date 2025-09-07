package com.kt.mininbss.product.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 핸드폰 검색 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "핸드폰 검색 요청")
public class PhoneSearchRequest {

    @Schema(description = "검색 키워드", example = "갤럭시", required = true)
    @NotBlank(message = "검색 키워드는 필수입니다")
    private String keyword;
}

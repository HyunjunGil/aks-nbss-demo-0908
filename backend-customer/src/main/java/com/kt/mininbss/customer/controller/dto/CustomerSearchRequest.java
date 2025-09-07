package com.kt.mininbss.customer.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 고객 검색 요청 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "고객 검색 요청")
public class CustomerSearchRequest {

    @Schema(description = "검색 키워드", example = "김", required = true)
    @NotBlank(message = "검색 키워드는 필수입니다")
    private String keyword;
}

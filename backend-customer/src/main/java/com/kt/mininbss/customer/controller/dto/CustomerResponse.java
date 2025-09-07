package com.kt.mininbss.customer.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * 고객 응답 DTO
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "고객 응답")
public class CustomerResponse {

    @Schema(description = "고객 ID", example = "1")
    private Long id;

    @Schema(description = "고객 이름", example = "김철수")
    private String name;

    @Schema(description = "생년월일", example = "19850315")
    private String birthday;

    @Schema(description = "이메일 주소", example = "apple.blue@seoul.com")
    private String email;

    @Schema(description = "등록일시", example = "2024-01-15T10:30:00")
    private LocalDateTime createdAt;
}

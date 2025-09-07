package com.kt.mininbss.product.controller.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * 상품 응답 DTO (공통)
 * 
 * @author Cursor AI
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "상품 응답")
public class ProductResponse {

    @Schema(description = "상품 ID", example = "1")
    private Long id;

    @Schema(description = "상품 코드", example = "PLAN001")
    private String code;

    @Schema(description = "상품명", example = "KT 5G 슬림")
    private String name;

    @Schema(description = "상품 설명", example = "기본 5G 요금제로 데이터 1GB 제공")
    private String description;

    @Schema(description = "월 요금/출고가", example = "22000")
    private Integer price;

    @Schema(description = "상태", example = "ACTIVE")
    private String status;

    @Schema(description = "등록일시", example = "2024-01-15T10:30:00")
    private LocalDateTime createdAt;

    @Schema(description = "수정일시", example = "2024-01-15T10:30:00")
    private LocalDateTime updatedAt;

    // 기기(핸드폰) 전용 필드
    @Schema(description = "모델명", example = "SM-S928N")
    private String model;

    @Schema(description = "제조사", example = "Samsung")
    private String manufacturer;
}

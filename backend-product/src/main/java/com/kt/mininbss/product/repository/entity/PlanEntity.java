package com.kt.mininbss.product.repository.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Comment;

import java.time.LocalDateTime;

/**
 * 요금제 상품 엔티티
 * usr2.ddl의 plan_product 테이블과 1:1 매핑
 * 
 * @author Cursor AI
 */
@Entity
@Table(name = "plan_product")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PlanEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id")
    @Comment("요금제 상품 PK")
    private Long id;

    @Column(name = "plan_code", nullable = false, length = 50, unique = true)
    @Comment("요금제 코드(비즈니스 키)")
    private String planCode;

    @Column(name = "name", nullable = false, length = 120)
    @Comment("요금제명")
    private String name;

    @Column(name = "description", length = 500)
    @Comment("요금제 설명")
    private String description;

    @Column(name = "monthly_fee", nullable = false)
    @Comment("월 요금(원)")
    private Integer monthlyFee;

    @Column(name = "status", nullable = false, length = 30)
    @Comment("상태값 예: ACTIVE/INACTIVE")
    private String status;

    @Column(name = "created_at", nullable = false)
    @Comment("등록일시")
    private LocalDateTime createdAt;

    @Column(name = "updated_at")
    @Comment("수정일시")
    private LocalDateTime updatedAt;

    @PrePersist
    protected void onCreate() {
        if (createdAt == null) {
            createdAt = LocalDateTime.now();
        }
        if (status == null) {
            status = "ACTIVE";
        }
    }

    @PreUpdate
    protected void onUpdate() {
        updatedAt = LocalDateTime.now();
    }
}

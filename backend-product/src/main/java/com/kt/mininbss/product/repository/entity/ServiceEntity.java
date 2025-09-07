package com.kt.mininbss.product.repository.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Comment;

import java.time.LocalDateTime;

/**
 * 부가서비스 상품 엔티티
 * usr2.ddl의 addon_service_product 테이블과 1:1 매핑
 * 
 * @author Cursor AI
 */
@Entity
@Table(name = "addon_service_product")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ServiceEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id")
    @Comment("부가서비스 상품 PK")
    private Long id;

    @Column(name = "service_code", nullable = false, length = 50, unique = true)
    @Comment("부가서비스 코드(비즈니스 키)")
    private String serviceCode;

    @Column(name = "name", nullable = false, length = 120)
    @Comment("부가서비스명")
    private String name;

    @Column(name = "description", length = 500)
    @Comment("부가서비스 설명")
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

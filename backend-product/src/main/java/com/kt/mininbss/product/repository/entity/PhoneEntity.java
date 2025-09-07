package com.kt.mininbss.product.repository.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Comment;

import java.time.LocalDateTime;

/**
 * 기기(핸드폰) 엔티티
 * usr2.ddl의 device 테이블과 1:1 매핑
 * 
 * @author Cursor AI
 */
@Entity
@Table(name = "device")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PhoneEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id")
    @Comment("기기 PK")
    private Long id;

    @Column(name = "device_code", nullable = false, length = 50, unique = true)
    @Comment("기기 코드(비즈니스 키)")
    private String deviceCode;

    @Column(name = "name", nullable = false, length = 120)
    @Comment("기기명")
    private String name;

    @Column(name = "model", length = 120)
    @Comment("모델명")
    private String model;

    @Column(name = "manufacturer", length = 120)
    @Comment("제조사")
    private String manufacturer;

    @Column(name = "price", nullable = false)
    @Comment("출고가(원)")
    private Integer price;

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

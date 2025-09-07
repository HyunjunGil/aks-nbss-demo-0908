package com.kt.mininbss.customer.repository.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Comment;

import java.time.LocalDateTime;

/**
 * 고객 정보 엔티티
 * usr1.ddl의 customer 테이블과 1:1 매핑
 * 
 * @author Cursor AI
 */
@Entity
@Table(name = "customer")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CustomerEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id")
    @Comment("고객 PK")
    private Long id;

    @Column(name = "name", nullable = false, length = 100)
    @Comment("고객 이름")
    private String name;

    @Column(name = "birthday", nullable = false, length = 8)
    @Comment("생년월일")
    private String birthday;

    @Column(name = "email", length = 100)
    @Comment("이메일 주소")
    private String email;

    @Column(name = "created_at", nullable = false)
    @Comment("등록일시")
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        if (createdAt == null) {
            createdAt = LocalDateTime.now();
        }
    }
}

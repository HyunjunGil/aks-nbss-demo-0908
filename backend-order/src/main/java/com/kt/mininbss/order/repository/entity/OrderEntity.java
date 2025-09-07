package com.kt.mininbss.order.repository.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Comment;

import java.time.LocalDateTime;

/**
 * 주문 엔티티
 * usr3.ddl의 orders 테이블과 1:1 매핑
 * 
 * @author Cursor AI
 */
@Entity
@Table(name = "orders")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class OrderEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id")
    @Comment("주문 PK")
    private Long id;

    @Column(name = "phone_number", nullable = false, length = 20)
    @Comment("전화번호(숫자/하이픈)")
    private String phoneNumber;

    @Column(name = "order_no", nullable = false, length = 64, unique = true)
    @Comment("주문번호(비즈니스 키, 예: ORD-YYYYMMDD-000001)")
    private String orderNo;

    @Column(name = "customer_id", nullable = false)
    @Comment("고객 ID")
    private Long customerId;

    @Column(name = "plan_code", nullable = false, length = 50)
    @Comment("요금제 코드(참조용 문자열)")
    private String planCode;

    @Column(name = "device_code", length = 50)
    @Comment("기기 코드(옵션, 참조용 문자열)")
    private String deviceCode;

    @Column(name = "addon_service_codes", columnDefinition = "TEXT")
    @Comment("부가서비스 코드 리스트(쉼표 구분: code1,code2,...)")
    private String addonServiceCodes;

    @Column(name = "quantity", nullable = false)
    @Comment("주문 수량")
    private Integer quantity;

    @Column(name = "submitter_sub", length = 36)
    @Comment("접수자 Keycloak Subject(UUID)")
    private String submitterSub;

    @Column(name = "requested_at", nullable = false)
    @Comment("주문 접수일시")
    private LocalDateTime requestedAt;

    @PrePersist
    protected void onCreate() {
        if (requestedAt == null) {
            requestedAt = LocalDateTime.now();
        }
        if (quantity == null) {
            quantity = 1;
        }
    }
}

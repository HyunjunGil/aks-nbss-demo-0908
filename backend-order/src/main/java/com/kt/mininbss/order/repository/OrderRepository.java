package com.kt.mininbss.order.repository;

import com.kt.mininbss.order.repository.entity.OrderEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

/**
 * 주문 레포지토리
 * 
 * @author Cursor AI
 */
@Repository
public interface OrderRepository extends JpaRepository<OrderEntity, Long> {

    /**
     * 주문 ID로 주문 조회
     * 
     * @param orderId 주문 ID
     * @return 주문 엔티티 (Optional)
     */
    Optional<OrderEntity> findById(Long orderId);

    /**
     * 주문번호로 주문 조회
     * 
     * @param orderNo 주문번호
     * @return 주문 엔티티 (Optional)
     */
    Optional<OrderEntity> findByOrderNo(String orderNo);
}

package com.kt.mininbss.contract.repository;

import com.kt.mininbss.contract.repository.entity.ContractEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

/**
 * 계약 리포지토리 인터페이스
 * 
 * @author Cursor AI
 */
@Repository
public interface ContractRepository extends JpaRepository<ContractEntity, Long> {

    /**
     * 계약 ID로 계약 조회
     * 
     * @param contractId 계약 ID
     * @return 계약 엔티티 (Optional)
     */
    Optional<ContractEntity> findById(Long contractId);

    /**
     * 주문 ID로 계약 조회
     * 
     * @param orderId 주문 ID
     * @return 계약 목록
     */
    List<ContractEntity> findByOrderId(Long orderId);

    /**
     * 고객 ID로 계약 조회
     * 
     * @param customerId 고객 ID
     * @return 계약 목록
     */
    List<ContractEntity> findByCustomerId(Long customerId);

    /**
     * 주문 ID와 고객 ID로 계약 조회
     * 
     * @param orderId 주문 ID
     * @param customerId 고객 ID
     * @return 계약 엔티티 (Optional)
     */
    Optional<ContractEntity> findByOrderIdAndCustomerId(Long orderId, Long customerId);
}

package com.kt.mininbss.product.repository;

import com.kt.mininbss.product.repository.entity.PlanEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * 요금제 상품 레포지토리
 * 
 * @author Cursor AI
 */
@Repository
public interface PlanRepository extends JpaRepository<PlanEntity, Long> {

    /**
     * 요금제명으로 검색 (대소문자 무시)
     * 
     * @param name 검색할 요금제명
     * @return 요금제 목록
     */
    List<PlanEntity> findByNameContainingIgnoreCase(String name);

    /**
     * 활성 상태의 모든 요금제 조회
     * 
     * @return 활성 요금제 목록
     */
    List<PlanEntity> findByStatus(String status);
}

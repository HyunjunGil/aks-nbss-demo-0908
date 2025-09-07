package com.kt.mininbss.product.repository;

import com.kt.mininbss.product.repository.entity.ServiceEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * 부가서비스 상품 레포지토리
 * 
 * @author Cursor AI
 */
@Repository
public interface ServiceRepository extends JpaRepository<ServiceEntity, Long> {

    /**
     * 부가서비스명으로 검색 (대소문자 무시)
     * 
     * @param name 검색할 부가서비스명
     * @return 부가서비스 목록
     */
    List<ServiceEntity> findByNameContainingIgnoreCase(String name);

    /**
     * 활성 상태의 모든 부가서비스 조회
     * 
     * @return 활성 부가서비스 목록
     */
    List<ServiceEntity> findByStatus(String status);
}

package com.kt.mininbss.product.repository;

import com.kt.mininbss.product.repository.entity.PhoneEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * 기기(핸드폰) 레포지토리
 * 
 * @author Cursor AI
 */
@Repository
public interface PhoneRepository extends JpaRepository<PhoneEntity, Long> {

    /**
     * 기기명으로 검색 (대소문자 무시)
     * 
     * @param name 검색할 기기명
     * @return 기기 목록
     */
    List<PhoneEntity> findByNameContainingIgnoreCase(String name);

    /**
     * 활성 상태의 모든 기기 조회
     * 
     * @return 활성 기기 목록
     */
    List<PhoneEntity> findByStatus(String status);
}

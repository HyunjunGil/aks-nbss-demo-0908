package com.kt.mininbss.customer.repository;

import com.kt.mininbss.customer.repository.entity.CustomerEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * 고객 정보 레포지토리
 * 
 * @author Cursor AI
 */
@Repository
public interface CustomerRepository extends JpaRepository<CustomerEntity, Long> {

    /**
     * 고객명으로 검색 (대소문자 무시)
     * 
     * @param name 검색할 고객명
     * @return 고객 목록
     */
    List<CustomerEntity> findByNameContainingIgnoreCase(String name);

    /**
     * 생년월일로 검색
     * 
     * @param birthday 검색할 생년월일
     * @return 고객 목록
     */
    List<CustomerEntity> findByBirthdayContaining(String birthday);

    /**
     * 이메일로 검색 (대소문자 무시)
     * 
     * @param email 검색할 이메일
     * @return 고객 목록
     */
    List<CustomerEntity> findByEmailContainingIgnoreCase(String email);
}

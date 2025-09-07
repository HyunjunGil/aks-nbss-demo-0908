package com.kt.mininbss.customer.service;

import com.kt.mininbss.customer.controller.dto.CustomerCreateRequest;
import com.kt.mininbss.customer.controller.dto.CustomerResponse;
import com.kt.mininbss.customer.controller.dto.CustomerUpdateRequest;
import com.kt.mininbss.customer.repository.CustomerRepository;
import com.kt.mininbss.customer.repository.entity.CustomerEntity;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.stream.Collectors;

/**
 * 고객 서비스 클래스
 * 
 * @author Cursor AI
 */
@Service
@RequiredArgsConstructor
@Log4j2
@Transactional(readOnly = true)
public class CustomerService {

    private final CustomerRepository customerRepository;

    /**
     * 고객명으로 검색
     * 
     * @param keyword 검색 키워드
     * @return 고객 목록
     */
    public List<CustomerResponse> searchByName(String keyword) {
        log.debug("고객명 검색: {}", keyword);
        List<CustomerEntity> customers = customerRepository.findByNameContainingIgnoreCase(keyword);
        return customers.stream()
                .map(this::toResponse)
                .collect(Collectors.toList());
    }

    /**
     * 생년월일로 검색
     * 
     * @param keyword 검색 키워드
     * @return 고객 목록
     */
    public List<CustomerResponse> searchByBirthday(String keyword) {
        log.debug("생년월일 검색: {}", keyword);
        List<CustomerEntity> customers = customerRepository.findByBirthdayContaining(keyword);
        return customers.stream()
                .map(this::toResponse)
                .collect(Collectors.toList());
    }

    /**
     * 이메일로 검색
     * 
     * @param keyword 검색 키워드
     * @return 고객 목록
     */
    public List<CustomerResponse> searchByEmail(String keyword) {
        log.debug("이메일 검색: {}", keyword);
        List<CustomerEntity> customers = customerRepository.findByEmailContainingIgnoreCase(keyword);
        return customers.stream()
                .map(this::toResponse)
                .collect(Collectors.toList());
    }

    /**
     * 고객 생성
     * 
     * @param request 고객 생성 요청
     * @return 생성된 고객 정보
     */
    @Transactional
    public CustomerResponse createCustomer(CustomerCreateRequest request) {
        log.debug("고객 생성: {}", request.getName());
        
        CustomerEntity customer = CustomerEntity.builder()
                .name(request.getName())
                .birthday(request.getBirthDate())
                .email(request.getEmail())
                .build();
        
        CustomerEntity savedCustomer = customerRepository.save(customer);
        log.info("고객 생성 완료: ID={}, 이름={}", savedCustomer.getId(), savedCustomer.getName());
        
        return toResponse(savedCustomer);
    }

    /**
     * 고객 수정
     * 
     * @param request 고객 수정 요청
     * @return 수정된 고객 정보
     */
    @Transactional
    public CustomerResponse updateCustomer(CustomerUpdateRequest request) {
        log.debug("고객 수정: ID={}", request.getCustomerId());
        
        CustomerEntity customer = customerRepository.findById(request.getCustomerId())
                .orElseThrow(() -> new RuntimeException("고객을 찾을 수 없습니다: " + request.getCustomerId()));
        
        if (request.getName() != null) {
            customer.setName(request.getName());
        }
        if (request.getBirthDate() != null) {
            customer.setBirthday(request.getBirthDate());
        }
        if (request.getEmail() != null) {
            customer.setEmail(request.getEmail());
        }
        
        CustomerEntity updatedCustomer = customerRepository.save(customer);
        log.info("고객 수정 완료: ID={}, 이름={}", updatedCustomer.getId(), updatedCustomer.getName());
        
        return toResponse(updatedCustomer);
    }

    /**
     * 엔티티를 응답 DTO로 변환
     * 
     * @param entity 고객 엔티티
     * @return 고객 응답 DTO
     */
    private CustomerResponse toResponse(CustomerEntity entity) {
        return CustomerResponse.builder()
                .id(entity.getId())
                .name(entity.getName())
                .birthday(entity.getBirthday())
                .email(entity.getEmail())
                .createdAt(entity.getCreatedAt())
                .build();
    }
}

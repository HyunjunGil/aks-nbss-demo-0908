package com.kt.mininbss.product.service;

import com.kt.mininbss.product.controller.dto.ProductResponse;
import com.kt.mininbss.product.repository.PlanRepository;
import com.kt.mininbss.product.repository.ServiceRepository;
import com.kt.mininbss.product.repository.PhoneRepository;
import com.kt.mininbss.product.repository.entity.PlanEntity;
import com.kt.mininbss.product.repository.entity.ServiceEntity;
import com.kt.mininbss.product.repository.entity.PhoneEntity;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 상품 서비스 클래스
 * Redis 캐시어사이드 패턴 적용
 * 
 * @author Cursor AI
 */
@Service
@RequiredArgsConstructor
@Log4j2
@Transactional(readOnly = true)
public class ProductService {

    private final PlanRepository planRepository;
    private final ServiceRepository serviceRepository;
    private final PhoneRepository phoneRepository;
    private final RedisTemplate<String, Object> redisTemplate;

    @Value("${cache.redis.ttl:3600}")
    private long cacheTtl;

    @Value("${cache.redis.key-prefix:product:}")
    private String keyPrefix;

    // ==================== 요금제 관련 메서드 ====================

    /**
     * 요금제명으로 검색 (캐시어사이드 패턴)
     * 
     * @param keyword 검색 키워드
     * @return 요금제 목록
     */
    public List<ProductResponse> searchPlansByName(String keyword) {
        log.debug("요금제명 검색: {}", keyword);
        String cacheKey = keyPrefix + "plan:search:name:" + keyword.toLowerCase();
        
        // Redis에서 먼저 조회
        List<ProductResponse> cachedResult = getFromCache(cacheKey);
        if (cachedResult != null) {
            log.debug("Redis HIT - 요금제명 검색: {}", keyword);
            return cachedResult;
        }

        // DB에서 조회
        log.debug("Redis MISS - 요금제명 검색: {}", keyword);
        List<PlanEntity> plans = planRepository.findByNameContainingIgnoreCase(keyword);
        List<ProductResponse> result = plans.stream()
                .map(this::toPlanResponse)
                .collect(Collectors.toList());

        // Redis에 저장
        saveToCache(cacheKey, result);
        return result;
    }

    /**
     * 모든 요금제 조회 (캐시어사이드 패턴)
     * 
     * @return 요금제 목록
     */
    public List<ProductResponse> getAllPlans() {
        log.debug("모든 요금제 조회");
        String cacheKey = keyPrefix + "plan:all";
        
        // Redis에서 먼저 조회
        List<ProductResponse> cachedResult = getFromCache(cacheKey);
        if (cachedResult != null) {
            log.debug("Redis HIT - 모든 요금제 조회");
            return cachedResult;
        }

        // DB에서 조회
        log.debug("Redis MISS - 모든 요금제 조회");
        List<PlanEntity> plans = planRepository.findByStatus("ACTIVE");
        List<ProductResponse> result = plans.stream()
                .map(this::toPlanResponse)
                .collect(Collectors.toList());

        // Redis에 저장
        saveToCache(cacheKey, result);
        return result;
    }

    // ==================== 부가서비스 관련 메서드 ====================

    /**
     * 부가서비스명으로 검색 (캐시어사이드 패턴)
     * 
     * @param keyword 검색 키워드
     * @return 부가서비스 목록
     */
    public List<ProductResponse> searchServicesByName(String keyword) {
        log.debug("부가서비스명 검색: {}", keyword);
        String cacheKey = keyPrefix + "service:search:name:" + keyword.toLowerCase();
        
        // Redis에서 먼저 조회
        List<ProductResponse> cachedResult = getFromCache(cacheKey);
        if (cachedResult != null) {
            log.debug("Redis HIT - 부가서비스명 검색: {}", keyword);
            return cachedResult;
        }

        // DB에서 조회
        log.debug("Redis MISS - 부가서비스명 검색: {}", keyword);
        List<ServiceEntity> services = serviceRepository.findByNameContainingIgnoreCase(keyword);
        List<ProductResponse> result = services.stream()
                .map(this::toServiceResponse)
                .collect(Collectors.toList());

        // Redis에 저장
        saveToCache(cacheKey, result);
        return result;
    }

    /**
     * 모든 부가서비스 조회 (캐시어사이드 패턴)
     * 
     * @return 부가서비스 목록
     */
    public List<ProductResponse> getAllServices() {
        log.debug("모든 부가서비스 조회");
        String cacheKey = keyPrefix + "service:all";
        
        // Redis에서 먼저 조회
        List<ProductResponse> cachedResult = getFromCache(cacheKey);
        if (cachedResult != null) {
            log.debug("Redis HIT - 모든 부가서비스 조회");
            return cachedResult;
        }

        // DB에서 조회
        log.debug("Redis MISS - 모든 부가서비스 조회");
        List<ServiceEntity> services = serviceRepository.findByStatus("ACTIVE");
        List<ProductResponse> result = services.stream()
                .map(this::toServiceResponse)
                .collect(Collectors.toList());

        // Redis에 저장
        saveToCache(cacheKey, result);
        return result;
    }

    // ==================== 핸드폰 관련 메서드 ====================

    /**
     * 핸드폰명으로 검색 (캐시어사이드 패턴)
     * 
     * @param keyword 검색 키워드
     * @return 핸드폰 목록
     */
    public List<ProductResponse> searchPhonesByName(String keyword) {
        log.debug("핸드폰명 검색: {}", keyword);
        String cacheKey = keyPrefix + "phone:search:name:" + keyword.toLowerCase();
        
        // Redis에서 먼저 조회
        List<ProductResponse> cachedResult = getFromCache(cacheKey);
        if (cachedResult != null) {
            log.debug("Redis HIT - 핸드폰명 검색: {}", keyword);
            return cachedResult;
        }

        // DB에서 조회
        log.debug("Redis MISS - 핸드폰명 검색: {}", keyword);
        List<PhoneEntity> phones = phoneRepository.findByNameContainingIgnoreCase(keyword);
        List<ProductResponse> result = phones.stream()
                .map(this::toPhoneResponse)
                .collect(Collectors.toList());

        // Redis에 저장
        saveToCache(cacheKey, result);
        return result;
    }

    /**
     * 모든 핸드폰 조회 (캐시어사이드 패턴)
     * 
     * @return 핸드폰 목록
     */
    public List<ProductResponse> getAllPhones() {
        log.debug("모든 핸드폰 조회");
        String cacheKey = keyPrefix + "phone:all";
        
        // Redis에서 먼저 조회
        List<ProductResponse> cachedResult = getFromCache(cacheKey);
        if (cachedResult != null) {
            log.debug("Redis HIT - 모든 핸드폰 조회");
            return cachedResult;
        }

        // DB에서 조회
        log.debug("Redis MISS - 모든 핸드폰 조회");
        List<PhoneEntity> phones = phoneRepository.findByStatus("ACTIVE");
        List<ProductResponse> result = phones.stream()
                .map(this::toPhoneResponse)
                .collect(Collectors.toList());

        // Redis에 저장
        saveToCache(cacheKey, result);
        return result;
    }

    // ==================== 캐시 관련 메서드 ====================

    /**
     * Redis에서 데이터 조회
     * 
     * @param key 캐시 키
     * @return 캐시된 데이터
     */
    @SuppressWarnings("unchecked")
    private List<ProductResponse> getFromCache(String key) {
        try {
            Object cached = redisTemplate.opsForValue().get(key);
            return cached != null ? (List<ProductResponse>) cached : null;
        } catch (Exception e) {
            log.warn("Redis 조회 실패: {}", e.getMessage());
            return null;
        }
    }

    /**
     * Redis에 데이터 저장
     * 
     * @param key 캐시 키
     * @param data 저장할 데이터
     */
    private void saveToCache(String key, List<ProductResponse> data) {
        try {
            redisTemplate.opsForValue().set(key, data, Duration.ofSeconds(cacheTtl));
            log.debug("Redis에 데이터 저장: {} (TTL: {}초)", key, cacheTtl);
        } catch (Exception e) {
            log.warn("Redis 저장 실패: {}", e.getMessage());
        }
    }

    // ==================== 엔티티 변환 메서드 ====================

    /**
     * PlanEntity를 ProductResponse로 변환
     * 
     * @param entity 요금제 엔티티
     * @return 상품 응답 DTO
     */
    private ProductResponse toPlanResponse(PlanEntity entity) {
        return ProductResponse.builder()
                .id(entity.getId())
                .code(entity.getPlanCode())
                .name(entity.getName())
                .description(entity.getDescription())
                .price(entity.getMonthlyFee())
                .status(entity.getStatus())
                .createdAt(entity.getCreatedAt())
                .updatedAt(entity.getUpdatedAt())
                .build();
    }

    /**
     * ServiceEntity를 ProductResponse로 변환
     * 
     * @param entity 부가서비스 엔티티
     * @return 상품 응답 DTO
     */
    private ProductResponse toServiceResponse(ServiceEntity entity) {
        return ProductResponse.builder()
                .id(entity.getId())
                .code(entity.getServiceCode())
                .name(entity.getName())
                .description(entity.getDescription())
                .price(entity.getMonthlyFee())
                .status(entity.getStatus())
                .createdAt(entity.getCreatedAt())
                .updatedAt(entity.getUpdatedAt())
                .build();
    }

    /**
     * PhoneEntity를 ProductResponse로 변환
     * 
     * @param entity 기기 엔티티
     * @return 상품 응답 DTO
     */
    private ProductResponse toPhoneResponse(PhoneEntity entity) {
        return ProductResponse.builder()
                .id(entity.getId())
                .code(entity.getDeviceCode())
                .name(entity.getName())
                .description(null) // 기기는 description이 없음
                .price(entity.getPrice())
                .status(entity.getStatus())
                .createdAt(entity.getCreatedAt())
                .updatedAt(entity.getUpdatedAt())
                .model(entity.getModel())
                .manufacturer(entity.getManufacturer())
                .build();
    }
}

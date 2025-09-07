package com.kt.mininbss.product.controller;

import com.kt.mininbss.product.controller.dto.PlanSearchRequest;
import com.kt.mininbss.product.controller.dto.PhoneSearchRequest;
import com.kt.mininbss.product.controller.dto.ProductResponse;
import com.kt.mininbss.product.controller.dto.ServiceSearchRequest;
import com.kt.mininbss.product.service.ProductService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 상품 컨트롤러
 * 
 * @author Cursor AI
 */
@RestController
@RequestMapping("/api/product")
@RequiredArgsConstructor
@Log4j2
@Tag(name = "상품 관리", description = "상품 정보 관리 API")
public class ProductController {

    private final ProductService productService;

    // ==================== 핸드폰 관련 API ====================

    /**
     * 핸드폰명으로 검색
     */
    @PostMapping("/search/phone")
    @Operation(
        summary = "핸드폰명 검색",
        description = "핸드폰명에 키워드가 포함된 핸드폰들을 검색합니다 (대소문자 무시)"
    )
    public ResponseEntity<List<ProductResponse>> searchPhonesByName(@Valid @RequestBody PhoneSearchRequest request) {
        log.debug("핸드폰명 검색 요청: {}", request.getKeyword());
        List<ProductResponse> phones = productService.searchPhonesByName(request.getKeyword());
        return ResponseEntity.ok(phones);
    }

    /**
     * 모든 핸드폰 조회
     */
    @PostMapping("/all/phones")
    @Operation(
        summary = "핸드폰 전체 조회",
        description = "활성 상태의 모든 핸드폰을 조회합니다"
    )
    public ResponseEntity<List<ProductResponse>> getAllPhones() {
        log.debug("모든 핸드폰 조회 요청");
        List<ProductResponse> phones = productService.getAllPhones();
        return ResponseEntity.ok(phones);
    }

    // ==================== 부가서비스 관련 API ====================

    /**
     * 부가서비스명으로 검색
     */
    @PostMapping("/search/service")
    @Operation(
        summary = "부가서비스명 검색",
        description = "부가서비스명에 키워드가 포함된 부가서비스들을 검색합니다 (대소문자 무시)"
    )
    public ResponseEntity<List<ProductResponse>> searchServicesByName(@Valid @RequestBody ServiceSearchRequest request) {
        log.debug("부가서비스명 검색 요청: {}", request.getKeyword());
        List<ProductResponse> services = productService.searchServicesByName(request.getKeyword());
        return ResponseEntity.ok(services);
    }

    /**
     * 모든 부가서비스 조회
     */
    @PostMapping("/all/services")
    @Operation(
        summary = "부가서비스 전체 조회",
        description = "활성 상태의 모든 부가서비스를 조회합니다"
    )
    public ResponseEntity<List<ProductResponse>> getAllServices() {
        log.debug("모든 부가서비스 조회 요청");
        List<ProductResponse> services = productService.getAllServices();
        return ResponseEntity.ok(services);
    }

    // ==================== 요금제 관련 API ====================

    /**
     * 요금제명으로 검색
     */
    @PostMapping("/search/plan")
    @Operation(
        summary = "요금제명 검색",
        description = "요금제명에 키워드가 포함된 요금제들을 검색합니다 (대소문자 무시)"
    )
    public ResponseEntity<List<ProductResponse>> searchPlansByName(@Valid @RequestBody PlanSearchRequest request) {
        log.debug("요금제명 검색 요청: {}", request.getKeyword());
        List<ProductResponse> plans = productService.searchPlansByName(request.getKeyword());
        return ResponseEntity.ok(plans);
    }

    /**
     * 모든 요금제 조회
     */
    @PostMapping("/all/plans")
    @Operation(
        summary = "요금제 전체 조회",
        description = "활성 상태의 모든 요금제를 조회합니다"
    )
    public ResponseEntity<List<ProductResponse>> getAllPlans() {
        log.debug("모든 요금제 조회 요청");
        List<ProductResponse> plans = productService.getAllPlans();
        return ResponseEntity.ok(plans);
    }
}

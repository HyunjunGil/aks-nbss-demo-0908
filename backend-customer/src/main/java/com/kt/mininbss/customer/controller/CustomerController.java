package com.kt.mininbss.customer.controller;

import com.kt.mininbss.customer.controller.dto.CustomerCreateRequest;
import com.kt.mininbss.customer.controller.dto.CustomerResponse;
import com.kt.mininbss.customer.controller.dto.CustomerSearchRequest;
import com.kt.mininbss.customer.controller.dto.CustomerUpdateRequest;
import com.kt.mininbss.customer.service.CustomerService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 고객 컨트롤러
 * 
 * @author Cursor AI
 */
@RestController
@RequestMapping("/api/customer")
@RequiredArgsConstructor
@Log4j2
@Tag(name = "고객 관리", description = "고객 정보 관리 API")
public class CustomerController {

    private final CustomerService customerService;

    /**
     * 고객명으로 검색
     */
    @PostMapping("/search/name")
    @Operation(
        summary = "고객명 검색",
        description = "고객명에 키워드가 포함된 고객들을 검색합니다 (대소문자 무시)"
    )
    public ResponseEntity<List<CustomerResponse>> searchByName(@Valid @RequestBody CustomerSearchRequest request) {
        log.debug("고객명 검색 요청: {}", request.getKeyword());
        List<CustomerResponse> customers = customerService.searchByName(request.getKeyword());
        return ResponseEntity.ok(customers);
    }

    /**
     * 생년월일로 검색
     */
    @PostMapping("/search/birthdate")
    @Operation(
        summary = "생년월일 검색",
        description = "생년월일에 키워드가 포함된 고객들을 검색합니다"
    )
    public ResponseEntity<List<CustomerResponse>> searchByBirthday(@Valid @RequestBody CustomerSearchRequest request) {
        log.debug("생년월일 검색 요청: {}", request.getKeyword());
        List<CustomerResponse> customers = customerService.searchByBirthday(request.getKeyword());
        return ResponseEntity.ok(customers);
    }

    /**
     * 이메일로 검색
     */
    @PostMapping("/search/email")
    @Operation(
        summary = "이메일 검색",
        description = "이메일에 키워드가 포함된 고객들을 검색합니다 (대소문자 무시)"
    )
    public ResponseEntity<List<CustomerResponse>> searchByEmail(@Valid @RequestBody CustomerSearchRequest request) {
        log.debug("이메일 검색 요청: {}", request.getKeyword());
        List<CustomerResponse> customers = customerService.searchByEmail(request.getKeyword());
        return ResponseEntity.ok(customers);
    }

    /**
     * 고객 생성
     */
    @PostMapping("/create")
    @Operation(
        summary = "고객 생성",
        description = "새로운 고객 정보를 생성합니다"
    )
    public ResponseEntity<CustomerResponse> createCustomer(@Valid @RequestBody CustomerCreateRequest request) {
        log.debug("고객 생성 요청: {}", request.getName());
        CustomerResponse customer = customerService.createCustomer(request);
        return ResponseEntity.ok(customer);
    }

    /**
     * 고객 수정
     */
    @PostMapping("/update")
    @Operation(
        summary = "고객 수정",
        description = "기존 고객 정보를 수정합니다"
    )
    public ResponseEntity<CustomerResponse> updateCustomer(@Valid @RequestBody CustomerUpdateRequest request) {
        log.debug("고객 수정 요청: ID={}", request.getCustomerId());
        CustomerResponse customer = customerService.updateCustomer(request);
        return ResponseEntity.ok(customer);
    }
}

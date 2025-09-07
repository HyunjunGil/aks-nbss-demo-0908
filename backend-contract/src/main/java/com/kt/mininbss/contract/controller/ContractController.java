package com.kt.mininbss.contract.controller;

import com.kt.mininbss.contract.controller.dto.ContractCreateRequest;
import com.kt.mininbss.contract.controller.dto.ContractResponse;
import com.kt.mininbss.contract.controller.dto.ContractSearchRequest;
import com.kt.mininbss.contract.controller.dto.ContractUpdateRequest;
import com.kt.mininbss.contract.service.ContractService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.validation.Valid;
import java.util.List;
import java.util.Optional;

/**
 * 계약 컨트롤러
 * 계약 관련 API 엔드포인트 제공
 * 
 * @author Cursor AI
 */
@RestController
@RequestMapping("/api/contract")
@RequiredArgsConstructor
@Log4j2
@Validated
@Tag(name = "계약 관리", description = "계약 생성, 조회, 변경 API")
public class ContractController {

    private final ContractService contractService;

    /**
     * 계약 조회 API
     * 
     * @param request 계약 조회 요청
     * @return 계약 정보
     */
    @PostMapping("/search")
    @Operation(
            summary = "계약 조회",
            description = "계약 ID로 계약 정보를 조회합니다."
    )
    public ResponseEntity<ContractResponse> searchContract(@Valid @RequestBody ContractSearchRequest request) {
        log.info("계약 조회 API 호출: contractId={}", request.getContractId());
        
        Optional<ContractResponse> contract = contractService.findContract(request.getContractId());
        
        if (contract.isPresent()) {
            log.info("계약 조회 API 성공: contractId={}", request.getContractId());
            return ResponseEntity.ok(contract.get());
        } else {
            log.warn("계약 조회 API 실패: 계약을 찾을 수 없음, contractId={}", request.getContractId());
            return ResponseEntity.notFound().build();
        }
    }

    /**
     * 계약 생성 API
     * 
     * @param request 계약 생성 요청
     * @return 생성된 계약 정보
     */
    @PostMapping("/create")
    @Operation(
            summary = "계약 생성",
            description = "새로운 계약을 생성합니다."
    )
    public ResponseEntity<ContractResponse> createContract(@Valid @RequestBody ContractCreateRequest request) {
        log.info("계약 생성 API 호출: orderId={}, customerId={}", 
                request.getOrderId(), request.getCustomerId());
        
        ContractResponse contract = contractService.createContract(request);
        
        log.info("계약 생성 API 성공: contractId={}, orderId={}, customerId={}", 
                contract.getId(), contract.getOrderId(), contract.getCustomerId());
        
        return ResponseEntity.status(HttpStatus.CREATED).body(contract);
    }

    /**
     * 계약 변경 API
     * 
     * @param request 계약 변경 요청
     * @return 변경된 계약 정보
     */
    @PostMapping("/update")
    @Operation(
            summary = "계약 변경",
            description = "기존 계약 정보를 변경합니다."
    )
    public ResponseEntity<ContractResponse> updateContract(@Valid @RequestBody ContractUpdateRequest request) {
        log.info("계약 변경 API 호출: contractId={}", request.getContractId());
        
        Optional<ContractResponse> contract = contractService.updateContract(request);
        
        if (contract.isPresent()) {
            log.info("계약 변경 API 성공: contractId={}", request.getContractId());
            return ResponseEntity.ok(contract.get());
        } else {
            log.warn("계약 변경 API 실패: 계약을 찾을 수 없음, contractId={}", request.getContractId());
            return ResponseEntity.notFound().build();
        }
    }

    /**
     * 주문 ID로 계약 조회 API
     * 
     * @param orderId 주문 ID
     * @return 계약 목록
     */
    @PostMapping("/search/by-order")
    @Operation(
            summary = "주문 ID로 계약 조회",
            description = "주문 ID로 관련 계약 목록을 조회합니다."
    )
    public ResponseEntity<List<ContractResponse>> searchContractsByOrderId(@RequestParam Long orderId) {
        log.info("주문 ID로 계약 조회 API 호출: orderId={}", orderId);
        
        List<ContractResponse> contracts = contractService.findContractsByOrderId(orderId);
        
        log.info("주문 ID로 계약 조회 API 성공: orderId={}, 계약 수={}", orderId, contracts.size());
        
        return ResponseEntity.ok(contracts);
    }

    /**
     * 고객 ID로 계약 조회 API
     * 
     * @param customerId 고객 ID
     * @return 계약 목록
     */
    @PostMapping("/search/by-customer")
    @Operation(
            summary = "고객 ID로 계약 조회",
            description = "고객 ID로 관련 계약 목록을 조회합니다."
    )
    public ResponseEntity<List<ContractResponse>> searchContractsByCustomerId(@RequestParam Long customerId) {
        log.info("고객 ID로 계약 조회 API 호출: customerId={}", customerId);
        
        List<ContractResponse> contracts = contractService.findContractsByCustomerId(customerId);
        
        log.info("고객 ID로 계약 조회 API 성공: customerId={}, 계약 수={}", customerId, contracts.size());
        
        return ResponseEntity.ok(contracts);
    }

    /**
     * 헬스체크 엔드포인트
     * 
     * @return 서비스 상태
     */
    @GetMapping("/health")
    @Operation(
            summary = "헬스체크",
            description = "서비스 상태를 확인합니다."
    )
    public ResponseEntity<String> health() {
        return ResponseEntity.ok("Contract Service is running");
    }
}

package com.kt.mininbss.contract.service;

import com.kt.mininbss.contract.controller.dto.ContractCreateRequest;
import com.kt.mininbss.contract.controller.dto.ContractResponse;
import com.kt.mininbss.contract.controller.dto.ContractUpdateRequest;
import com.kt.mininbss.contract.order.payload.OrderEventPayload;
import com.kt.mininbss.contract.repository.ContractRepository;
import com.kt.mininbss.contract.repository.entity.ContractEntity;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.kafka.support.Acknowledgment;
import org.springframework.kafka.support.KafkaHeaders;
import org.springframework.messaging.handler.annotation.Header;
import org.springframework.messaging.handler.annotation.Payload;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

/**
 * 계약 서비스 클래스
 * 계약 생성/변경/조회 및 Kafka 주문 이벤트 처리
 * 
 * @author Cursor AI
 */
@Service
@RequiredArgsConstructor
@Log4j2
@Transactional
public class ContractService {

    private final ContractRepository contractRepository;

    @Value("${kafka.topics.orders}")
    private String ordersTopic;

    /**
     * 계약 조회
     * 
     * @param contractId 계약 ID
     * @return 계약 응답 DTO (Optional)
     */
    @Transactional(readOnly = true)
    public Optional<ContractResponse> findContract(Long contractId) {
        log.info("계약 조회 요청: contractId={}", contractId);
        
        Optional<ContractEntity> contract = contractRepository.findById(contractId);
        
        if (contract.isPresent()) {
            log.info("계약 조회 성공: contractId={}, orderId={}, customerId={}", 
                    contractId, contract.get().getOrderId(), contract.get().getCustomerId());
        } else {
            log.warn("계약을 찾을 수 없음: contractId={}", contractId);
        }
        
        return contract.map(this::toResponse);
    }

    /**
     * 계약 생성
     * 
     * @param request 계약 생성 요청
     * @return 생성된 계약 응답 DTO
     */
    public ContractResponse createContract(ContractCreateRequest request) {
        log.info("계약 생성 요청: orderId={}, customerId={}", 
                request.getOrderId(), request.getCustomerId());

        // 기존 계약이 있는지 확인
        Optional<ContractEntity> existingContract = contractRepository
                .findByOrderIdAndCustomerId(request.getOrderId(), request.getCustomerId());
        
        if (existingContract.isPresent()) {
            log.warn("이미 존재하는 계약: orderId={}, customerId={}", 
                    request.getOrderId(), request.getCustomerId());
            return toResponse(existingContract.get());
        }

        ContractEntity contract = ContractEntity.builder()
                .orderId(request.getOrderId())
                .customerId(request.getCustomerId())
                .build();

        ContractEntity savedContract = contractRepository.save(contract);
        
        log.info("계약 생성 성공: contractId={}, orderId={}, customerId={}", 
                savedContract.getId(), savedContract.getOrderId(), savedContract.getCustomerId());
        
        return toResponse(savedContract);
    }

    /**
     * 계약 변경
     * 
     * @param request 계약 변경 요청
     * @return 변경된 계약 응답 DTO (Optional)
     */
    public Optional<ContractResponse> updateContract(ContractUpdateRequest request) {
        log.info("계약 변경 요청: contractId={}", request.getContractId());
        
        Optional<ContractEntity> contractOpt = contractRepository.findById(request.getContractId());
        
        if (contractOpt.isEmpty()) {
            log.warn("변경할 계약을 찾을 수 없음: contractId={}", request.getContractId());
            return Optional.empty();
        }

        ContractEntity contract = contractOpt.get();
        
        // 주문 ID 변경
        if (request.getOrderId() != null) {
            contract.setOrderId(request.getOrderId());
        }
        
        // 고객 ID 변경
        if (request.getCustomerId() != null) {
            contract.setCustomerId(request.getCustomerId());
        }

        ContractEntity updatedContract = contractRepository.save(contract);
        
        log.info("계약 변경 성공: contractId={}, orderId={}, customerId={}", 
                updatedContract.getId(), updatedContract.getOrderId(), updatedContract.getCustomerId());
        
        return Optional.of(toResponse(updatedContract));
    }

    /**
     * 주문 ID로 계약 조회
     * 
     * @param orderId 주문 ID
     * @return 계약 목록
     */
    @Transactional(readOnly = true)
    public List<ContractResponse> findContractsByOrderId(Long orderId) {
        log.info("주문 ID로 계약 조회: orderId={}", orderId);
        
        List<ContractEntity> contracts = contractRepository.findByOrderId(orderId);
        
        log.info("주문 ID로 계약 조회 완료: orderId={}, 계약 수={}", orderId, contracts.size());
        
        return contracts.stream()
                .map(this::toResponse)
                .collect(Collectors.toList());
    }

    /**
     * 고객 ID로 계약 조회
     * 
     * @param customerId 고객 ID
     * @return 계약 목록
     */
    @Transactional(readOnly = true)
    public List<ContractResponse> findContractsByCustomerId(Long customerId) {
        log.info("고객 ID로 계약 조회: customerId={}", customerId);
        
        List<ContractEntity> contracts = contractRepository.findByCustomerId(customerId);
        
        log.info("고객 ID로 계약 조회 완료: customerId={}, 계약 수={}", customerId, contracts.size());
        
        return contracts.stream()
                .map(this::toResponse)
                .collect(Collectors.toList());
    }

    /**
     * Kafka 주문 이벤트 리스너
     * 주문 생성 시 계약 자동 생성
     * 
     * @param payload 주문 이벤트 페이로드
     * @param acknowledgment 수동 승인
     * @param topic 토픽명
     * @param partition 파티션
     * @param offset 오프셋
     */
    @KafkaListener(
            topics = "${kafka.topics.orders}",
            groupId = "${spring.kafka.consumer.group-id}",
            containerFactory = "kafkaListenerContainerFactory"
    )
    public void handleOrderEvent(
            @Payload OrderEventPayload payload,
            Acknowledgment acknowledgment,
            @Header(KafkaHeaders.RECEIVED_TOPIC) String topic,
            @Header(KafkaHeaders.RECEIVED_PARTITION) int partition,
            @Header(KafkaHeaders.OFFSET) long offset) {
        
        try {
            log.info("Kafka 주문 이벤트 수신: topic={}, partition={}, offset={}, payload={}", 
                    topic, partition, offset, payload);

            // 주문 생성 이벤트인 경우에만 계약 생성
            if ("CREATED".equals(payload.getEventType())) {
                log.info("주문 생성 이벤트 처리: orderId={}, customerId={}", 
                        payload.getOrderId(), payload.getCustomerId());

                // 기존 계약이 있는지 확인
                Optional<ContractEntity> existingContract = contractRepository
                        .findByOrderIdAndCustomerId(payload.getOrderId(), payload.getCustomerId());

                if (existingContract.isEmpty()) {
                    // 새 계약 생성
                    ContractEntity contract = ContractEntity.builder()
                            .orderId(payload.getOrderId())
                            .customerId(payload.getCustomerId())
                            .build();

                    ContractEntity savedContract = contractRepository.save(contract);
                    
                    log.info("Kafka 이벤트로 계약 자동 생성 완료: contractId={}, orderId={}, customerId={}", 
                            savedContract.getId(), savedContract.getOrderId(), savedContract.getCustomerId());
                } else {
                    log.info("이미 존재하는 계약: orderId={}, customerId={}, contractId={}", 
                            payload.getOrderId(), payload.getCustomerId(), existingContract.get().getId());
                }
            } else {
                log.info("주문 생성 이벤트가 아님, 무시: eventType={}", payload.getEventType());
            }

            // 수동 승인
            acknowledgment.acknowledge();
            log.debug("Kafka 메시지 승인 완료: topic={}, partition={}, offset={}", topic, partition, offset);

        } catch (Exception e) {
            log.error("Kafka 주문 이벤트 처리 실패: payload={}, 에러={}", payload, e.getMessage(), e);
            // 실제 운영환경에서는 재시도 로직이나 데드레터 큐 처리가 필요
            // 현재는 에러가 발생해도 메시지를 승인하여 중복 처리 방지
            acknowledgment.acknowledge();
        }
    }

    /**
     * ContractEntity를 ContractResponse로 변환
     * 
     * @param entity 계약 엔티티
     * @return 계약 응답 DTO
     */
    private ContractResponse toResponse(ContractEntity entity) {
        return ContractResponse.builder()
                .id(entity.getId())
                .orderId(entity.getOrderId())
                .customerId(entity.getCustomerId())
                .createdAt(entity.getCreatedAt())
                .build();
    }
}

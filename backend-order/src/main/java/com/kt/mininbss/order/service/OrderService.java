package com.kt.mininbss.order.service;

import com.kt.mininbss.order.controller.dto.OrderCreateRequest;
import com.kt.mininbss.order.controller.dto.OrderResponse;
import com.kt.mininbss.order.payload.OrderEventPayload;
import com.kt.mininbss.order.repository.OrderRepository;
import com.kt.mininbss.order.repository.entity.OrderEntity;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

/**
 * 주문 서비스 클래스
 * 주문 생성, 조회 및 Kafka 이벤트 발행
 * 
 * @author Cursor AI
 */
@Service
@RequiredArgsConstructor
@Log4j2
@Transactional(readOnly = true)
public class OrderService {

    private final OrderRepository orderRepository;
    private final KafkaTemplate<String, OrderEventPayload> kafkaTemplate;

    @Value("${kafka.topic.orders}")
    private String ordersTopic;

    /**
     * 주문 생성
     * 
     * @param request 주문 생성 요청
     * @return 생성된 주문 응답
     */
    @Transactional
    public OrderResponse createOrder(OrderCreateRequest request) {
        log.debug("주문 생성 요청: 고객ID={}, 요금제={}", request.getCustomerId(), request.getPlanCode());

        // 주문번호 생성 (ORD-YYYYMMDD-000001 형식)
        String orderNo = generateOrderNo();

        // 부가서비스 코드를 쉼표로 구분된 문자열로 변환
        String addonServiceCodesStr = null;
        if (request.getAddonServiceCodes() != null && !request.getAddonServiceCodes().isEmpty()) {
            addonServiceCodesStr = String.join(",", request.getAddonServiceCodes());
        }

        // 주문 엔티티 생성
        OrderEntity order = OrderEntity.builder()
                .phoneNumber(request.getPhoneNumber())
                .orderNo(orderNo)
                .customerId(request.getCustomerId())
                .planCode(request.getPlanCode())
                .deviceCode(request.getDeviceCode())
                .addonServiceCodes(addonServiceCodesStr)
                .quantity(request.getQuantity() != null ? request.getQuantity() : 1)
                .submitterSub(request.getSubmitterSub())
                .build();

        // 주문 저장
        OrderEntity savedOrder = orderRepository.save(order);
        log.info("주문 생성 완료: ID={}, 주문번호={}, 고객ID={}", 
                savedOrder.getId(), savedOrder.getOrderNo(), savedOrder.getCustomerId());

        // Kafka 이벤트 발행
        publishOrderCreatedEvent(savedOrder);

        return toResponse(savedOrder);
    }

    /**
     * 주문 조회
     * 
     * @param orderId 주문 ID
     * @return 주문 응답 (Optional)
     */
    public Optional<OrderResponse> findOrderById(Long orderId) {
        log.debug("주문 조회: ID={}", orderId);
        
        Optional<OrderEntity> orderOpt = orderRepository.findById(orderId);
        if (orderOpt.isPresent()) {
            log.debug("주문 조회 완료: ID={}", orderId);
            return orderOpt.map(this::toResponse);
        } else {
            log.debug("주문을 찾을 수 없음: ID={}", orderId);
            return Optional.empty();
        }
    }

    /**
     * 주문번호로 주문 조회
     * 
     * @param orderNo 주문번호
     * @return 주문 응답 (Optional)
     */
    public Optional<OrderResponse> findOrderByOrderNo(String orderNo) {
        log.debug("주문 조회: 주문번호={}", orderNo);
        
        Optional<OrderEntity> orderOpt = orderRepository.findByOrderNo(orderNo);
        if (orderOpt.isPresent()) {
            log.debug("주문 조회 완료: 주문번호={}", orderNo);
            return orderOpt.map(this::toResponse);
        } else {
            log.debug("주문을 찾을 수 없음: 주문번호={}", orderNo);
            return Optional.empty();
        }
    }

    /**
     * 주문번호 생성
     * 
     * @return 생성된 주문번호 (ORD-YYYYMMDD-000001 형식)
     */
    private String generateOrderNo() {
        String today = LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMdd"));
        // 실제 운영환경에서는 시퀀스나 Redis를 사용하여 순번을 관리해야 함
        String sequence = String.format("%06d", (int) (Math.random() * 999999) + 1);
        return "ORD-" + today + "-" + sequence;
    }

    /**
     * 주문 생성 이벤트를 Kafka에 발행
     * 
     * @param order 주문 엔티티
     */
    private void publishOrderCreatedEvent(OrderEntity order) {
        try {
            OrderEventPayload event = OrderEventPayload.builder()
                    .orderId(order.getId())
                    .customerId(order.getCustomerId())
                    .orderNo(order.getOrderNo())
                    .phoneNumber(order.getPhoneNumber())
                    .eventType("CREATED")
                    .timestamp(LocalDateTime.now())
                    .source("order-service")
                    .build();

            kafkaTemplate.send(ordersTopic, String.valueOf(order.getId()), event);
            log.info("Kafka 이벤트 발행 완료: 토픽={}, 주문ID={}, 고객ID={}", 
                    ordersTopic, order.getId(), order.getCustomerId());
        } catch (Exception e) {
            log.error("Kafka 이벤트 발행 실패: 주문ID={}, 에러={}", order.getId(), e.getMessage(), e);
            // 실제 운영환경에서는 재시도 로직이나 데드레터 큐 처리가 필요
        }
    }

    /**
     * OrderEntity를 OrderResponse로 변환
     * 
     * @param entity 주문 엔티티
     * @return 주문 응답 DTO
     */
    private OrderResponse toResponse(OrderEntity entity) {
        // 부가서비스 코드를 리스트로 변환
        List<String> addonServiceCodes = null;
        if (entity.getAddonServiceCodes() != null && !entity.getAddonServiceCodes().isEmpty()) {
            addonServiceCodes = List.of(entity.getAddonServiceCodes().split(","));
        }

        return OrderResponse.builder()
                .id(entity.getId())
                .phoneNumber(entity.getPhoneNumber())
                .orderNo(entity.getOrderNo())
                .customerId(entity.getCustomerId())
                .planCode(entity.getPlanCode())
                .deviceCode(entity.getDeviceCode())
                .addonServiceCodes(addonServiceCodes)
                .quantity(entity.getQuantity())
                .submitterSub(entity.getSubmitterSub())
                .requestedAt(entity.getRequestedAt())
                .build();
    }
}

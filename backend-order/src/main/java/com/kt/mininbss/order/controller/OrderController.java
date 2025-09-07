package com.kt.mininbss.order.controller;

import com.kt.mininbss.order.controller.dto.OrderCreateRequest;
import com.kt.mininbss.order.controller.dto.OrderResponse;
import com.kt.mininbss.order.controller.dto.OrderSearchRequest;
import com.kt.mininbss.order.service.OrderService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Optional;

/**
 * 주문 컨트롤러
 * 
 * @author Cursor AI
 */
@RestController
@RequestMapping("/api/order")
@RequiredArgsConstructor
@Log4j2
@Tag(name = "주문 관리", description = "주문 정보 관리 API")
public class OrderController {

    private final OrderService orderService;

    /**
     * 주문 조회
     */
    @PostMapping("/search")
    @Operation(
        summary = "주문 조회",
        description = "주문 ID로 주문 정보를 조회합니다"
    )
    public ResponseEntity<OrderResponse> searchOrder(@Valid @RequestBody OrderSearchRequest request) {
        log.debug("주문 조회 요청: ID={}", request.getOrderId());
        
        Optional<OrderResponse> orderOpt = orderService.findOrderById(request.getOrderId());
        
        if (orderOpt.isPresent()) {
            return ResponseEntity.ok(orderOpt.get());
        } else {
            return ResponseEntity.notFound().build();
        }
    }

    /**
     * 주문 생성
     */
    @PostMapping("/create")
    @Operation(
        summary = "주문 생성",
        description = "새로운 주문을 생성하고 Kafka 이벤트를 발행합니다"
    )
    public ResponseEntity<OrderResponse> createOrder(@Valid @RequestBody OrderCreateRequest request) {
        log.debug("주문 생성 요청: 고객ID={}, 요금제={}", request.getCustomerId(), request.getPlanCode());
        
        OrderResponse createdOrder = orderService.createOrder(request);
        
        log.info("주문 생성 완료: ID={}, 주문번호={}", createdOrder.getId(), createdOrder.getOrderNo());
        return ResponseEntity.ok(createdOrder);
    }
}

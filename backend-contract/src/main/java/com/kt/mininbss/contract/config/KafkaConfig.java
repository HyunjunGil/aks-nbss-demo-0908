package com.kt.mininbss.contract.config;

import com.kt.mininbss.contract.order.payload.OrderEventPayload;
import lombok.extern.log4j.Log4j2;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.kafka.annotation.EnableKafka;
import org.springframework.kafka.config.ConcurrentKafkaListenerContainerFactory;
import org.springframework.kafka.core.ConsumerFactory;
import org.springframework.kafka.core.DefaultKafkaConsumerFactory;
import org.springframework.kafka.listener.ContainerProperties;
import org.springframework.kafka.support.serializer.JsonDeserializer;
import org.springframework.kafka.support.serializer.JsonSerializer;

import java.util.HashMap;
import java.util.Map;

/**
 * Kafka 설정 클래스
 * 수동 승인 및 JSON deserialization 설정
 * 
 * @author Cursor AI
 */
@Configuration
@EnableKafka
@Log4j2
public class KafkaConfig {

    @Value("${spring.kafka.bootstrap-servers:eh-az01-sbox-poc-144.servicebus.windows.net:9093}")
    private String bootstrapServers;

    @Value("${spring.kafka.consumer.group-id:contract-service-group}")
    private String groupId;

    @Value("${spring.kafka.consumer.auto-offset-reset:latest}")
    private String autoOffsetReset;

    @Value("${spring.kafka.security.protocol:SASL_SSL}")
    private String securityProtocol;

    @Value("${spring.kafka.sasl.mechanism:PLAIN}")
    private String saslMechanism;

    @Value("${spring.kafka.sasl.jaas.config:}")
    private String saslJaasConfig;

    /**
     * Kafka Consumer Factory 설정
     * 
     * @return ConsumerFactory
     */
    @Bean
    public ConsumerFactory<String, OrderEventPayload> consumerFactory() {
        Map<String, Object> props = new HashMap<>();
        
        // 기본 설정
        props.put("bootstrap.servers", bootstrapServers);
        props.put("group.id", groupId);
        props.put("auto.offset.reset", autoOffsetReset);
        props.put("key.deserializer", "org.apache.kafka.common.serialization.StringDeserializer");
        props.put("value.deserializer", "org.springframework.kafka.support.serializer.JsonDeserializer");
        
        // Event Hub 보안 설정
        if (securityProtocol != null && !securityProtocol.isEmpty()) {
            props.put("security.protocol", securityProtocol);
        }
        if (saslMechanism != null && !saslMechanism.isEmpty()) {
            props.put("sasl.mechanism", saslMechanism);
        }
        if (saslJaasConfig != null && !saslJaasConfig.isEmpty()) {
            props.put("sasl.jaas.config", saslJaasConfig);
        }
        
        // JSON deserialization 설정
        props.put("spring.json.trusted.packages", "*");
        props.put("spring.json.type.mapping", "orderEvent:com.kt.mininbss.contract.order.payload.OrderEventPayload");
        props.put("spring.json.use.type.headers", false);
        props.put("spring.json.value.default.type", "com.kt.mininbss.contract.order.payload.OrderEventPayload");
        
        // 수동 승인 설정
        props.put("enable.auto.commit", false);
        
        log.info("Kafka Consumer Factory 설정 완료: bootstrapServers={}, groupId={}, auto.offset.reset={}, security.protocol={}", 
                bootstrapServers, groupId, autoOffsetReset, securityProtocol);
        
        return new DefaultKafkaConsumerFactory<>(
            props,
            new org.apache.kafka.common.serialization.StringDeserializer(),
            new JsonDeserializer<>(OrderEventPayload.class)
        );
    }

    /**
     * Kafka Listener Container Factory 설정
     * 수동 승인 모드로 설정
     * 
     * @return ConcurrentKafkaListenerContainerFactory
     */
    @Bean
    public ConcurrentKafkaListenerContainerFactory<String, OrderEventPayload> kafkaListenerContainerFactory() {
        ConcurrentKafkaListenerContainerFactory<String, OrderEventPayload> factory = 
            new ConcurrentKafkaListenerContainerFactory<>();
        
        factory.setConsumerFactory(consumerFactory());
        
        // 수동 승인 설정
        factory.getContainerProperties().setAckMode(ContainerProperties.AckMode.MANUAL_IMMEDIATE);
        
        // 에러 핸들러 설정
        factory.setCommonErrorHandler(new org.springframework.kafka.listener.DefaultErrorHandler());
        
        log.info("Kafka Listener Container Factory 설정 완료: AckMode=MANUAL_IMMEDIATE");
        
        return factory;
    }
}

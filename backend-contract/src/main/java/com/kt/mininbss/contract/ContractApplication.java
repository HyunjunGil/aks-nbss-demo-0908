package com.kt.mininbss.contract;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.kafka.annotation.EnableKafka;

/**
 * Contract Backend Microservice 메인 애플리케이션 클래스
 * 
 * @author Cursor AI
 */
@SpringBootApplication
@EnableKafka
public class ContractApplication {

    public static void main(String[] args) {
        SpringApplication.run(ContractApplication.class, args);
    }
}

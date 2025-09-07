package com.kt.mininbss.customer.security;

import lombok.extern.log4j.Log4j2;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

/**
 * 보안 설정 클래스
 * auth.enabled 설정에 따라 인증을 활성화/비활성화
 * 
 * @author Cursor AI
 */
@Configuration
@EnableWebSecurity
@Log4j2
public class SecurityConfig {

    @Value("${auth.enabled:false}")
    private boolean authEnabled;

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        log.info("보안 설정 초기화 - 인증 활성화: {}", authEnabled);

        if (authEnabled) {
            // 인증 활성화: OAuth2 Resource Server (JWT)
            http
                .csrf(AbstractHttpConfigurer::disable)
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(authz -> authz
                    // Swagger UI 및 API 문서는 항상 허용
                    .requestMatchers("/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html").permitAll()
                    // Actuator 엔드포인트는 항상 허용
                    .requestMatchers("/actuator/**").permitAll()
                    // 나머지는 인증 필요
                    .anyRequest().authenticated()
                )
                .oauth2ResourceServer(oauth2 -> oauth2.jwt(jwt -> {}));

            log.info("OAuth2 Resource Server 보안 설정이 활성화되었습니다");
        } else {
            // 인증 비활성화: 모든 요청 허용
            http
                .csrf(AbstractHttpConfigurer::disable)
                .authorizeHttpRequests(authz -> authz.anyRequest().permitAll());

            log.info("모든 요청이 허용되는 보안 설정이 활성화되었습니다");
        }

        return http.build();
    }
}

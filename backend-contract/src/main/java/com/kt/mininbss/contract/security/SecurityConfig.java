package com.kt.mininbss.contract.security;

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
 * auth.enabled 설정에 따라 Keycloak OAuth2 Resource Server 활성화/비활성화
 * 
 * @author Cursor AI
 */
@Configuration
@EnableWebSecurity
@Log4j2
public class SecurityConfig {

    @Value("${auth.enabled:false}")
    private boolean authEnabled;

    /**
     * 보안 필터 체인 설정
     * 
     * @param http HttpSecurity
     * @return SecurityFilterChain
     * @throws Exception 설정 오류
     */
    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        log.info("보안 설정 초기화: auth.enabled={}", authEnabled);

        if (authEnabled) {
            log.info("Keycloak OAuth2 Resource Server 보안 활성화");
            return configureOAuth2Security(http);
        } else {
            log.info("보안 비활성화 - 모든 요청 허용");
            return configurePermitAllSecurity(http);
        }
    }

    /**
     * OAuth2 Resource Server 보안 설정
     * 
     * @param http HttpSecurity
     * @return SecurityFilterChain
     * @throws Exception 설정 오류
     */
    private SecurityFilterChain configureOAuth2Security(HttpSecurity http) throws Exception {
        http
            .csrf(AbstractHttpConfigurer::disable)
            .sessionManagement(session -> session
                .sessionCreationPolicy(SessionCreationPolicy.STATELESS)
            )
            .authorizeHttpRequests(authz -> authz
                // Swagger UI 및 API 문서는 항상 허용
                .requestMatchers("/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html").permitAll()
                // 헬스체크는 항상 허용
                .requestMatchers("/actuator/health", "/actuator/info").permitAll()
                // 나머지는 인증 필요
                .anyRequest().authenticated()
            )
            .oauth2ResourceServer(oauth2 -> oauth2
                .jwt(jwt -> {
                    // application.yml의 issuer-uri, jwk-set-uri 자동 구성
                })
            );

        log.info("OAuth2 Resource Server 보안 설정 완료");
        return http.build();
    }

    /**
     * 모든 요청 허용 보안 설정
     * 
     * @param http HttpSecurity
     * @return SecurityFilterChain
     * @throws Exception 설정 오류
     */
    private SecurityFilterChain configurePermitAllSecurity(HttpSecurity http) throws Exception {
        http
            .csrf(AbstractHttpConfigurer::disable)
            .authorizeHttpRequests(authz -> authz
                .anyRequest().permitAll()
            );

        log.info("모든 요청 허용 보안 설정 완료");
        return http.build();
    }
}

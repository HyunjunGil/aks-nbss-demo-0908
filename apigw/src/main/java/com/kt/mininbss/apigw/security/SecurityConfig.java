package com.kt.mininbss.apigw.security;

import lombok.extern.log4j.Log4j2;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.reactive.EnableWebFluxSecurity;
import org.springframework.security.config.web.server.ServerHttpSecurity;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.oauth2.server.resource.authentication.ReactiveJwtAuthenticationConverterAdapter;
import org.springframework.security.web.server.SecurityWebFilterChain;
import org.springframework.security.web.server.csrf.CsrfToken;
import org.springframework.web.server.WebFilter;
import reactor.core.publisher.Mono;

/**
 * WebFlux 기반 보안 설정
 * auth.enabled 설정에 따라 인증을 토글할 수 있음
 * 
 * @author Cursor
 * @since 1.0.0
 */
@Configuration
@EnableWebFluxSecurity
@Log4j2
public class SecurityConfig {

    @Value("${auth.enabled:false}")
    private boolean authEnabled;

    /**
     * 보안 필터 체인 설정
     * auth.enabled=false: 모든 요청 permitAll
     * auth.enabled=true: OAuth2 JWT 인증 활성화
     */
    @Bean
    public SecurityWebFilterChain springSecurityFilterChain(ServerHttpSecurity http) {
        log.info("Security configuration loading... auth.enabled={}", authEnabled);
        
        if (!authEnabled) {
            log.info("Authentication disabled - all requests will be permitted");
            return http
                    .authorizeExchange(authorize -> authorize
                            .anyExchange().permitAll()
                    )
                    .csrf(ServerHttpSecurity.CsrfSpec::disable)
                    .httpBasic(ServerHttpSecurity.HttpBasicSpec::disable)
                    .formLogin(ServerHttpSecurity.FormLoginSpec::disable)
                    .build();
        }
        
        log.info("Authentication enabled - OAuth2 JWT Resource Server configuration applied");
        return http
                .authorizeExchange(authorize -> authorize
                        // Actuator 엔드포인트는 항상 허용
                        .pathMatchers("/actuator/**").permitAll()
                        // Swagger 관련 엔드포인트는 항상 허용
                        .pathMatchers("/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html").permitAll()
                        // 나머지는 인증 필요
                        .anyExchange().authenticated()
                )
                .oauth2ResourceServer(oauth2 -> oauth2
                        .jwt(jwt -> jwt
                                .jwtAuthenticationConverter(jwtAuthenticationConverter())
                        )
                )
                .csrf(ServerHttpSecurity.CsrfSpec::disable)
                .httpBasic(ServerHttpSecurity.HttpBasicSpec::disable)
                .formLogin(ServerHttpSecurity.FormLoginSpec::disable)
                .build();
    }

    /**
     * JWT 인증 컨버터 설정
     * Keycloak JWT 토큰을 Spring Security 인증 객체로 변환
     */
    @Bean
    public ReactiveJwtAuthenticationConverterAdapter jwtAuthenticationConverter() {
        JwtAuthenticationConverter converter = new JwtAuthenticationConverter();
        // Keycloak의 기본 설정 사용 (realm_access.roles, resource_access.{client}.roles)
        return new ReactiveJwtAuthenticationConverterAdapter(converter);
    }

    /**
     * CSRF 토큰을 응답 헤더에 포함시키는 필터
     * SPA 애플리케이션에서 CSRF 토큰을 사용할 수 있도록 함
     */
    @Bean
    public WebFilter csrfTokenHeaderFilter() {
        return (exchange, next) -> {
            Mono<CsrfToken> csrfToken = exchange.getAttribute(CsrfToken.class.getName());
            if (csrfToken != null) {
                return csrfToken.flatMap(token -> {
                    exchange.getResponse().getHeaders().add("X-CSRF-TOKEN", token.getToken());
                    return next.filter(exchange);
                });
            }
            return next.filter(exchange);
        };
    }
}

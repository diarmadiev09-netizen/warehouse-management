package kz.university.warehouse.config;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.access.AccessDeniedHandler;

import java.io.IOException;
import java.time.LocalDateTime;

/**
 * Spring Security баптауы: HTTP Basic, USER және ADMIN рөлдері (RBAC).
 *
 * <pre>
 *  Ашық:      /, статикалық UI файлдары, /api/public/**
 *  USER/ADMIN: барлық GET /api/**, POST /api/movements (құжат тіркеу)
 *  ADMIN:     анықтамалықтарды POST/PUT/DELETE, DELETE /api/movements/**, /api/admin/**
 * </pre>
 */
@Configuration
public class SecurityConfig {

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        http
            .csrf(csrf -> csrf.disable())                     // REST API: сессиясыз, cookie жоқ
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                .requestMatchers("/", "/index.html", "/css/**", "/js/**", "/favicon.ico", "/error").permitAll()
                .requestMatchers("/api/public/**").permitAll()
                .requestMatchers("/api/admin/**").hasRole("ADMIN")
                .requestMatchers(HttpMethod.GET, "/api/**").hasAnyRole("USER", "ADMIN")
                .requestMatchers(HttpMethod.POST, "/api/movements").hasAnyRole("USER", "ADMIN")
                .requestMatchers("/api/**").hasRole("ADMIN")
                .anyRequest().authenticated())
            .httpBasic(basic -> basic.authenticationEntryPoint(entryPoint()))
            .exceptionHandling(ex -> ex
                .authenticationEntryPoint(entryPoint())
                .accessDeniedHandler(accessDeniedHandler()));
        return http.build();
    }

    /** Демо-пайдаланушылар (құпиясөздер BCrypt-пен хэштеледі). */
    @Bean
    public UserDetailsService users(PasswordEncoder encoder,
                                    @Value("${app.security.admin.username}") String adminName,
                                    @Value("${app.security.admin.password}") String adminPass,
                                    @Value("${app.security.user.username}") String userName,
                                    @Value("${app.security.user.password}") String userPass) {
        return new InMemoryUserDetailsManager(
                User.withUsername(adminName).password(encoder.encode(adminPass)).roles("ADMIN").build(),
                User.withUsername(userName).password(encoder.encode(userPass)).roles("USER").build());
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    /** 401: аутентификация жоқ немесе қате. Браузердегі UI үшін WWW-Authenticate жіберілмейді. */
    private AuthenticationEntryPoint entryPoint() {
        return (request, response, ex) -> {
            if (!"XMLHttpRequest".equals(request.getHeader("X-Requested-With"))) {
                response.setHeader("WWW-Authenticate", "Basic realm=\"warehouse\"");
            }
            writeJson(request, response, 401, "Unauthorized", "Аутентификация қажет: логин мен құпиясөзді көрсетіңіз");
        };
    }

    /** 403: пайдаланушы танылды, бірақ рөлі жеткіліксіз. */
    private AccessDeniedHandler accessDeniedHandler() {
        return (request, response, ex) ->
                writeJson(request, response, 403, "Forbidden", "Бұл әрекетке құқығыңыз жоқ (ADMIN рөлі қажет)");
    }

    private static void writeJson(HttpServletRequest req, HttpServletResponse res, int status,
                                  String error, String message) throws IOException {
        res.setStatus(status);
        res.setContentType("application/json;charset=UTF-8");
        res.getWriter().write("""
                {"timestamp":"%s","status":%d,"error":"%s","message":"%s","path":"%s"}"""
                .formatted(LocalDateTime.now(), status, error, message, req.getRequestURI()));
    }
}

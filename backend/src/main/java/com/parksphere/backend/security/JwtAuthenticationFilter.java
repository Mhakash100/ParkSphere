package com.parksphere.backend.security;

import com.parksphere.backend.entity.Company;
import com.parksphere.backend.entity.User;
import com.parksphere.backend.repository.CompanyRepository;
import com.parksphere.backend.repository.UserRepository;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;
import java.util.Optional;

@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {
    private final JwtUtil jwtUtil;
    private final UserRepository userRepository;
    private final CompanyRepository companyRepository;

    public JwtAuthenticationFilter(JwtUtil jwtUtil, UserRepository userRepository, CompanyRepository companyRepository) {
        this.jwtUtil = jwtUtil;
        this.userRepository = userRepository;
        this.companyRepository = companyRepository;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
            throws ServletException, IOException {
        String authHeader = request.getHeader("Authorization");
        if (authHeader != null && authHeader.startsWith("Bearer ")) {
            String token = authHeader.substring(7);
            if (jwtUtil.validateToken(token)) {
                String email = jwtUtil.extractEmail(token);
                Optional<User> userOpt = userRepository.findByEmail(email);
                if (userOpt.isPresent()) {
                    User user = userOpt.get();
                    boolean userAllowed = Boolean.TRUE.equals(user.getActive())
                            && "APPROVED".equalsIgnoreCase(user.getStatus());
                    if (userAllowed && user.getCompanyId() != null
                            && !"CUSTOMER".equalsIgnoreCase(user.getRole())
                            && !"SUPER_ADMIN".equalsIgnoreCase(user.getRole())) {
                        Optional<Company> companyOpt = companyRepository.findById(user.getCompanyId());
                        userAllowed = companyOpt.isPresent()
                                && "APPROVED".equalsIgnoreCase(companyOpt.get().getStatus());
                    }
                    if (userAllowed) {
                        UsernamePasswordAuthenticationToken auth = new UsernamePasswordAuthenticationToken(
                                user, null, List.of(new SimpleGrantedAuthority("ROLE_" + user.getRole())));
                        SecurityContextHolder.getContext().setAuthentication(auth);
                    }
                }
            }
        }
        filterChain.doFilter(request, response);
    }
}

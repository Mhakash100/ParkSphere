package com.parksphere.backend.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.parksphere.backend.dtos.UserDTO;
import com.parksphere.backend.entity.User;
import com.parksphere.backend.repository.UserRepository;
import com.parksphere.backend.security.JwtUtil;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.when;

class AuthControllerTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private JwtUtil jwtUtil;

    @InjectMocks
    private AuthController authController;

    private final ObjectMapper objectMapper = new ObjectMapper();

    @BeforeEach
    void setUp() {
        MockitoAnnotations.openMocks(this);
    }

    @Test
    void loginResponseShouldNotExposePassword() throws Exception {
        // Given
        String email = "test@example.com";
        String password = "password123";
        String encodedPassword = "encodedPassword123";
        String token = "test-token";

        User user = new User();
        user.setId(1L);
        user.setName("Test User");
        user.setEmail(email);
        user.setPhone("1234567890");
        user.setPassword(encodedPassword);
        user.setRole("CUSTOMER");
        user.setStatus("APPROVED");
        user.setActive(true);
        user.setCompanyId(1L);
        user.setLocationId(1L);

        when(userRepository.findByEmail(email)).thenReturn(Optional.of(user));
        when(passwordEncoder.matches(password, encodedPassword)).thenReturn(true);
        when(jwtUtil.generateToken(email, "CUSTOMER")).thenReturn(token);

        // When
        ResponseEntity<?> response = authController.login(Map.of("email", email, "password", password));

        // Then
        assertNotNull(response);
        assertNotNull(response.getBody());
        assertInstanceOf(Map.class, response.getBody());

        @SuppressWarnings("unchecked")
        Map<String, Object> responseBody = (Map<String, Object>) response.getBody();

        assertTrue(responseBody.containsKey("token"));
        assertTrue(responseBody.containsKey("user"));

        // Serialization Test
        String jsonResponse = objectMapper.writeValueAsString(response.getBody());
        assertFalse(jsonResponse.contains("\"password\""), "Serialized JSON should not contain password field");
        assertFalse(jsonResponse.contains("encodedPassword123"), "Serialized JSON should not contain password value");

        Object userObj = responseBody.get("user");
        assertInstanceOf(UserDTO.class, userObj, "User in response should be an instance of UserDTO");
        
        UserDTO userDTO = (UserDTO) userObj;
        assertEquals(1L, userDTO.getId());
        assertEquals("Test User", userDTO.getName());
        assertEquals(email, userDTO.getEmail());
        assertEquals("1234567890", userDTO.getPhone());
        assertEquals("CUSTOMER", userDTO.getRole());
        assertEquals("APPROVED", userDTO.getStatus());
        assertTrue(userDTO.getActive());
        assertEquals(1L, userDTO.getCompanyId());
        assertEquals(1L, userDTO.getLocationId());
    }
}

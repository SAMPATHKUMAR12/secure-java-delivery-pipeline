package com.sam.welcome;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class WelcomeControllerTest {

    private final WelcomeController controller = new WelcomeController();

    @Test
    void greetsVisitorByName() {
        assertEquals("Welcome, Sam!", controller.welcome(" Sam ").get("message"));
    }

    @Test
    void greetsGuestWhenNameIsBlank() {
        assertEquals("Welcome, Guest!", controller.welcome("  ").get("message"));
    }
}

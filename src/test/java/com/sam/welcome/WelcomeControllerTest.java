package com.sam.welcome;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class WelcomeControllerTest {

    private final WelcomeController controller = new WelcomeController();

    @Test
    void greetsVisitorByName() {
        assertEquals("Welcome, Sam!", controller.welcome(" Sam ", "en").get("message"));
    }

    @Test
    void greetsGuestWhenNameIsBlank() {
        assertEquals("Welcome, Guest!", controller.welcome("  ", "en").get("message"));
    }

    @Test
    void greetsVisitorInGerman() {
        assertEquals("Willkommen, Sam!", controller.welcome("Sam", "de").get("message"));
    }
}

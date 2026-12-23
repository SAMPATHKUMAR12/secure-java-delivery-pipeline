package com.sam.welcome;

import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class WelcomeController {

    @GetMapping("/api/welcome")
    public Map<String, String> welcome(
            @RequestParam(defaultValue = "Guest") String name,
            @RequestParam(defaultValue = "en") String lang) {
        String visitor = name.isBlank() ? "Guest" : name.strip();
        String greeting = "de".equals(lang) ? "Willkommen" : "Welcome";
        return Map.of("message", greeting + ", " + visitor + "!");
    }
}

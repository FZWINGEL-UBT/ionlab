
# -*- coding: utf-8 -*-
"""Unterprogramm: LEDs testen – UP/DOWN bewegen, SELECT toggeln, BACK zurück."""

from hardware.gpio_outputs import (
    led_count, get_led_state, toggle_led, get_led_name
)

def output_test_leds(lcd, get_event):
    selected = 0
    window_top = 0
    n = led_count()

    def clamp():
        nonlocal selected, window_top
        if selected < 0: selected = 0
        if selected >= n: selected = n - 1
        if selected < window_top:
            window_top = selected
        elif selected >= window_top + 4:
            window_top = selected - 3
        max_top = max(0, n - 4)
        if window_top > max_top:
            window_top = max_top

    def render():
        lcd.clear()
        for row in range(4):
            idx = window_top + row
            if idx < n:
                name = get_led_name(idx)
                state = "ON " if get_led_state(idx) else "OFF"
                prefix = ">" if idx == selected else " "
                lcd.text(f"{prefix} {name:12s} [{state}]".strip()[:20], row + 1)
            else:
                lcd.text("", row + 1)
        lcd.text("SEL=Toggle BACK<-", 4)

    render()
    while True:
        ev = get_event(timeout=0.2)
        if ev == "UP":
            selected -= 1
            clamp(); render()
        elif ev == "DOWN":
            selected += 1
            clamp(); render()
        elif ev == "SELECT":
            toggle_led(selected)
            render()
        elif ev == "BACK":
            break

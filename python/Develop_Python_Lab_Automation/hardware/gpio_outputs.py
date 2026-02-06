
# -*- coding: utf-8 -*-
"""GPIO-Ausgänge: 8 Relais + 3 LEDs. Logische Zustände + Umschalten."""

import RPi.GPIO as GPIO
from config import (
    RELAY_PINS, RELAY_ACTIVE_LOW, RELAY_NAMES,
    LED_PINS, LED_ACTIVE_LOW, LED_NAMES
)

# Interner Zustand (logisch): True=EIN, False=AUS
_relay_states = [False] * len(RELAY_PINS)
_led_states   = [False] * len(LED_PINS)

def _logical_to_gpio(on: bool, active_low: bool):
    if active_low:
        return GPIO.LOW if on else GPIO.HIGH
    else:
        return GPIO.HIGH if on else GPIO.LOW

def setup_outputs():
    """Pins als Ausgang setzen und initial AUS schreiben."""
    GPIO.setmode(GPIO.BCM)
    for pin in RELAY_PINS:
        GPIO.setup(pin, GPIO.OUT, initial=_logical_to_gpio(False, RELAY_ACTIVE_LOW))
    for pin in LED_PINS:
        GPIO.setup(pin, GPIO.OUT, initial=_logical_to_gpio(False, LED_ACTIVE_LOW))

def cleanup_outputs():
    """Optional: Ausgänge aus, dann GPIO freigeben (wird in main.py aufgerufen)."""
    try:
        all_relays_off()
        all_leds_off()
    except Exception:
        pass
    finally:
        # GPIO.cleanup() macht main.py zentral
        pass

# --- Relais API ---

def relay_count():
    return len(RELAY_PINS)

def get_relay_state(i: int) -> bool:
    return _relay_states[i]

def set_relay(i: int, on: bool):
    _relay_states[i] = bool(on)
    GPIO.output(RELAY_PINS[i], _logical_to_gpio(_relay_states[i], RELAY_ACTIVE_LOW))

def toggle_relay(i: int):
    set_relay(i, not _relay_states[i])

def all_relays_off():
    for i in range(relay_count()):
        set_relay(i, False)

def all_relays_on():
    for i in range(relay_count()):
        set_relay(i, True)


# Für Anzeigezwecke
def get_relay_name(i: int) -> str:
    return RELAY_NAMES[i] if i < len(RELAY_NAMES) else f"Relais {i+1}"

# --- LED API ---

def led_count():
    return len(LED_PINS)

def get_led_state(i: int) -> bool:
    return _led_states[i]

def set_led(i: int, on: bool):
    _led_states[i] = bool(on)
    GPIO.output(LED_PINS[i], _logical_to_gpio(_led_states[i], LED_ACTIVE_LOW))

def toggle_led(i: int):
    set_led(i, not _led_states[i])

def all_leds_off():
    for i in range(led_count()):
        set_led(i, False)


def all_leds_on():
    for i in range(led_count()):
        set_led(i, True)

def get_led_name(i: int) -> str:
    return LED_NAMES[i] if i < len(LED_NAMES) else f"LED {i+1}"

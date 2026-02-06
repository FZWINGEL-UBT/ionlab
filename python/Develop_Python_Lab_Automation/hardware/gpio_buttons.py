
# -*- coding: utf-8 -*-
"""Tasten-Handling: GPIO Setup, Interrupts, Event-Queue und get_event()."""

import time
from collections import deque
import RPi.GPIO as GPIO
from config import BTN_UP, BTN_DOWN, BTN_SELECT, BTN_BACK, DEBOUNCE_MS

# Ereignis-Queue
_events = deque()

def _button_callback(channel):
    name = {
        BTN_UP: "UP",
        BTN_DOWN: "DOWN",
        BTN_SELECT: "SELECT",
        BTN_BACK: "BACK",
    }.get(channel, f"GPIO-{channel}")
    _events.append(name)

def setup_gpio():
    GPIO.setmode(GPIO.BCM)
    for pin in (BTN_UP, BTN_DOWN, BTN_SELECT, BTN_BACK):
        GPIO.setup(pin, GPIO.IN, pull_up_down=GPIO.PUD_UP)
        GPIO.add_event_detect(pin, GPIO.FALLING, callback=_button_callback, bouncetime=DEBOUNCE_MS)

def cleanup_gpio():
    try:
        GPIO.cleanup()
    except Exception:
        pass

def get_event(timeout=None):
    """
    Gibt das nächste Ereignis aus der Queue zurück (z. B. 'UP', 'DOWN', 'SELECT', 'BACK').
    timeout: Sekunden (float) – wartet bis dahin auf ein Event, sonst None.
    """
    end_ts = (time.time() + timeout) if timeout else None
    while True:
        if _events:
            return _events.popleft()
        if end_ts is not None and time.time() >= end_ts:
            return None
        time.sleep(0.01)

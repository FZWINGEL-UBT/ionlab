
# -*- coding: utf-8 -*-
"""
Programm 1: LED-Lauflicht
- Läuft in einer Schleife und nutzt die LED-Ausgänge.
- Programmspezifische Anzeige (Titel/Hinweise).
- Beenden: CANCEL (sofort) oder BACK (zurück ins Menü).
- SELECT: Start/Stop
- UP/DOWN: Geschwindigkeit +/- (50..1000 ms)
"""

import time
from hardware.gpio_outputs import led_count, set_led, all_leds_off, get_led_name

def program1(lcd, get_event):
    n = led_count()
    if n == 0:
        lcd.text("Keine LEDs konfig.", 1)
        lcd.text("BACK=zurück", 2)
        while True:
            if get_event(timeout=0.3) in ("BACK", "CANCEL"):
                return

    dwell_ms = 200   # Schrittzeit
    running = True
    idx = 0
    next_ts = 0

    def render_status():
        lcd.clear()
        lcd.text("Programm 1: LEDs", 1)
        lcd.text(f"Modus: {'RUN' if running else 'STOP'}", 2)
        lcd.text(f"Zeit: {dwell_ms:4d} ms", 3)
        # Hilfe nur wenn Platz in letzter Zeile
        lcd.text("SEL Start/Stop", 4)  # Hinweis unten

    def show_step(i):
        # Eine LED ein, alle anderen aus
        all_leds_off()
        set_led(i, True)
        name = get_led_name(i)
        lcd.text(f"Aktiv: {name[:14]}", 1)  # Titelzeile updaten

    try:
        render_status()
        while True:
            ev = get_event(timeout=0.02)

            # Eingaben
            if ev == "SELECT":
                running = not running
                render_status()
                next_ts = 0  # sofortige Reaktion
            elif ev == "UP":
                dwell_ms = min(1000, dwell_ms + 50)
                render_status()
            elif ev == "DOWN":
                dwell_ms = max(50, dwell_ms - 50)
                render_status()
            elif ev in ("BACK", "CANCEL"):
                return

            # Lauflicht
            now = time.time()
            if running and now >= next_ts:
                show_step(idx)
                idx = (idx + 1) % n
                next_ts = now + (dwell_ms / 1000.0)
    finally:
        # Failsafe: LEDs aus beim Verlassen
        all_leds_off()

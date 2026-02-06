
# -*- coding: utf-8 -*-
"""Stoppuhr-Unterprogramm: SELECT Start/Stop, UP Reset, BACK zurück."""

import time

def sub_stopwatch(lcd, get_event):
    running = False
    start_ts = None
    elapsed = 0.0
    while True:
        lcd.text(f"Stoppuhr: {elapsed:6.1f}s", 1)
        lcd.text("SELECT Start/Stop",          2)
        lcd.text("UP Reset",                   3)
        lcd.text("BACK Zurück",                4)

        ev = get_event(timeout=0.2)
        now = time.time()
        if running and start_ts is not None:
            elapsed = now - start_ts

        if ev == "SELECT":
            if running:
                running = False
                start_ts = None
            else:
                running = True
                start_ts = now
        elif ev == "UP":
            elapsed = 0.0
            if running:
                start_ts = now
        elif ev == "BACK":
            break

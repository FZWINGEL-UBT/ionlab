
# -*- coding: utf-8 -*-
"""Einfaches Info-Unterprogramm."""

import time

def show_info(lcd, get_event):
    lcd.text("Demo-Menüsystem", 1)
    lcd.text("20x4 LCD + Tasten", 2)
    lcd.text("SELECT=weiter",     3)
    lcd.text("BACK=zurück",       4)
    while True:
        ev = get_event(timeout=0.5)
        if ev in ("BACK", "SELECT"):
            break

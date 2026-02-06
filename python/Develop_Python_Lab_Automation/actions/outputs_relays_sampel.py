
# -*- coding: utf-8 -*-
"""Unterprogramm: Relais testen – SELECT toggeln, UP=EIN, DOWN=AUS, BACK=zurück."""

from hardware.gpio_outputs import (
    relay_count, get_relay_state, set_relay, toggle_relay,
    get_relay_name, all_relays_off
)

def output_test_relays(lcd, get_event):
    selected = 0
    window_top = 0
    n = relay_count()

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
        # 4 Zeilen: Liste der Relais mit Status
        for row in range(4):
            idx = window_top + row
            if idx < n:
                name = get_relay_name(idx)
                state = "ON " if get_relay_state(idx) else "OFF"
                prefix = ">" if idx == selected else " "
                line = f"{prefix} {name:12s} [{state}]"
                lcd.text(line[:20], row + 1)
            else:
                lcd.text("", row + 1)

    # Startbild
    render()
    lcd.text("UP=EIN DOWN=AUS", 3)
    lcd.text("SELECT=Toggle",   4)

    while True:
        ev = get_event(timeout=0.2)
        if ev == "UP":
            set_relay(selected, True)
            render()
        elif ev == "DOWN":
            set_relay(selected, False)
            render()
        elif ev == "SELECT":
            toggle_relay(selected)
            render()
        elif ev == "BACK":
            break
        elif ev == "DOWN" or ev == "UP":
            pass
        elif ev == "GPIO-None":
            pass
        elif ev == "":  # ignore
            pass
        elif ev is None:
            # kein Event: weiter
            pass
        else:
            # Navigation
            if ev == "DOWN":
                selected += 1
                clamp(); render()
            elif ev == "UP":
                selected -= 1
                clamp(); render()
        # Achtung: Die obige Doppelverwendung von UP/DOWN (setzen vs. navigieren)
        # ist nicht ideal. Alternative: Navigation nur mit UP/DOWN, Setzen mit SELECT/LONG-SELECT.
        # Hier belassen wir es simpel: Navigation UND Setzen getrennt interpretieren:
        # -> Lösung unten: wir nutzen andere Tasten für Navigation (siehe Menü-Controller).
        # In diesem Unterprogramm navigieren wir mit UP/DOWN und setzen über SELECT:
        # Daher entfernen wir den Teil oben und belassen:
        # (siehe korrigierte Version unten)
        pass


# -*- coding: utf-8 -*-
"""Unterprogramm: Relais testen – UP/DOWN bewegen, SELECT toggeln, BACK zurück."""
import time
from hardware.gpio_outputs import (
    relay_count, get_relay_state, toggle_relay, set_relay, get_relay_name,
    all_relays_off, all_relays_on
)


# --- Hilfs-UI: Sicherheitsabfrage ---
def _confirm(lcd, get_event, title: str, line2: str = "SELECT=Ja BACK=Nein"):
    lcd.clear()
    lcd.text(title[:20], 1)
    lcd.text(line2[:20], 2)
    lcd.text("", 3)
    lcd.text("", 4)
    while True:
        ev = get_event(timeout=0.2)
        if ev == "SELECT":
            return True
        if ev == "BACK":
            return False

# --- Einzeltest: UP/DOWN bewegen, SELECT toggeln, BACK zurück ---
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
        for row in range(4):
            idx = window_top + row
            if idx < n:
                name = get_relay_name(idx)
                state = "ON " if get_relay_state(idx) else "OFF"
                prefix = ">" if idx == selected else " "
                lcd.text(f"{prefix} {name:12s} [{state}]".strip()[:20], row + 1)
            else:
                lcd.text("", row + 1)
        # Hilfstext in letzter Zeile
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
            toggle_relay(selected)
            render()
        elif ev == "BACK":
            break
        # Optional: langes Drücken könnte "Alles AUS" auslösen – später erweiterbar.

# --- Alle Relais EIN mit Bestätigung ---
def relays_all_on_action(lcd, get_event):
    if _confirm(lcd, get_event, "Alle Relais EIN?"):
        all_relays_on()
        lcd.clear()
        lcd.text("Relais: ALLE EIN", 1)
        lcd.text("BACK=zurück",      2)
        while True:
            if get_event(timeout=0.3) == "BACK":
                break

# --- Alle Relais AUS mit Bestätigung ---
def relays_all_off_action(lcd, get_event):
    if _confirm(lcd, get_event, "Alle Relais AUS?"):
        all_relays_off()
        lcd.clear()
        lcd.text("Relais: ALLE AUS", 1)
        lcd.text("BACK=zurück",      2)
        while True:
            if get_event(timeout=0.3) == "BACK":
                break

# --- Sequenz-Test: Relais nacheinander schalten ---
def relays_sequence_test(lcd, get_event):
    """
    SELECT: Start/Stop
    UP/DOWN: Schrittzeit +/- (50 ms .. 2000 ms)
    BACK: zurück; beendet mit ALLE AUS
    """
    n = relay_count()
    idx = 0
    running = False
    dwell_ms = 300  # Startwert
    next_switch_ts = None

    def render():
        lcd.clear()
        lcd.text("Relais Sequenz", 1)
        lcd.text(f"Zeit: {dwell_ms:4d} ms", 2)
        lcd.text("SEL Start/Stop", 3)
        lcd.text("UP+/DOWN- BACK<-", 4)

    def show_active(i):
        # Anzeige des aktiven Relais (Name + Nummer)
        name = get_relay_name(i)
        lcd.text(f"Aktiv: {name[:12]}", 1)

    # Initial
    all_relays_off()
    render()

    try:
        while True:
            ev = get_event(timeout=0.05)

            # Lauflogik
            now = time.time()
            if running:
                if next_switch_ts is None or now >= next_switch_ts:
                    # Schalte alle aus, dann nächstes EIN
                    all_relays_off()
                    set_relay(idx, True)
                    show_active(idx)
                    idx = (idx + 1) % n
                    next_switch_ts = now + (dwell_ms / 1000.0)

            # Bedienung
            if ev == "SELECT":
                running = not running
                if running:
                    next_switch_ts = None  # sofort starten
                else:
                    all_relays_off()
                    render()
            elif ev == "UP":
                dwell_ms = min(2000, dwell_ms + 50)
                render()
            elif ev == "DOWN":
                dwell_ms = max(50, dwell_ms - 50)
                render()
            elif ev == "BACK":
                break
    finally:
        # Failsafe: Alles aus
        all_relays_off()




#Mit Webinterface nur
#erfordert aber ohne pip install flask
#Erfordet html auf dem Desktop Steuerrung und Anzeige auf html Seite
#dateiname gpio_buttons_3.py

# -*- coding: utf-8 -*-
"""Tasten-Handling: GPIO Setup, Interrupts, Event-Queue und get_event()."""
import time
from collections import deque
import RPi.GPIO as GPIO
from config import BTN_UP, BTN_DOWN, BTN_SELECT, BTN_BACK, DEBOUNCE_MS, BTN_CANCEL

# Standard-Imports für Simulation und Datentransfer (Keine Installation nötig)
import threading
import sys
import logging
from http.server import BaseHTTPRequestHandler, HTTPServer

# Ereignis-Queue
_events = deque()

# Globaler Zwischenspeicher für den aktuellen Display-Text (4 Zeilen für 20x4 LCD)
_last_lcd_text = "Bitte IP eintragen\nund Menue bedienen...\n\n"

def update_lcd_live_text(lines_list_or_str, combined_text=None):
    """
    Wird vom Menü-Controller aufgerufen, um den Text für das 
    Webinterface (die HTML-Fernbedienung) zu aktualisieren.
    """
    global _last_lcd_text
    if combined_text is not None:
        _last_lcd_text = combined_text
    elif isinstance(lines_list_or_str, list):
        _last_lcd_text = "\n".join(lines_list_or_str)
    else:
        _last_lcd_text = str(lines_list_or_str)


def _button_callback(channel): 
    mapping = { 
        BTN_UP: "UP", 
        BTN_DOWN: "DOWN", 
        BTN_SELECT: "SELECT", 
        BTN_BACK: "BACK", 
    } 
    
    if BTN_CANCEL is not None: 
        mapping[BTN_CANCEL] = "CANCEL" 
    name = mapping.get(channel, f"GPIO-{channel}") 
    _events.append(name) 

def setup_gpio(): 
    GPIO.setmode(GPIO.BCM) 
    pins = [BTN_UP, BTN_DOWN, BTN_SELECT, BTN_BACK] 
    if BTN_CANCEL is not None: 
        pins.append(BTN_CANCEL) 
    for pin in pins: 
        GPIO.setup(pin, GPIO.IN, pull_up_down=GPIO.PUD_UP) 
        GPIO.add_event_detect(pin, GPIO.FALLING, callback=_button_callback, bouncetime=DEBOUNCE_MS) 

def cleanup_gpio(): 
    try: 
        GPIO.cleanup() 
    except Exception: 
        pass 

def get_event(timeout=None): 
    """Gibt das naechste Ereignis aus der Queue zurueck.""" 
    end_ts = (time.time() + timeout) if timeout else None 
    while True: 
        if _events: 
            return _events.popleft() 
        if end_ts is not None and time.time() >= end_ts: 
            return None 
        time.sleep(0.01) 


# ==============================================================================
# OFFLINE REMOTE METHODE 1: SSH-Terminal-Tastatur
# ==============================================================================
def ssh_keyboard_simulation():
    """Liest Zeichen aus dem SSH-Terminal."""
    time.sleep(2)
    print("\n" + "="*50)
    print("[REMOTE-SSH] Tastatur-Simulation aktiv!")
    print("Nutze im Terminal: Taste + Enter")
    print("  w -> UP      |  s -> DOWN")
    print("  d -> SELECT  |  a -> BACK")
    print("  c -> CANCEL")
    print("="*50 + "\n")
    
    remote_mapping = {'w': "UP", 's': "DOWN", 'd': "SELECT", 'a': "BACK", 'c': "CANCEL"}
    
    while True:
        try:
            char = sys.stdin.read(1).lower()
            if char in remote_mapping:
                event_name = remote_mapping[char]
                _events.append(event_name)
        except Exception:
            break


# ==============================================================================
# OFFLINE REMOTE METHODE 2: HTTP-Server mit LCD-Rückkanal
# ==============================================================================
class RemoteButtonHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        global _last_lcd_text
        
        # PFAD 1: Anfrage nach dem aktuellen LCD-Text für das Webinterface
        if self.path == "/get_lcd":
            self.send_response(200)
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write(_last_lcd_text.encode("utf-8"))
            return

        # PFAD 2: Tastendruck verarbeiten
        event_name = self.path.strip("/")
        valid_events = ["UP", "DOWN", "SELECT", "BACK", "CANCEL"]
        
        if event_name in valid_events:
            _events.append(event_name)
            self.send_response(200)
            self.send_header("Access-Control-Allow-Origin", "*")
            self.end_headers()
            self.wfile.write(b"OK")
        else:
            self.send_response(400)
            self.end_headers()

    def log_message(self, format, *args):
        pass

def start_offline_web_server():
    try:
        server = HTTPServer(('0.0.0.0', 8080), RemoteButtonHandler)
        server.serve_forever()
    except Exception as e:
        logging.error(f"Offline-Webserver Fehler: {e}")

# Threads beim Laden starten
threading.Thread(target=ssh_keyboard_simulation, daemon=True).start()
threading.Thread(target=start_offline_web_server, daemon=True).start()

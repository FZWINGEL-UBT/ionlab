
#Mit Webinterface nur
#erfordert aber ohne pip install flask
#Erfordet html auf dem Desktop   Bassierend auf gpio_buttons_3.py ausbesserugnen
#dateiname gpio_buttons_5.py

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

# Thread-Sicherheit für die Queue und Variablen-Zugriffe
_queue_lock = threading.Lock()
_events = deque()

# Wörterbuch zum Speichern der letzten Auslösezeit pro Pin (Software-Debounce)
_last_press_time = {}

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
    global _last_press_time
    current_time = time.time()
    
    # Berechne die Entprellzeit in Sekunden (z.B. 200ms = 0.2s)
    debounce_sec = DEBOUNCE_MS / 1000.0
    
    # Software-Debounce Prüfung
    last_time = _last_press_time.get(channel, 0)
    if (current_time - last_time) < debounce_sec:
        return  # Ignoriere das Prell-Signal (Doppelklick)
        
    _last_press_time[channel] = current_time

    mapping = { 
        BTN_UP: "UP", 
        BTN_DOWN: "DOWN", 
        BTN_SELECT: "SELECT", 
        BTN_BACK: "BACK", 
    } 
    
    if BTN_CANCEL is not None: 
        mapping[BTN_CANCEL] = "CANCEL" 
    name = mapping.get(channel, f"GPIO-{channel}") 
    
    with _queue_lock:
        _events.append(name) 

def setup_gpio(): 
    GPIO.setmode(GPIO.BCM) 
    pins = [BTN_UP, BTN_DOWN, BTN_SELECT, BTN_BACK] 
    if BTN_CANCEL is not None: 
        pins.append(BTN_CANCEL) 
    for pin in pins: 
        GPIO.setup(pin, GPIO.IN, pull_up_down=GPIO.PUD_UP) 
        # bouncetime bleibt als grober Vorfilter aktiv, die Hauptarbeit macht nun die Callback-Funktion
        GPIO.add_event_detect(pin, GPIO.FALLING, callback=_button_callback, bouncetime=DEBOUNCE_MS) 

def cleanup_gpio(): 
    try: 
        GPIO.cleanup() 
    except Exception: 
        pass 

def get_event(timeout=None): 
    """Gibt das naechste Ereignis aus der Queue zurueck ohne die CPU zu blockieren.""" 
    end_ts = (time.time() + timeout) if timeout else None 
    while True: 
        with _queue_lock:
            if _events: 
                return _events.popleft() 
        
        if end_ts is not None and time.time() >= end_ts: 
            return None 
        
        # Reduziert auf 10ms (0.01), um Tastenbefehle sofort ohne spürbare 
        # Verzögerung an das Hauptmenü weiterzureichen.
        time.sleep(0.01) 

# ==============================================================================
# OFFLINE REMOTE METHODE 2: HTTP-Server mit LCD-Rückkanal
# ==============================================================================
class RemoteButtonHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        global _last_lcd_text
        
        # Bereinige den Pfad von Parametern (falls die HTML-Seite Caching-Schutz nutzt)
        clean_path = self.path.split('?')[0].strip("/")
        
        # PFAD 1: Anfrage nach dem aktuellen LCD-Text für das Webinterface
        if clean_path == "get_lcd":
            self.send_response(200)
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write(_last_lcd_text.encode("utf-8"))
            return

        # PFAD 2: Tastendruck verarbeiten
        valid_events = ["UP", "DOWN", "SELECT", "BACK", "CANCEL"]
        
        if clean_path in valid_events:
            with _queue_lock:
                _events.append(clean_path)
            self.send_response(200)
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Content-Type", "text/plain")
            self.end_headers()
            self.wfile.write(b"OK")
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, format, *args):
        # Unterdrückt Log-Spam im Terminal für flüssigere Anzeige
        pass

def start_offline_web_server():
    try:
        # Port 8080 öffnen auf allen Schnittstellen
        server = HTTPServer(('0.0.0.0', 8080), RemoteButtonHandler)
        server.serve_forever()
    except Exception as e:
        logging.error(f"Offline-Webserver Fehler: {e}")

# Threads beim Laden starten
threading.Thread(target=start_offline_web_server, daemon=True).start()

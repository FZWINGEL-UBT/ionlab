import time
import logging
import can

class CanHandler:
    """Kapselt die gesamte CAN-Bus-Kommunikation und Datenpufferung."""
    
    def __init__(self, channel='can0', bustype='socketcan', bitrate=500000):
        self.channel = channel
        self.bustype = bustype
        self.bitrate = bitrate
        self.bus = None
        
        # Puffer für exakt 10 Nachrichten (IDs und Byte-Inhalte)
        self.can_nachrichten_id = [0x001] * 10
        self.can_nachrichten_inhalt = [b'\x00\x01\x01\x01\x02\x01\x03\x01'] * 10

    def open_bus(self, can_filter=None):
        """Öffnet den CAN-Bus mit optionalen ID-Filtern."""
        try:
            self.bus = can.interface.Bus(
                channel=self.channel, 
                bustype=self.bustype, 
                bitrate=self.bitrate, 
                can_filters=can_filter
            )
            time.sleep(0.5)
            return True
        except Exception as e:
            logging.error(f"Fehler beim Öffnen des CAN-Busses: {e}")
            return False

    def close_bus(self):
        """Schließt den CAN-Bus sauber."""
        if self.bus:
            try:
                self.bus.shutdown()
            except:
                pass
            self.bus = None

    def send_message(self, arb_id, data, is_extended=True):
        """Sendet ein einzelnes CAN-Telegramm."""
        if self.bus:
            try:
                msg = can.Message(arbitration_id=arb_id, data=data, is_extended_id=is_extended)
                self.bus.send(msg)
                return True
            except Exception as e:
                logging.error(f"Fehler beim Senden der ID {hex(arb_id)}: {e}")
        return False

    def read_channel_messages(self, get_event):
        """
        Liest kontinuierlich exakt 10 CAN-Nachrichten ein.
        Integriert die korrigierte, blockierungsfreie Taster-Abfrage.
        Gibt True bei Erfolg zurück, False bei Abbruch (BACK/CANCEL).
        """
        if not self.bus:
            return False

        i = 0
        while i < 10:
            # Taster/UI-Events mit kurzem Timeout abfragen
            ev = get_event(timeout=0.05)
            if ev == "CANCEL":
                return False  # Abbruch signalisieren

            # CAN-Paket abholen (nicht-blockierend via Timeout)
            msg = self.bus.recv(timeout=0.2)
            if msg is None:
                # Kein Frame -> Schleife wiederholen, i bleibt unverändert!
                continue

            # Gültiges Paket empfangen -> Speichern
            self.can_nachrichten_id[i] = msg.arbitration_id
            self.can_nachrichten_inhalt[i] = msg.data
            i += 1
            time.sleep(0.05)
            
        return True

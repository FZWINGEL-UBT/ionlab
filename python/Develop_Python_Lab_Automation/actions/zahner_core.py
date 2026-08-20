#Version 14.08.2026
#Neue überarbeitete Version für die CAN Steuerung.
#CAN und Thaes swerden als Objekte behandelt und stehen in seperaten Klassen auch für andere Unterprogramme zur Verfügung
#Keine Threads mehr enthalten keine Fehlerbehandlung mehr
#Basytec erhält meldgun erst, wenn Messung abgeschlossen




import sys
import os
import logging
from config import Geraet, IP, Speicher_Ort, LED_PINS
from hardware.gpio_outputs import (
    get_relay_state, set_relay, toggle_relay,
     all_relays_off, set_led
)
import requests
import time
import struct
import signal
import pickle
import RPi.GPIO as GPIO
#rom rpi_lcd import LCD
#HeartBeat import
import threading
import json
from actions.can_handler import CanHandler
from actions.thales_handler import ThalesHandler


#------Informationen Allgemein:
#Pinbelegung: Taster:
#       GPIO- PIN (Verwenung im Code)
#------------4---------
#---24------18-----12--
#-----------23---------
#       realer- PIN (auf dem PI)
#------------7---------
#---18-----12-----32--
#-----------16---------
LED_PINS = (0, 1, 2)
#logging.basicConfig(format='%(asctime)s %(message)s', level=logging.DEBUG, handlers=[logging.FileHandler("test_log.log"),logging.StreamHandler()])
#logger = logging.getLogger(__name__)
logging.basicConfig(format='%(asctime)s %(message)s', level=logging.DEBUG, handlers=[logging.FileHandler("heat.log",mode='a'),logging.StreamHandler()])

def statusAnzege(lcd, anzeigeWert, Wert):
    #Anzeige grün alles ok -- Warten auf signale
    #Anzeige grün + Orange Daten werden verarbeitet
    #Anzeige Rot Fehler
    #Anzeige bestetigen
    text= " fuer Kanal "+ str(Wert)
    if anzeigeWert==1:
        lcd.text("Warte auf Werte",1)        
        lcd.text(text, 2)
        lcd.text("Phase 1/5 laeuft",3)
        lcd.text("",4)
    if anzeigeWert==2:
        lcd.text("Warte erhalten ",1)
        lcd.text(text, 2)
        lcd.text("Phase 2/5 laeuft",3)
        lcd.text("",4)
    if anzeigeWert==3:
        lcd.text("Warte gültig ",1)
        lcd.text(text, 2)
        lcd.text("Phase 3/5 laeuft",3)
        lcd.text("",4)
    if anzeigeWert==4:
        lcd.text("Werte verarbeiten",1)
        lcd.text(text, 2)
        lcd.text("Phase 4/5 laeuft",3)
        lcd.text("",4)
    if anzeigeWert==5:
        lcd.text("Messung laeuft",1)
        lcd.text(text, 2)
        lcd.text("Phase 5/5 laeuft",3)
        lcd.text("",4)
    if anzeigeWert==6:
        lcd.text("Messung Ende",1)
        lcd.text("Messung Ende", 2)
        lcd.text("Messung Ende",3)
        lcd.text("Messung Ende",4)
        time.sleep(5)
        #lcd.clear()

#def main_function(lcd, get_event, lese_Data):
def main_function(lcd, get_event):
    # WICHTIG: Erhöhen Sie das Timeout (z. B. 300 Sekunden für 5 Minuten),
    # je nachdem wie lange Ihre EIS-Messung im Normalfall maximal dauert!
    MESSUNG_TIMEOUT_SEKUNDEN = 300.0      #aktuell 24h
    mein_CAN=CanHandler()
    #Speicher erhaltender Nachrichten
    offset=0
    vergleich=0
    parameter1=0
    
    # datei="config.json"
    default_config = {
        "Geraet": 1,
        "IP": "10.10.4.30",
        "Speicher_Ort": "C:\\daten"
    }
    config = default_config.copy()

    # Interrupt einrichten
    #GPIO.add_event_detect(INTERRUPT_PIN, GPIO.FALLING, callback=interrupt_callback, bouncetime=300)    
    # Variables required for setup of measurement
 
    config["Geraet"]=Geraet
    config["IP"]=IP
    config["Speicher_Ort"]=Speicher_Ort
    meinThales=ThalesHandler(config["IP"],config["Speicher_Ort"])
    measurement_param=dict()
    logging.basicConfig(filename='program.log',format='%(asctime)s %(message)s', level=logging.DEBUG,filemode='a')
    fehlerspeicher=0
    ##
    #Deklaration Nachrichten IDs
    if config["Geraet"]==1:
        offset=0    #0 => Kanal 1 bis 8     8 => Kanal 9 bis 16     16 => Kanal 17 bis 24     24 => Kanal 25 bis 32
        #ID's für Kanal 1-8
        can_ids = [[0x100, 0x101, 0x102, 0x103, 0x104, 0x105, 0x106, 0x107, 0x108, 0x109],[0x110, 0x111, 0x112, 0x113, 0x114, 0x115, 0x116, 0x117, 0x118, 0x119],[0x120, 0x121, 0x122, 0x123, 0x124, 0x125, 0x126, 0x127, 0x128, 0x129],[0x130, 0x131, 0x132, 0x133, 0x134, 0x135, 0x136, 0x137, 0x138, 0x139], [0x140, 0x141, 0x142, 0x143, 0x144, 0x145, 0x146, 0x147, 0x148, 0x149],[0x150, 0x151, 0x152, 0x153, 0x154, 0x155, 0x156, 0x157, 0x158, 0x159],[0x160, 0x161, 0x162, 0x163, 0x164, 0x165, 0x166, 0x167, 0x168, 0x169], [0x170, 0x171, 0x172, 0x173, 0x174, 0x175, 0x176, 0x177, 0x178, 0x179] ]
        antwortID=[0x501,0x502,0x503,0x504,0x505,0x506,0x507,0x508]
    elif config["Geraet"]==2:
        offset=8    #0 => Kanal 1 bis 8     8 => Kanal 9 bis 16     16 => Kanal 17 bis 24     24 => Kanal 25 bis 32
        #ID's für Kanal 9-16
        can_ids = [[0x200, 0x201, 0x202, 0x203, 0x204, 0x205,0x206, 0x207, 0x208, 0x209],[0x210, 0x211, 0x212, 0x213, 0x214, 0x215, 0x216, 0x217, 0x218, 0x219],[0x220, 0x221, 0x222, 0x223, 0x224, 0x225, 0x226, 0x227, 0x228, 0x229],[0x230, 0x231, 0x232, 0x233, 0x234, 0x235, 0x236, 0x237, 0x238, 0x239], [0x240, 0x241, 0x242, 0x243, 0x244, 0x245, 0x246, 0x247, 0x248, 0x249],[0x250, 0x251, 0x252, 0x253, 0x254, 0x255, 0x256, 0x257, 0x258, 0x259],[0x260, 0x261, 0x262, 0x263, 0x264, 0x265, 0x266, 0x267, 0x268, 0x269], [0x270, 0x271, 0x272, 0x273, 0x274, 0x275, 0x276, 0x277, 0x278, 0x279] ]
        antwortID=[0x509,0x510,0x511,0x512,0x513,0x514,0x515,0x516]
    elif config["Geraet"]==3:
        offset=16
        #ID's für Kanal 17-24
        can_ids = [[0x300, 0x301, 0x302, 0x303, 0x304, 0x305, 0x306, 0x307, 0x308, 0x309],[0x310, 0x311, 0x312, 0x313, 0x314, 0x315, 0x316, 0x317, 0x318, 0x319],[0x320, 0x321, 0x322, 0x323, 0x324, 0x325, 0x326, 0x327, 0x328, 0x329],[0x330, 0x331, 0x332, 0x333, 0x334, 0x335, 0x336, 0x337, 0x338, 0x339], [0x340, 0x341, 0x342, 0x343, 0x344, 0x345, 0x346, 0x347, 0x348, 0x349],[0x350, 0x351, 0x352, 0x353, 0x354, 0x355, 0x356, 0x357, 0x358, 0x359],[0x360, 0x361, 0x362, 0x363, 0x364, 0x365, 0x366, 0x367, 0x368, 0x369], [0x370, 0x371, 0x372, 0x373, 0x374, 0x375, 0x376, 0x377, 0x378, 0x379] ]
        antwortID=[0x517,0x518,0x519,0x520,0x521,0x522,0x523,0x524]
    elif config["Geraet"]==4:
        offset=24
        #ID's für Kanal 25-32
        can_ids = [[0x400, 0x401, 0x402, 0x403, 0x404, 0x405,0x406, 0x407, 0x408, 0x409],[0x410, 0x411, 0x412, 0x413, 0x414, 0x415, 0x416, 0x417, 0x418, 0x419],[0x420, 0x421, 0x422, 0x423, 0x424, 0x425, 0x426, 0x427, 0x428, 0x429],[0x430, 0x431, 0x432, 0x433, 0x434, 0x435, 0x436, 0x437, 0x438, 0x439], [0x440, 0x441, 0x442, 0x443, 0x444, 0x445, 0x446, 0x447, 0x448, 0x449],[0x450, 0x451, 0x452, 0x453, 0x454, 0x455, 0x456, 0x457, 0x458, 0x459],[0x460, 0x461, 0x462, 0x463, 0x464, 0x465, 0x466, 0x467, 0x468, 0x469], [0x470, 0x471, 0x472, 0x473, 0x474, 0x475, 0x476, 0x477, 0x478, 0x479] ]
        antwortID=[0x525,0x526,0x527,0x528,0x529,0x530,0x531,0x532]

    # Filter definieren
    can_filter=[]
    for can_idsMerker in can_ids:
        can_filter.append([{"can_id": can_id, "can_mask": 0x1FFFFFFF, "extended": True} for can_id in can_idsMerker])

    logging.info("IDs festgelegt Probenachricht wird gesendet") 
    #CAN Nachrichten
    testnachricht = [255, 255, 255,255]

    # Measurement initialization
    logging.info( config["IP"])
    logging.info(config["Speicher_Ort"])
    
    
   
    #logging.warning('Tread fuer Heartbeat wurder erstellt')
    time.sleep(5)

    all_relays_off()
    
    
    #Variabeln Programmablauf
    filter=0        #entspricht dem Channel
    run=True
    messungFertig=0
    freigabe=0
    durchlaufmerker=0
    messungErfolgreich=False
    statusAnzege(lcd,0,0)
    
    set_led(LED_PINS[2], True)

    while True:

        run=True
        vergleich=0
        durchlaufmerker=0
                
        #Schleife um nacheinander die Nachrichten für die einzelnen Channels zu verarbeiten    
        mein_CAN.open_bus(can_filter[filter])
        #bus = can.interface.Bus(channel=channel, bustype=bustype, bitrate=500000, can_filters=can_filter[filter])       
        time.sleep(1)
        mein_CAN.send_message( 500,testnachricht)
        time.sleep(5)
        if parameter1==0:    
            #Wurde eine messung durchgeführt, erfolgt die fertigmeldung
            if messungFertig==1:
                messungFertig=0
                if filter==0:
                    filter=8
                time.sleep(4)
                mein_CAN.send_message( antwortID[filter-1],[8, 0, 0,0])
                time.sleep(4)
                mein_CAN.send_message( antwortID[filter-1],[0, 0, 0,0])
                time.sleep(4)
                mein_CAN.send_message( antwortID[filter-1],[15, 0, 0,0])
                time.sleep(4)
                logging.info("-----Messung Fertig Meldung----")
                mein_CAN.send_message( antwortID[filter-1],[0, 0, 0,0])
                if filter==8:
                    filter=0
            logging.info("1------CAN OK Nachricht 1 versand ID 500----")
            logging.info(f"Erwarte Nachrichten fuer Kanal {filter+1+offset}")
            logging.info("------------------- ")
            logging.info("Nachrichten fuer Kanal " + str(filter+1+offset) + "erwartet")
            logging.info("1----------------------------------------")
            statusAnzege(lcd, 1, filter+1+offset)
            mein_CAN.send_message( antwortID[filter],[3, 0, 0,0])
            #bus.send(can.Message(arbitration_id=antwortID[filter], data=[3, 0, 0,0], is_extended_id=True))
            time.sleep(3)
            mein_CAN.send_message( antwortID[filter],[0, 0, 0,0])
            #bus.send(can.Message(arbitration_id=antwortID[filter], data=[0, 0, 0,0], is_extended_id=True))
        
        while run:
            durchlaufmerker=durchlaufmerker+1

            canErgebnis=mein_CAN.read_channel_messages(get_event)
            if not canErgebnis:
                return 1
            
            logging.info("\n-------------------------")
            logging.info("Nachrichten Empfangen")
            statusAnzege(lcd, 2, filter+1+offset)
            #lcd.cursor_position(0, 3)
            #lcd.print("Nachrichten Empfangen")
            logging.info("Nachrichten Empfangen")
            logging.info(f"Kanal {filter+offset+1}\n" )
            #logging.info("Kanal "+str(filter+offset+1))
            logging.info("-------------------------")
            logging.info("\n2-----Prüfung ob Kanal Aktiv-----")
            #-----Kanal prüfung auch aktivietät und ob Werte größer null, dami eine Messung erfolgen kann+
            #-----Prüfung ergänzt um INhalt
            for f in range(0,10):
                if can_ids[filter][0]==mein_CAN.can_nachrichten_id[f]:
                    inhaltInt=int.from_bytes(mein_CAN.can_nachrichten_inhalt[f],'little')
                    if inhaltInt>0:
                        freigabe=1
                        logging.info("Nachrichten enthalten Dante")
                        logging.info("Freigabe erteilt!")
                    else:
                        run=False
                        mein_CAN.close_bus()
                        logging.info("Nachrichten enthalten keine Dante")
                        logging.info("Freigabe nicht erteilt")
                    break
            #-----Prüfen ob jede Nachricht einmal vorhanden ist
            logging.info("2-----Prüfung Beendet-----\n")
            if freigabe==1:
                freigabe=0
                logging.info("3-----Prüfung Alle Nachrichten erhalten?-----")
                for b in range(0,10):
                    for c in range(0,10):
                        if can_ids[filter][b]==mein_CAN.can_nachrichten_id[c]:
                            if 0 < int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little'):
                                vergleich=vergleich+1
                                logging.info("++++Gültige Werte++++")
                            else:
                                logging.info("--------keine Gültige Werte")
                                logging.info(mein_CAN.can_nachrichten_id[c])
                            break
            logging.info("3----Prüfung Abgeschlossen----")
            logging.info(f"Es wurgen {vergleich} Nachrichten gefunden\n")
            statusAnzege(lcd, 3, filter+offset+1)
            logging.info(f"Anzahl gefundener Nachrichten: {vergleich}\n" )
            time.sleep(10)

            if vergleich ==10:            
                statusAnzege(lcd, 4, vergleich)
                set_led(LED_PINS[1],True)
                #lcd.print(' ' * 20)
                #lcd.cursor_position(0, 1)
                #lcd.print("Verarbeitung")
                logging.info("\n\n")
                logging.info("-------------------")
                logging.info("4------Verarbeitung Läuft")
                logging.info("Verarbeitung läuft für Kanal "+str(filter+offset+1))
                time.sleep(5)

                for c in range(0,10):
                        if can_ids[filter][6]==mein_CAN.can_nachrichten_id[c]:
                            merker=int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little')
                            measurement_param["StepsLT"]=merker   #1x6 int
                        if can_ids[filter][7]==mein_CAN.can_nachrichten_id[c]:
                            merker=int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little')
                            measurement_param["StepsGT"]=merker  #1x7 int
                        if can_ids[filter][8]==mein_CAN.can_nachrichten_id[c]:
                            merker=int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little')
                            measurement_param["MesperLT"]=merker  #1x8 int
                        if can_ids[filter][9]==mein_CAN.can_nachrichten_id[c]:
                            merker=int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little')
                            measurement_param["MesPerGT"]=merker  #1x9 int
                        if can_ids[filter][4]==mein_CAN.can_nachrichten_id[c]:
                            #merker=struct.unpack('d',CanNachrichtenInhalt[c])[0]
                            merker=float(int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little'))
                            if merker<10:
                                merker=10
                                logging.info("Merker für lowFreq ist zu klein")
                            elif merker>10000:
                                merker=10000
                                logging.info("Merker für lowFreq ist zu groß")
                            else:
                                logging.info("Merker für lowFreq ist in seinen Grenzen")
                            merker=merker/100000
                            measurement_param["lowfreq"]=merker  #1x4 floatin the setup measurement function
                            logging.info("Wert StartFrequenz %s",merker) 
                        if can_ids[filter][5]==mein_CAN.can_nachrichten_id[c]:
                            merker=float(int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little'))
                            if merker<1:
                                merker=1
                                logging.info("Merker für lowFreq ist zu klein")
                            elif merker>1000:
                                merker=1000
                                logging.info("Merker für lowFreq ist zu groß")
                            else:
                                logging.info("Merker für lowFreq ist in seinen Grenzen")
                            merker=merker*1000
                            #merker=struct.unpack('d',CanNachrichtenInhalt[c])[0]
                            measurement_param["upperfreq"]=merker  #1x5 float
                            logging.info("Wert Endfrequenz %s",merker)
                        if can_ids[filter][2]==mein_CAN.can_nachrichten_id[c]:
                            #!!!Abfangen Division durch null icht notwendig da hier sicher ist, dass keine Null entahalten ist 
                            merker=int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little')/1000000
                            #merker=struct.unpack('d',CanNachrichtenInhalt[c])[0]
                            measurement_param["Ampl"]=merker    #1x2
                            logging.info("Wert AMPL %s",merker)
                        if can_ids[filter][3]==mein_CAN.can_nachrichten_id[c]:
                            #!!!Abfangen Division durch null icht notwendig da hier sicher ist, dass keine Null entahalten ist
                            merker=int.from_bytes(mein_CAN.can_nachrichten_inhalt[c],'little')/1000000
                            #merker=struct.unpack('d',CanNachrichtenInhalt[c])[0]
                            logging.info("BIAS ID %s",mein_CAN.can_nachrichten_id[c])
                            logging.info("Wert Bias %s",merker)
                            measurement_param["bias"]=merker    #1x3
                        if can_ids[filter][1]==mein_CAN.can_nachrichten_id[c]:   
                            #Zerlegung der Werte...
                            zwischenwert=mein_CAN.can_nachrichten_inhalt[c][0:1]
                            logging.info("Modus Auswahle ID %s", mein_CAN.can_nachrichten_id[c])
                            logging.info("Wert:zwischenwert %s ", zwischenwert)
                            #Berechnung Mod´
                            logging.info("Modus")
                            ergebnisWert1=int.from_bytes(zwischenwert,'little')
                            logging.info("Wert:ergebnisWert1 %s", ergebnisWert1)
                            if ergebnisWert1==1:
                                measurement_param["Mode"]="POTMODE_GALVANOSTATIC"
                                logging.info("modus POTMODE_GALVANOSTATIC wurde ausgewählt")
                            elif ergebnisWert1==2:
                                measurement_param["Mode"]="POTMODE_POTENTIOSTATIC"
                                logging.info("modus .........1 wurde ausgewählt")
                            elif ergebnisWert1==3:
                                measurement_param["Mode"]="POTMODE_PSEUDOGALVANOSTATIC"
                                logging.info("modus .........2 wurde ausgewählt")
                            else:
                                logging.info("Irgendwas lief schief kein Modus ausgewählt")
                                measurement_param["Mode"]=None
                            #Berechnung Typ      
                            zwischenwert=mein_CAN.can_nachrichten_inhalt[c][1:2]
                            logging.info("Modus Auswahle ID %s", mein_CAN.can_nachrichten_id[c])
                            logging.info("Wert:zwischenwert %s ", zwischenwert)
                            #Berechnung Mod
                            logging.info("TYP")
                            ergebnisWert2=int.from_bytes(zwischenwert,'little')
                            logging.info("Wert:ergebnisWert1 %s", ergebnisWert2)
                            logging.info("Wert für den Typ %s",ergebnisWert2)
                            if ergebnisWert2==1:
                                #zahner_object.setupPad4ModeGlobal(Pad4Mode.VOLTAGE)
                                measurement_param["Pad"]="Pad4ModeVOLTAGE"
                                logging.info("PAD Voltage ausgewählt")
                                
                            elif ergebnisWert2==2:
                                measurement_param["Pad"]="Pad4ModeCURRENT"                                
                                logging.info("PAD Current ausgewählt")

                            elif ergebnisWert2==3:
                                #measurement_param["Pad"]=0
                                logging.info("3 wurde für PAD ausgewählt")
                            else:
                                #measurement_param["Pad"]=0
                                measurement_param["Pad"]=None
                                logging.info("Kein PAD nix ausgewählt")
               
                logging.info("4------Verarbeitung beendet\n")
                logging.info("5------Messung wird gestartet")
                statusAnzege(lcd, 5, filter+1+offset)
                set_relay(filter, True)
                logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen" )
                try:
                    logging.info("Verbindung wird aufgebaut......")  
                    meinThales.connect()
                    kanal_fest=(filter+1+offset)
                    filename=("Kanal_"+str(kanal_fest))
                    # --- WATCHDOG THREAD STARTEN ---
                    # Dieser Timer führt nach Ablauf der Sekunden im Hintergrund disconnect() aus
                    watchdog = threading.Timer(MESSUNG_TIMEOUT_SEKUNDEN, meinThales.disconnect)
                    watchdog.start()
                    logging.info(f"Watchdog-Timer gestartet ({MESSUNG_TIMEOUT_SEKUNDEN}s)...")
                    # -------------------------------
                    logging.info("Variablen werden verarbeitet....." )
                    startMessung=meinThales.configure_measurement(measurement_param)
                    # --- WATCHDOG GESTOPPT ---
                    # Wenn die Messung rechtzeitig fertig wird, müssen wir den Timer stoppen!
                    watchdog.cancel()
                    # --------------------------
                    logging.info("Messung wird gestartet......" )
                    if startMessung:
                        messungErfolgreich=meinThales.run_eis(filename)
                    else:
                        logging.info("Messung wird nicht ausgeführt, da setzen nicht erfolgreich")
                    statusAnzege(lcd, 6, filter+1+offset)
                    logging.info("Verbiindung wird beendet")
                    meinThales.disconnect()
                    
                except:
                    logging.info("Fehler bei der Messung.....")
                    logging.info(messungErfolgreich)
                    logging.info("Kanalnummer ist ein Fehler aufgetreten")
                    logging.info(filter+1+offset)
                    logging.info("Messung vielleicht nicht gespeichert")
                    fehlerspeicher=fehlerspeicher+1
                    logging.info(fehlerspeicher)
                #Hier könnte noch eine Kontrollstrucktur erfolgen, die bei einem Fehler die Messung neu Startet..
                #Überlegungen was bei einem Fehlverhalten der messung erfolgen soll
                print("\n")
                time.sleep(5)
                vergleich=0
                
                set_led(LED_PINS[1],False)
                if messungErfolgreich:
                    messungFertig=1
                set_relay(filter, False)
                #toggle_gpio(channel_list[filter], False)
                run=False
            vergleich=0
            if durchlaufmerker>3:
                run=False
                logging.info("Fur Kanal "+str(filter+1+offset))
                logging.info("----------------------------------")
                logging.info("es wurden nciht alle nachrichten empfangen")
        time.sleep(1)
        if filter <7:
            filter=filter+1
        else:
            filter=0 
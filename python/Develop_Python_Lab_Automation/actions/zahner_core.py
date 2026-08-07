#Version 19.09.2025
#Was wurde angepasst:
#   Fehlr wurden entfernt
#   Json datei eingeführt
#   Neustart kontrolle eingefügt
#Was müsste noch eingefügt werden:
#   Stopp der Hauptfunktion, wenn ein Thread etwas macht.
#   Aktuell noch nicht enthalten, da erwarteter Fehler die Hauptfunktion blockiert




import sys
import os
import logging
from config import Geraet, IP, Speicher_Ort, LED_PINS
from hardware.gpio_outputs import (
    get_relay_state, set_relay, toggle_relay,
     all_relays_off, set_led
)
from thales_remote.connection import ThalesRemoteConnection
from thales_remote.script_wrapper import (
    PotentiostatMode,
    ThalesRemoteScriptWrapper,
    ScanStrategy,
    ScanDirection,
    FileNaming,
    Pad4Mode,
)
import requests
import can
import time
import struct
import signal
import pickle
import RPi.GPIO as GPIO
#rom rpi_lcd import LCD
#HeartBeat import
import threading
import json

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
#Definition globaler Variablen
#lcd = LCD()
#led_list=[17,27,22]
#taster_list=[4,24,18,12,23]
#canNachrichtenID=[256, 257, 258 ,259 , 260, 260, 260, 260, 260, 260]
#CanNachrichtenInhalt=[256, 257, 258 ,259 , 260, 260, 260, 260, 260, 260]
canNachrichtenID=[0x001, 0x001, 0x001 ,0x001 , 0x001, 0x001, 0x001, 0x001, 0x001, 0x001]
CanNachrichtenInhalt=[b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01' ,b'\x00\x01\x01\x01\x02\x01\x03\x01' , b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01']

filter=0
offset=0
vergleich=0
keepThreadRunning = True
merker_warte=0
parameter1=0
datei_Merker=0
lcd_1=0
#-------Vorbereitungen fue Interrupt
#GPIO Setup
INTERRUPT_PIN = 4  # z. B. GPIO17 (Pin 11)
GPIO.setmode(GPIO.BCM)
#GPIO.setup(INTERRUPT_PIN, GPIO.IN, pull_up_down=GPIO.PUD_UP)
#GPIO.setup(INTERRUPT_PIN, GPIO.IN) #pull up nicht erforderlich da in Hardware
#------Ende Interruptvorbereitung


def interrupt_callback(channel):
    global keepThreadRunning
    lcd_1.text("System neu starten?",1)
    lcd_1.text("Sind Sie sich sicher",2)
    lcd_1.text("Dann ok betätigen ",3)
    lcd_1.text("sonnst rechts",4)
    
    while (not GPIO.input(12)):
        time.sleep(2)
        if GPIO.input(18)==True:
            logging.info ("Interrupt erkannt! Beende Threads und starte neu...")
            try:
                requests.get(f"http://192.168.33.1/relay/0?turn=off")
                time.sleep(10)
                requests.get(f"http://192.168.33.1/relay/0?turn=on")
                #time.sleep(30)
                erfolgreich=0
                logging.warning("Shelly ein- / ausschalten war erfolgreich")
            except:
                logging.warning("Shelly ausschalten war fehlerhaft")
            keepThreadRunning = False
            break
    #stop_event.set()
    #save_values()
    #restart_program()

#Einstellungen für reibungslosen Betrieb!!!!!
#------------------------------------------

#------------------------------------------
#HeartBeat Funktion
def watchThreadFunction(lcd, get_event):
    shelly=0
    global merker_warte
    global keepThreadRunning
    zenniumConnection = ThalesRemoteConnection()
    zenniumConnection.connectToTerm(IP, "Watch")
    zahnerZennium = ThalesRemoteScriptWrapper(zenniumConnection)
    while keepThreadRunning:
        time.sleep(1)
        active = zahnerZennium.getTermIsActive()
        try:
            if zahnerZennium.getWorkstationHeartBeat()>1000:    #Ausgaben nur bei entsprechend hohen Werten
                logging.info("active state: " + str(active))
                logging.warning("active state: " + str(active))
                if active:
                    print("beat count: " + str(zahnerZennium.getWorkstationHeartBeat()))
                    logging.warning("beat count"+str(zahnerZennium.getWorkstationHeartBeat()))
                    if zahnerZennium.getWorkstationHeartBeat()>30000:   #Grenzwert. Wenn erreicht, ist dies Anzeichen für defekt und neustart ist erforderlich
                        set_led(LED_PINS[0], True)
                        erfolgreich=1
                        while erfolgreich:
                            #Prüfung: Wurde Gerät erfolgreich neu gestartet?
                            try:
                                requests.get(f"http://192.168.33.1/relay/0?turn=off")
                                time.sleep(10)
                                requests.get(f"http://192.168.33.1/relay/0?turn=on")
                                #time.sleep(30)
                                erfolgreich=0
                                logging.warning("Shelly ein- / ausschalten war erfolgreich")
                            except:
                                logging.warning("Shelly ausschalten war fehlerhaft")
                                shelly=shelly+1
                                if shelly>4:
                                    erfolgreich=0
                                    logging.warning("Shelly ausschalten wurde abgebrochen zu oft fehlgeschlagen")
                                    merker_warte=1
                                    #!!!!!------- shelly=0  Muss später wieder aktiviert werden
                                    # with open("system_Merker.txt", "w") as datei:
                                    #     # Schreibe die Variablen in die Datei
                                    #     datei.write(f"canNachrichtenID: {canNachrichtenID}\n")
                                    #     datei.write(f"CanNachrichtenInhalt: {CanNachrichtenInhalt}\n")
                                    #     datei.write(f"Filter: {filter}\n")
                                    #     datei.write(f"Offset: {offset}\n")
                                    #     datei.write(f"Vergleich: {vergleich}\n")
                                    #     datei.write(f"Gespeichert: {gespeichert}\n")
                                    #------ weitere Merker erforderlich!!!!
                        with open("Meldung_Neustart.txt", "a") as datei:
                            # Schreibe die Variablen in die Datei
                            #aktuelle_zeit = time.localtime()
                            datei.write(f"-------------------------------------- \n")
                            #datei.write(f"Die aktuelle Zeit ist: {time.strftime("%Y-%m-%d %H:%M:%S", aktuelle_zeit)}\n")
                            datei.write(f"Die aktuelle Zeit ist: {time.strftime('%Y-%m-%d %H:%M:%S')} \n")
                            datei.write(f"      System ist ausgefallen: {shelly}\n")
                            datei.write(f"      Shelly Zählerstand: {shelly}\n")                      
                            shelly=0
                        #requests.get(f"http://192.168.33.1/relay/0?turn=off")
                        #time.sleep(15)
                        #requests.get(f"http://192.168.33.1/relay/0?turn=on")
                        time.sleep(20)
                        keepThreadRunning=False
                        active=False
        except:
            logging.warning("Beat Thread Fehler. Fehler wird behandelt")
            zenniumConnection = ThalesRemoteConnection()
            zenniumConnection.connectToTerm(IP, "Watch")
            zahnerZennium = ThalesRemoteScriptWrapper(zenniumConnection)
    zenniumConnection.disconnectFromTerm()
    logging.warning("Der Thread für HeardBeat wurde beendet")
    return

def restart_program():
    GPIO.cleanup()
    python = sys.executable
    os.execl(python, python, *sys.argv)


def monitor_function():
    while True:
        try:
            if not check_restart_conditions():
                logging.info("Bedingungen für Neustart erfüllt. Daten werden gesichert und Programm wird neu gestartet.")
                logging.warning("Neustart Vorbereitet")
                save_data()
                #Taste abfragen fuer weitere Bearbeitung ----------------
                with open("Merker_Daten.txt", "w") as datei:
                    # Schreibe die Variablen in die Datei
                    neustart_gesetzt=1
                    datei.write(f"Neustart_gesetzt: {neustart_gesetzt}\n")
                    #aktuelle_zeit = time.localtime()
                    datei.write(f"Die aktuelle Zeit ist: {time.strftime('%Y-%m-%d %H:%M:%S')} \n")
                restart_program()
                break
            time.sleep(10)
        except Exception as e:
            logging.info(f"Fehler in der Überwachungsfunktion: {e}")
            logging.warning("Fehler in der Überwachungsfunktion")
            save_data()


def check_restart_conditions():
    time.sleep(30)
    return keepThreadRunning


"""
Function to initialize connections and calibrate

Args:
    host_address: Address of the zahner computer

Returns:
    Zahner connection object

Raises:
    KeyError: Raises an exception.
"""
def initialize_connections(host_address):    
    zahnerZennium =0 #erste definition sonnst wird gemeckert
    try:
        logging.info("Aufbau der Verbindung")        
        zenniumConnection = ThalesRemoteConnection()
        zenniumConnection.connectToTerm(host_address)
        zahnerZennium = ThalesRemoteScriptWrapper(zenniumConnection)
        logging.info(zahnerZennium)
        zahnerZennium.forceThalesIntoRemoteScript()
        zahnerZennium.calibrateOffsets()
        logging.info("Verbindung hergestellt") 
    except:
        logging.info("Error in the initialize connection function")
    return zahnerZennium
#Funktion zum Abfang von abbrüchen. Sichert den akteullen Verlauf des Programmes und beendet alles
"""
Function to setup output

Args:
    zahner_object: The connection objects for zahner
    output_path  : The path in which the file must be saved

Returns:

Raises:
    KeyError: Raises an exception.
"""
def setup_output(zahner_object,output_path):
    try:
        zahner_object.setEISOutputPath(output_path)
        zahner_object.setEISNaming(FileNaming.DATE_TIME)
        zahner_object.setEISOutputFileName("spectra")
    except:
        logging.info("Error in the setup output function")
    return zahner_object
"""
Function to setup galvanostatic measurement

Args:
    measurement_param: List of measurement parameters

Returns:
    zahner_object: The updated zahner object is returned

Raises:
    KeyError: Raises an exception.
"""

def setup_measurementt(zahner_object,measurement_param):

    potmode=measurement_param["Mode"]
    ampl=measurement_param["Ampl"]
    offset=measurement_param["bias"]
    lowfreq=measurement_param["lowfreq"]
    startfreq=measurement_param["upperfreq"]
    upperfreq=measurement_param["upperfreq"]
    lowerperiod=measurement_param["MesperLT"]
    lowerstepsperdecade=measurement_param["StepsLT"]
    upperperiod=measurement_param["MesPerGT"]
    upperstepsperdecade=measurement_param["StepsGT"]
    #pad4Mode=measurement_param["Pad"]
    scandirection=ScanDirection.START_TO_MAX
    scanStrategy=ScanStrategy.SINGLE_SINE
    try:
        zahner_object.setPotentiostatMode(potmode)
        #zahner_object.setPotentiostatMode(PotentiostatMode.POTMODE_GALVANOSTATIC)
        zahner_object.setAmplitude(ampl)
        zahner_object.setCurrent(offset)
        zahner_object.setLowerFrequencyLimit(lowfreq)
        zahner_object.setStartFrequency(startfreq)
        zahner_object.setUpperFrequencyLimit(upperfreq)
        zahner_object.setLowerNumberOfPeriods(lowerperiod)
        zahner_object.setLowerStepsPerDecade(lowerstepsperdecade)
        zahner_object.setUpperNumberOfPeriods(upperperiod)
        zahner_object.setUpperStepsPerDecade(upperstepsperdecade)
        #zahner_object.setupPad4ModeGlobal(pad4Mode)
        #zahner_object.setScanDirection(ScanDirection.START_TO_MAX)
        zahner_object.setScanDirection(scandirection)
        #zahner_object.setScanStrategy(ScanStrategy.SINGLE_SINE)
        zahner_object.setScanStrategy(scanStrategy)
        zahner_object.setPotential(1)

    except:
        logging.info("Error in the setup measurement function")
        logging.info("Fehler bei einrichtung der Messung.....")

    return zahner_object
"""
Function to fetch data from the canbus

Args:

    measurement_param: empty list
Returns:
    measurement_param: measurement information fetched from can bus

Raises:
    KeyError: Raises an exception.
"""
# #IO Verarbeitung
# def setup_gpio(channel_numbers):
#     GPIO.setmode(GPIO.BCM)
#     for channel in channel_numbers:
#         GPIO.setup(channel, GPIO.OUT)

# def setup_gpioinput(channel_numbers):
#     GPIO.setmode(GPIO.BCM)
#     for channel in channel_numbers:
#         GPIO.setup(channel, GPIO.IN)

# def toggle_gpio(pin_number,value):
#     GPIO.output(pin_number,value)

# def check_gpio(channel_numbers):
#     ioState=False
#     for channel in channel_numbers:
#         status = GPIO.input(channel)
#         if status == GPIO.HIGH:
#             ioState=True
#             break
#     return ioState

# def gpio_null(channel_numbers):
#     for channel in channel_numbers:
#         GPIO.output(channel,False)

# def gpio_hight(channel_numbers):
#     for channel in channel_numbers:
#         GPIO.output(channel,True)
#         time.sleep(1)
        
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
        lcd.text("Messungen abgeschlossen",1)
        lcd.text("Messungen abgeschlossen", 2)
        lcd.text("Messungen abgeschlossen",3)
        lcd.text("Messungen abgeschlossen",4)
        time.sleep(5)
        lcd.clear()

    #Programmteil für Status
#Funktion zur Sicherung der aktuellen Daten
def save_data():
    global canNachrichtenID
    global CanNachrichtenInhalt
    global filter
    global offset
    global vergleich
    gespeichert=1
    with open('daten.pkl', 'wb') as f:
        pickle.dump((canNachrichtenID, CanNachrichtenInhalt, filter, vergleich, gespeichert), f)
    logging.warning("Variablen wurden gespeichert")
    logging.info("Variablen wurden erfolgreich gespeichert.")
    logging.info("System wird beendet")
    ##Zur besseren Prüfung werden die gesicherten werte erst in eine Textdatei geschrieben. Dier Abschnitt kann dann gelöscht werden
    ##---------------
    
    with open("daten_gespeichert.txt", "w") as datei:
        # Schreibe die Variablen in die Datei
        datei.write(f"canNachrichtenID: {canNachrichtenID}\n")
        datei.write(f"CanNachrichtenInhalt: {CanNachrichtenInhalt}\n")
        datei.write(f"Filter: {filter}\n")
        #datei.write(f"Offset: {offset}\n")
        datei.write(f"Vergleich: {vergleich}\n")
        datei.write(f"Gespeichert: {gespeichert}\n")

    ##---------------
    #gpio_null(channel_list)
    #gpio_null(led_list)
    #GPIO.cleanup()
    #print("ende")
    #sys.exit()

def signal_handler(sig, frame):
    save_data()
    # with open('daten.pkl', 'wb') as f:
    #     pickle.dump((canNachrichtenID, CanNachrichtenInhalt, filter, vergleich, gespeichert), f)
    # print("Variablen wurden erfolgreich gespeichert.")
    # print("System wird beendet")
    # gpio_null(channel_list)
    # gpio_null(led_list)
    GPIO.cleanup()
    logging.info("ende")
    logging.info("Programm mittels kill beendet")
    sys.exit()

def sicherung_einlesen():
    try:
        with open('daten.pkl', 'rb') as f:
            canNachrichtenID, CanNachrichtenInhalt, filter, vergleich, gespeichert = pickle.load(f)
        logging.info("--_Daten Lesen")
        with open("daten_eingelesen.txt", "w") as datei:
            # Schreibe die Variablen in die Datei
            datei.write(f"caNachrichtID: {canNachrichtenID}\n")
            datei.write(f"CanNachrichtenInhalt: {CanNachrichtenInhalt}\n")
            datei.write(f"filter: {filter}\n")
            #datei.write(f"offset: {offset}\n")
            datei.write(f"Vergleich: {vergleich}\n")
            datei.write(f"Gespeichert: {gespeichert}\n")
        logging.info("--_Daten Lesen erfoglreich!!!!")
    except:
        #canNachrichtenID=[256, 257, 258 ,259 , 260, 260, 260, 260, 260, 260]
        #CanNachrichtenInhalt=[256, 257, 258 ,259 , 260, 260, 260, 260, 260, 260]
        canNachrichtenID=[0x001, 0x001, 0x001 ,0x001 , 0x001, 0x001, 0x001, 0x001, 0x001, 0x001]
        CanNachrichtenInhalt=[b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01' ,b'\x00\x01\x01\x01\x02\x01\x03\x01' , b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01', b'\x00\x01\x01\x01\x02\x01\x03\x01']
        filter=0
        vergleich=0
        gespeichert=0
        logging.info("Etwas ist beim Wiederhrstellen schiefgelaufen Vermutlich erster durchlauf")


    return canNachrichtenID, CanNachrichtenInhalt, filter, vergleich, gespeichert

# def lese_Data():    #nicht nötig. noch mal schauen
#     try:
#         with open("Merker_Daten.txt", "r") as datei:
#             inhalt = datei.readlines()
#         for zeile in inhalt:
#             if "Neustart_gesetzt" in zeile:
#                 datei_Merker = int(zeile.split(": ")[1])
#         logging.info("Der Dateimerker hat den Wert"+str(datei_Merker))
#     except:
#         logging.info("Fehler erster durchlauf. Datei noch nicht vorhanden")
#         datei_Merker=0
#     if datei_Merker==0:
#         if len(sys.argv) > 1:
#             print("Werte wurden übergeben:")
#             for arg in sys.argv[1:]:  # Die ersten Argumente sind der Skriptname
#                 print(arg)
#                 parameter1 = sys.argv[1]  # Erster Parameter
#             logging.info("Funktion wurde mit zusätzlichem Parameter aufgerufen")
#         else:
#             lcd.text("Programm start",1)
#             lcd.text("PC Software aktiv?",2)
#             lcd.text("Dann ok betätigen ",3)
#             lcd.text("mittlerer Knopf",4)
#             logging.info("Erste Abfrage Taster. Es wurden keine Werte übergeben.")
#             while (not GPIO.input(18)):
#                 time.sleep(2)
#             lcd.text("",1)
#             lcd.text("",2)
#             lcd.text("System wird",3)
#             lcd.text("hochgefahren",4)
#             toggle_gpio(led_list[0], False)
#             time.sleep(10) 



def main_function(lcd, get_event, lese_Data):
    #Aktivieren das auf die Kombi STRG+C reagiert wird
    #lcd = LiquidCrystal_I2C(0x27, 20, 4)
    #lcd = LCD()  Verschoben------
    # Fängt Ctrl+C (SIGINT) ab
    signal.signal(signal.SIGINT, signal_handler)
    # Fängt "kill" (SIGTERM) ab
    signal.signal(signal.SIGTERM, signal_handler)
    #Einlesen von Parametern
    #global lcd
    #Speicher erhaltender Nachrichten
    #global canNachrichtenID=[256, 257, 258 ,259 , 260, 260, 260, 260, 260, 260]
    global canNachrichtenID
    #global CanNachrichtenInhalt=[256, 257, 258 ,259 , 260, 260, 260, 260, 260, 260]
    global CanNachrichtenInhalt
    global filter
    global offset
    global vergleich
    global datei_Merker
    global parameter1
    global merker_warte
    global lcd_1
    lcd_1=lcd
    # datei="config.json"
    default_config = {
        "Geraet": 1,
        "IP": "10.10.4.30",
        "Speicher_Ort": "C:\\daten"
    }
    config = default_config.copy()

    #Einlesen der Steuerungsdatei
    
    # config = default_config.copy()
    # if os.path.exists(datei):
    #     try:
    #         with open(datei, "r") as f:
    #             user_config = json.load(f)
    #             # Nur bekannte Schlüssel übernehmen
    #             for key in default_config:
    #                 if key in user_config:
    #                     config[key] = user_config[key]
    #     except (json.JSONDecodeError, IOError) as e:
    #         logging.warning(f"Fehler beim Laden der Konfiguration: {e}")
    #         logging.warning("Verwende Standardwerte.")
    # else:
    #     logging.warning("Konfigurationsdatei nicht gefunden. Verwende Standardwerte.")
    
    

    # Interrupt einrichten
    #GPIO.add_event_detect(INTERRUPT_PIN, GPIO.FALLING, callback=interrupt_callback, bouncetime=300)
    



    
    #-------------------datei_Merker=0-----------------------------------
    #Abfrage für die Variablen mit manuellen eingriff. Zutestzwecken deaktiviert
    set_led(LED_PINS[1], True)
    """
    abfrage=1
    lcd.text("",1)
    lcd.text("Alte Daten einlesen?",2)
    lcd.text("ja --> rechte Taste",3)
    lcd.text("nein <-- linke Taste",4)
    
    
    while (abfrage):
        if GPIO.input(12):
            lcd.text("Alte Werte laden",4)
            logging.warning('Alte Werte solen geladen werden.')
            parameter1 = 1
            abfrage=0
            time.sleep(10)
        if GPIO.input(24):
            lcd.text("keine Werte laden",3)
            logging.warning('keine Werte solen geladen werden.')
            parameter1 = 0 
            abfrage=0
        time.sleep(1)
    """
    if lese_Data==1:   #Der funktion übergebene Parameter
        lcd.text("",1)
        lcd.text("Alte Daten einlesen?",2)
        lcd.text("---------------",3)
        lcd.text("Alte Werte laden",4)
        parameter1=1
        time.sleep(10)

    set_led(LED_PINS[1], False)
    
    #--------Prüfung ob daten eingelesen werden müssen
    #canNachrichtenID, CanNachrichtenInhalt, filter, offset, vergleich, parameter1=sicherung_einlesen()
   
    
    
    # Variables required for setup of measurement
 
    config["Geraet"]=Geraet
    config["IP"]=IP
    config["Speicher_Ort"]=Speicher_Ort

    measurement_param=dict()
    logging.basicConfig(filename='program.log',format='%(asctime)s %(message)s', level=logging.DEBUG,filemode='a')
    fehlerspeicher=0
    ##
    #---Konfiguration CAN- Bus-----
    bustype = 'socketcan'
    channel = 'can0'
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
    testnachricht = can.Message(arbitration_id=0x500, data=[255, 255, 255,255], is_extended_id=True)
    #nachrichtenSet = can.Message(arbitration_id=0x600, data=[2, 0, 0,0], is_extended_id=True)
    #nachrichtenReset = can.Message(arbitration_id=0x600, data=[0, 0, 0,0], is_extended_id=True)

    # Measurement initialization
    logging.info( config["IP"])
    zahner_object=initialize_connections(config["IP"])
    logging.info(config["Speicher_Ort"])
    zahner_object=setup_output(zahner_object,config["Speicher_Ort"])
    #Thread erstellen
    # Start des Überwachungsthreads
    #monitor_thread = threading.Thread(target=monitor_function)
    #monitor_thread.start()
    #testThread = threading.Thread(target=watchThreadFunction, args=(lcd, get_event))
    #testThread.start()
    logging.warning('Tread fuer Heartbeat wurder erstellt')
    time.sleep(5)

    # Setup GPIO Kanäle
    #channel_list=[5,6,13,19,26,16,20,21]
     
    #setup_gpio(channel_list)
    
    #gpio_hight(channel_list)
    all_relays_off()
    
    #gpio_null(channel_list) #Alle ausgänge auf null setzen
    #global led_list
    
    #Variabeln Programmablauf
    filter=0        #entspricht dem Channel
    run=True
    messungFertig=0
    freigabe=0
    durchlaufmerker=0
    statusAnzege(lcd,0,0)
    
    set_led(LED_PINS[2], True)

    while True:

        run=True
        vergleich=0
        durchlaufmerker=0
        # if merker_warte==1:
        #     merker_warte=0
        #     lcd.text("Fehler_Beat",1)
        #     lcd.text("Pruefung Erbeten",2)
        #     lcd.text("Weiter mit OK",3)
        #     lcd.text("Mittlere Taste",4)
        #     logging.warning('Zahner reset mit Heartbea nicht erfolgreich bitte System Manuel pruefen')
        #     time.sleep(10)
        #     while (not GPIO.input(18)):
        #         time.sleep(2)
        #     lcd.text("Oben druecken fuer ",1)
        #     lcd.text("Neustarten",2)
        #     lcd.text("Unten druecken fuer",3)
        #     lcd.text("weiter",4)
        #     while (not GPIO.input(18)):
        #         if GPIO.input(4):
        #             #656
                     
        #         if GPIO.input(23):
        #             break
        #         time.sleep(2)
        #          // Überlegungen bezüglich ungewollten Abbruches in besonderen fehlerfall. Wunsch Hauptprogramm Wartet und fragt CAN nicht mehr ab
        #          // MAin Threas solte auch stoppen 

        
            #Schleife um nacheinander die Nachrichten für die einzelnen Channels zu verarbeiten        
        bus = can.interface.Bus(channel=channel, bustype=bustype, bitrate=500000, can_filters=can_filter[filter])       
        time.sleep(1)
        bus.send(testnachricht) # Probenachrich zeit das gerät bereit zum empfang
        if parameter1==0:    
            #Wurde eine messung durchgeführt, erfolgt die fertigmeldung
            if messungFertig==1:
                messungFertig=0
                if filter==0:
                    filter=8
                bus.send(can.Message(arbitration_id=antwortID[filter-1], data=[15, 0, 0,0], is_extended_id=True))
                time.sleep(4)
                logging.info("-----Messung Fertig Meldung----")
                bus.send(can.Message(arbitration_id=antwortID[filter-1], data=[0, 0, 0,0], is_extended_id=True))
                if filter==8:
                    filter=0
            logging.info("1------CAN OK Nachricht 1 versand ID 500----")
            logging.info(f"Erwarte Nachrichten fuer Kanal {filter+1+offset}")
            logging.info("------------------- ")
            logging.info("Nachrichten fuer Kanal " + str(filter+1+offset) + "erwartet")
            logging.info("1----------------------------------------")
            statusAnzege(lcd, 1, filter+1+offset)
            #lcd.cursor_position(0, 1)
            #lcd.print("Nach. Kanal ", filter+1+offset)
            #lcd.cursor_position(0, 2)
            #lcd.print("1/5-----")
            

            #Nachricht Can Wartet auf nachrichten für kanal x
            bus.send(can.Message(arbitration_id=antwortID[filter], data=[3, 0, 0,0], is_extended_id=True))
            time.sleep(3)
            bus.send(can.Message(arbitration_id=antwortID[filter], data=[0, 0, 0,0], is_extended_id=True))
        
        while run:
            #Einlesen von Nachrichten für den Kanal
            if parameter1==0:
                durchlaufmerker=durchlaufmerker+1

                for i in range(10):
                    # Events abfragen, um Abbruch zu ermöglichen
                    ev = get_event(timeout=0.05)
                    logging.info(ev)
                    if ev in ("BACK", "CANCEL"):
                        run = False
                        return 1

                    msg = bus.recv(timeout=0.2)  # nicht-blockierend
                    if msg is None:
                        # Kein Frame -> weiter poll'en
                        continue
                    canNachrichtenID[i] = msg.arbitration_id
                    CanNachrichtenInhalt[i] = msg.data
                    # kurze Pause optional reduzieren
                    time.sleep(0.05)

                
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
                    if can_ids[filter][0]==canNachrichtenID[f]:
                        print("---Chanal",hex(canNachrichtenID[f]),"Prüfung Aktiv")
                        inhaltInt=int.from_bytes(CanNachrichtenInhalt[f],'little')
                        if inhaltInt>0:
                            freigabe=1
                            logging.info("Nachrichten enthalten Dante")
                            logging.info("Freigabe erteilt!")
                        else:
                            run=False
                            bus.shutdown()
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
                            if can_ids[filter][b]==canNachrichtenID[c]:
                                if 0 < int.from_bytes(CanNachrichtenInhalt[c],'little'):
                                    vergleich=vergleich+1
                                    logging.info("++++Gültige Werte++++")
                                else:
                                    logging.info("--------keine Gültige Werte")
                                    logging.info(canNachrichtenID[c])
                                break
                logging.info("3----Prüfung Abgeschlossen----")
                logging.info(f"Es wurgen {vergleich} Nachrichten gefunden\n")
                statusAnzege(lcd, 3, filter+offset+1)
                logging.info(f"Anzahl gefundener Nachrichten: {vergleich}\n" )
                time.sleep(10)
                #Warum habe ich hier eine whileschleife????
                #while datei_Merker==1:
                #    lcd.text("Etwas hat nicht geklap",1)
                #    lcd.text("Vermutlich neustart noetig",2)
                #    lcd.text("erforderich Bitte",3)
                #    lcd.text("pruefen",4)
                #    time.sleep(10)

            
            
                #lcd.curser_position(0,4)
                #lcd.print(vergleich," Nachrichten")
                #bus.send(can.Message(arbitration_id=antwortID[filter], data=[6, 0, 0,0], is_extended_id=True))
                #time.sleep(1)
                #bus.send(can.Message(arbitration_id=antwortID[filter], data=[0, 0, 0,0], is_extended_id=True))
                #Sind 10 ID bestätigt kann das Programm wieter arbeiten, andernfalls beginnt es von vorne
            
            else:
                logging.info("Daten werden aus Speicher geholt")
                #canNachrichtenID, CanNachrichtenInhalt, filter, offset, vergleich=sicherung_einlesen()
                canNachrichtenID, CanNachrichtenInhalt, filter, vergleich, parameter1=sicherung_einlesen()
                parameter1=0
                logging.info("Daten wurden erfolgreich eingelesen")
                logging.info(f"Anzahl gefundener Nachrichten: {vergleich}\n" ) 

            if vergleich ==10:
            
                with open("Merker_Daten.txt", "w") as datei:
                    neustart_gesetzt=0
                    datei.write(f"Neustart_gesetzt: {neustart_gesetzt}\n")
                bus.send(can.Message(arbitration_id=antwortID[filter], data=[8, 0, 0,0], is_extended_id=True))
                time.sleep(3)
                bus.send(can.Message(arbitration_id=antwortID[filter], data=[0, 0, 0,0], is_extended_id=True))
                bus.shutdown()
                statusAnzege(lcd, 4, vergleich)
                set_led(LED_PINS[1],True)
                #lcd.print(' ' * 20)
                #lcd.cursor_position(0, 1)
                #lcd.print("Verarbeitung")
                logging.info("\n\n")
                logging.info("-------------------")
                logging.info("4------Verarbeitung Läuft")
                logging.info("Verarbeitung läuft für Kanal "+str(filter+offset+1))
                #--------------------------------------------
                #Ab jetzt Programmaufruf für die Verarbeitung
                #--------------------------------------------
                #Umschalten des Multiplexers 
                # if check_gpio(channel_list)==False:      #prüfen ob ein IO gesetzt. Zusätzliche überprüfung, sollte mal ein IO gesetzt sein
                #     toggle_gpio(channel_list[filter], True)
                #     logging.info("GPIO normal gesetzt... kein Fehler")
                # else:
                #     gpio_null(channel_list)
                #     toggle_gpio(channel_list[filter], True)
                #     logging.info("GPIO nicht normal gesetzt... irgendein IO war gesetzt")
                set_relay(filter, True)
                time.sleep(5)
                #Nun kan Messung erfolgen..
                #Einstelleungen
                for c in range(0,10):
                        if can_ids[filter][6]==canNachrichtenID[c]:
                            merker=int.from_bytes(CanNachrichtenInhalt[c],'little')
                            measurement_param["StepsLT"]=merker   #1x6 int
                        if can_ids[filter][7]==canNachrichtenID[c]:
                            merker=int.from_bytes(CanNachrichtenInhalt[c],'little')
                            measurement_param["StepsGT"]=merker  #1x7 int
                        if can_ids[filter][8]==canNachrichtenID[c]:
                            merker=int.from_bytes(CanNachrichtenInhalt[c],'little')
                            measurement_param["MesperLT"]=merker  #1x8 int
                        if can_ids[filter][9]==canNachrichtenID[c]:
                            merker=int.from_bytes(CanNachrichtenInhalt[c],'little')
                            measurement_param["MesPerGT"]=merker  #1x9 int
                        if can_ids[filter][4]==canNachrichtenID[c]:
                            #merker=struct.unpack('d',CanNachrichtenInhalt[c])[0]
                            merker=float(int.from_bytes(CanNachrichtenInhalt[c],'little'))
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
                        if can_ids[filter][5]==canNachrichtenID[c]:
                            merker=float(int.from_bytes(CanNachrichtenInhalt[c],'little'))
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
                        if can_ids[filter][2]==canNachrichtenID[c]:
                            #!!!Abfangen Division durch null
                            merker=int.from_bytes(CanNachrichtenInhalt[c],'little')/1000000
                            #merker=struct.unpack('d',CanNachrichtenInhalt[c])[0]
                            measurement_param["Ampl"]=merker    #1x2
                            logging.info("Wert AMPL %s",merker)
                        if can_ids[filter][3]==canNachrichtenID[c]:
                            #!!!Abfangen Division durch null
                            merker=int.from_bytes(CanNachrichtenInhalt[c],'little')/1000000
                            #merker=struct.unpack('d',CanNachrichtenInhalt[c])[0]
                            logging.info("BIAS ID %s",canNachrichtenID[c])
                            logging.info("Wert Bias %s",merker)
                            measurement_param["bias"]=merker    #1x3
                        if can_ids[filter][1]==canNachrichtenID[c]:     #!!!!!!!!Anpassen!!!!!!!!!!!!!!
                            #Zerlegung der Werte...
                            zwischenwert=CanNachrichtenInhalt[c][0:1]
                            logging.info("Modus Auswahle ID %s", canNachrichtenID[c])
                            logging.info("Wert:zwischenwert %s ", zwischenwert)
                            #Berechnung Mod´
                            logging.info("Modus")
                            ergebnisWert1=int.from_bytes(zwischenwert,'little')
                            logging.info("Wert:ergebnisWert1 %s", ergebnisWert1)
                            if ergebnisWert1==1:
                                measurement_param["Mode"]=PotentiostatMode.POTMODE_GALVANOSTATIC
                                logging.info("modus POTMODE_GALVANOSTATIC wurde ausgewählt")
                            elif ergebnisWert1==2:
                                measurement_param["Mode"]=PotentiostatMode.POTMODE_POTENTIOSTATIC
                                logging.info("modus .........1 wurde ausgewählt")
                            elif ergebnisWert1==3:
                                measurement_param["Mode"]=PotentiostatMode.POTMODE_PSEUDOGALVANOSTATIC
                                logging.info("modus .........2 wurde ausgewählt")
                            else:
                                logging.info("Irgendwas lief schief kein Modus ausgewählt") 
                            #Berechnung Typ      
                            zwischenwert=CanNachrichtenInhalt[c][1:2]
                            logging.info("Modus Auswahle ID %s", canNachrichtenID[c])
                            logging.info("Wert:zwischenwert %s ", zwischenwert)
                            #Berechnung Mod
                            logging.info("TYP")
                            ergebnisWert2=int.from_bytes(zwischenwert,'little')
                            logging.info("Wert:ergebnisWert1 %s", ergebnisWert2)
                            logging.info("Wert für den Typ %s",ergebnisWert2)
                            if ergebnisWert2==1:
                                zahner_object.setupPad4ModeGlobal(Pad4Mode.VOLTAGE)
                                measurement_param["Pad"]=Pad4Mode.VOLTAGE
                                zahner_object.enablePad4Global()
                                zahner_object.setupPad4Channel(1,1,1,5.0,shuntResistor=10e-3)
                                #zahner_object.setupPad4Channel(1,2,1,5.0,shuntResistor=10e-3)
                                zahner_object.setupPad4Channel(1,3,1,1.0,shuntResistor=10e-3)
                                #zahner_object.setupPad4Channel(1,4,1,1.0,shuntResistor=10e-3)
                                
                                logging.info("PAD Voltage ausgewählt")
                                
                            elif ergebnisWert2==2:
                                #zahner_object.setupPad4ModeGlobal(Pad4Mode.CURRENT)
                                #measurement_param["Pad"]=Pad4Mode.CURRENT
                                #zahner_object.enablePad4Global()
                                #zahner_object.setupPad4Channel(1,1,1,5.0,shuntResistor=10e-3)
                                #zahner_object.setupPad4Channel(1,2,1,5.0,shuntResistor=10e-3)
                                #zahner_object.setupPad4Channel(1,3,1,1.0,shuntResistor=10e-3)
                                #zahner_object.setupPad4Channel(1,4,1,1.0,shuntResistor=10e-3)
                                
                                logging.info("PAD Current ausgewählt")

                            elif ergebnisWert2==3:
                                #measurement_param["Pad"]=0
                                logging.info("3 wurde für PAD ausgewählt")
                            else:
                                #measurement_param["Pad"]=0
                                zahner_object.setupPad4Channel(1,1,0)
                                zahner_object.setupPad4Channel(1,2,0)
                                zahner_object.setupPad4Channel(1,3,0)
                                zahner_object.setupPad4Channel(1,4,0)
                                logging.info("Kein PAD nix ausgewählt")
                    
                        
                        

                        """if
                        enum Pad4Mode(value)
                        VOLTAGE = <Pad4Mode.VOLTAGE: 0>
                        CURRENT = <Pad4Mode.CURRENT: 1>
                        """ 
                #zahner_object.setupPad4Channel(1,1,1,5.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,2,1,5.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,3,1,1.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,4,1,1.0,shuntResistor=10e-3)
                #zahner_object.setupPad4ModeGlobal(Pad4Mode.VOLTAGE)  # or Pad4Mode.CURRENT
                #zahner_object.enablePad4Global()
                #zahner_object.setEISOutputFileName("Kanal"+filter)
                logging.info("4------Verarbeitung beendet\n")
                logging.info("5------Messung wird gestartet")
                statusAnzege(lcd, 5, filter+1+offset)
                #lcd.print(' ' * 20)
                #lcd.cursor_position(0, 1)
                #lcd.print("Messung")
                # Enable potentiostat
                # Send active channel info to Basytec
                # Measure impedance
                # deactivate channel and toggle the GPIO pi
                #ioergebnis=setup_gpio(channel_numbers[filter])
                logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen" )
                try:  
                    
                    kanal_fest=(filter+1+offset)
                    logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen. Part 1" )
                    zahner_object.setEISOutputFileName("Kanal_"+str(kanal_fest))    #Namens festlegung
                    logging.info("Test stufe 5 ")
                    logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen. Part 2" )
                    zahner_object=setup_measurementt(zahner_object,measurement_param)
                    logging.info("Test stufe 5 1 ")
                    #Anpassungen für PAD4 messung
                    # zahnerZennium.setupPad4ChannelWithVoltageRange(Carte,KANAL,Aktiv/nicht aktiv,Wertebereich, shunt)
                    # zahnerZennium.setupPad4Channel(1, 1, 1, voltageRange=4.0, shuntResistor=10e-3)
                    logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen. Part 3" )
                    zahner_object.enablePotentiostat()
                    logging.info("Test stufe 5 2 ")
                    logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen. Part 4" )
                    
                    zahner_object.measureEIS()
                    logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen. Part 5" )
                    zahner_object.disablePotentiostat()
                    logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen. Part 6" )
                    #zahner_object.disablePad4Global()
                    logging.info("Wir sind in Stufe 5 jetzt könnte das Problem auftauschen. Part 7" )
                    zahner_object.setAmplitude(0)
                    #Muss PAD4 noch dedaktiviert werden??
                    logging.info("Hier endet Stufe 5 jetzt sollte nix meher passieren" )
                    statusAnzege(lcd, 6, filter+1+offset)
                except:
                    logging.info("Fehler bei der Messung.....")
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

    
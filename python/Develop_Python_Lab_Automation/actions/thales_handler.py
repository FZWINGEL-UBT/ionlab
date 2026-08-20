import logging
from thales_remote.connection import ThalesRemoteConnection
from thales_remote.script_wrapper import ThalesRemoteScriptWrapper, FileNaming, ScanDirection, ScanStrategy,PotentiostatMode,Pad4Mode
 
    
class ThalesHandler:
    """Kapselt die gesamte Steuerung der Zahner-Zennium Hardware via Thales-Software."""
    
    def __init__(self, ip="127.0.0.1", storage_path="d:\\Zahner\\Data"):
        logging.basicConfig(filename='program.log',format='%(asctime)s %(message)s', level=logging.DEBUG,filemode='a')
        self.ip = ip
        self.storage_path = storage_path
        self.zahner_object = None
        self.connection = None
        self.zahner_object =0 
        self.pad4merker=False
        logging.info("Objekt erstellt")
        #self.measurement_param=dict()


    def connect(self):
        """Baut die Netzwerkverbindung zur Thales-Software auf und kalibriert das Gerät."""
        try:
            logging.info("Connect aufgerufen .....")
            self.connection = ThalesRemoteConnection()
            logging.info("Verbinden ........")
            self.connection.connectToTerm(self.ip)
            self.zahner_object = ThalesRemoteScriptWrapper(self.connection)
            logging.info(self.zahner_object)
            self.zahner_object.forceThalesIntoRemoteScript()
            self.zahner_object.calibrateOffsets()
            
            self.zahner_object.setEISOutputPath(self.storage_path)
            self.zahner_object.setEISNaming(FileNaming.DATE_TIME)
            self.zahner_object.setEISOutputFileName("spectra")  #Erforderlich ?
            return True
        except Exception as e:
            logging.error(f"Thales Verbindungsfehler oder Kalibrierung fehlgeschlagen: {e}")
            return False

    def disconnect(self):
        """Trennt die Verbindung zur Thales-Software ordnungsgemäß."""
        if self.connection:
            try:
                self.zahner_object.disconnectFromTerm()
            except:
                pass
            self.connection = None

    def configure_measurement(self, params):
        """Übergibt die ermittelten CAN-Parameter an die Zahner-Messsoftware."""
        if not self.zahner_object:
            return False
        try:
            #self.zahner_object.setPotentiostatMode(params["Mode"])
            self.zahner_object.setAmplitude(params["Ampl"])
            self.zahner_object.setCurrent(params["bias"])
            self.zahner_object.setLowerFrequencyLimit(params["lowfreq"])
            self.zahner_object.setStartFrequency(params["upperfreq"])
            self.zahner_object.setUpperFrequencyLimit(params["upperfreq"])
            self.zahner_object.setLowerNumberOfPeriods(params["MesperLT"])
            self.zahner_object.setLowerStepsPerDecade(params["StepsLT"])
            self.zahner_object.setUpperNumberOfPeriods(params["MesPerGT"])
            self.zahner_object.setUpperStepsPerDecade(params["StepsGT"])
            logging.info("Mode wird bearbeitet........")
            mode = params.get('Mode')
            if mode =="POTMODE_GALVANOSTATIC":
                self.zahner_object.setPotentiostatMode(PotentiostatMode.POTMODE_GALVANOSTATIC)
                
            elif mode =="POTMODE_POTENTIOSTATIC":
                self.zahner_object.setPotentiostatMode(PotentiostatMode.POTMODE_POTENTIOSTATIC)
            elif mode == "POTMODE_PSEUDOGALVANOSTATIC":
                self.zahner_object.setPotentiostatMode(PotentiostatMode.POTMODE_PSEUDOGALVANOSTATIC)
            else:
                self.zahner_object.setPotentiostatMode(PotentiostatMode.POTMODE_GALVANOSTATIC)
                logging.info("!!Achtung:Es gab keine gültigen Mod Galvanostatic ist als standart ausgewählr!!")


            #pad4Mode=measurement_param["Pad"]
            
            self.zahner_object.setScanDirection(ScanDirection.START_TO_MAX)
            self.zahner_object.setScanStrategy(ScanStrategy.SINGLE_SINE)
            self.zahner_object.setPotential(1)
            logging.info("Pad wird bearbeitet........")
            pad_mode = params.get('Pad')
            if pad_mode =="Pad4ModeVOLTAGE":
                logging.info("Pad Voltage........")
                self.zahner_object.setupPad4Channel(1,1,1,5.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,2,1,5.0,shuntResistor=10e-3)
                self.zahner_object.setupPad4Channel(1,3,1,1.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,4,1,1.0,shuntResistor=10e-3)  
                self.zahner_object.enablePad4Global(Pad4Mode.VOLTAGE)
                self.zahner_object.enablePad4Global()
                self.pad4merker=True
            elif pad_mode =="Pad4ModeCURRENT":
                logging.info("Pad CURRENT........")
                #zahner_object.setupPad4ModeGlobal(Pad4Mode.CURRENT)
                #measurement_param["Pad"]=Pad4Mode.CURRENT
                #zahner_object.enablePad4Global()
                #zahner_object.setupPad4Channel(1,1,1,5.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,2,1,5.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,3,1,1.0,shuntResistor=10e-3)
                #zahner_object.setupPad4Channel(1,4,1,1.0,shuntResistor=10e-3)
                pass
            elif pad_mode ==None:
                logging.info("Keine Messung Ausgewählt.........")
                self.zahner_object.setupPad4Channel(1,1,0)
                self.zahner_object.setupPad4Channel(1,2,0)
                self.zahner_object.setupPad4Channel(1,3,0)
                self.zahner_object.setupPad4Channel(1,4,0)
                if self.pad4merker==True:
                    #self.zahner_object.disablePad4Global()
                    self.pad4merker=False
            else:
                logging.info("Keine eindeutige Auswahl.........")
                if self.pad4merker==True:
                                    #self.zahner_object.disablePad4Global()
                                    self.pad4merker=False

            return True
        except Exception as e:
            logging.error(f"Fehler beim Setzen der Thales-Messparameter: {e}")
            return False

    def run_eis(self, filename):
        """Startet die elektrochemische Impedanzspektroskopie (EIS)."""
        if not self.zahner_object:
            return False
        try:
            logging.info("Dateinme wird festgelegt")
            self.zahner_object.setEISOutputFileName(filename)
            logging.info("enablePotentiostat.......")
            self.zahner_object.enablePotentiostat()
            logging.info("measureEIS.......")
            self.zahner_object.measureEIS()
            logging.info("Verbindungsabbau.......")
            self.zahner_object.disablePotentiostat()
            self.zahner_object.setAmplitude(0)

            return True
        except Exception as e:
            logging.error(f"Kritischer Fehler während der aktiven EIS-Messung: {e}")
            return False
    def read_data(self):
        #Abfrage der Daten
        # Funktion für Datenabruf 
        pass
        
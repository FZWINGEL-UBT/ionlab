% Test file for BaSyTecPLNTestPlan class

% Path to the example PLN file
examplePLNFile = fullfile('..', '04_toolbox', 'ElectrochemicalTest','TestPlan','BaSyTec_Examples', 'Param_v9.pln');

% Test importing the PLN file
testPlan = BaSyTecPLNTestPlan.importFromPLN(examplePLNFile);

% Display the steps
for i = 1:numel(testPlan.Steps)
    step = testPlan.Steps{i};
    fprintf('Step %d: %s\n', i, step.Name);
end

% Define RRC model parameters
params = struct();
params.R0 = 0.05;      % Ohm
params.R1 = 0.01;      % Ohm
params.C1 = 2000;      % Farad
params.Qref = 2.5;     % Ah
ocv_soc = [0, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95, 1.0];
ocv_volt = [2.8, 3.0, 3.2, 3.4, 3.6, 3.6, 3.7, 3.8, 3.9, 4.0, 4.1, 4.15, 4.2];

plot(ocv_soc,ocv_volt)
params.OCV = @(soc) interp1(ocv_soc, ocv_volt, min(max(soc,0),1), 'linear', 'extrap');

% Initial state: SOC = 0.1, V_RC = 0
x0 = [0.1; 0];

% Create RRC model
rrc = RRCModel(params, x0);

% Wrap the model in a BatteryAdaptor
batteryAdaptor = BatteryAdaptor(rrc, params.Qref, 4.2, 3.0);

% Create a SimulatedTester
simulatedTester = SimulatedTester(batteryAdaptor, testPlan);

% Execute the TestPlan
disp('--- Running RRC Model CC/CV Protocol ---');
simulatedTester.run();
disp('Simulation TestResult:');
disp(simulatedTester.TestResult);

SimpleBatteryTimeSeriesPlot.plotPropertiesVsTime(simulatedTester.TestResult,{'Voltage','Current','Tamb'});

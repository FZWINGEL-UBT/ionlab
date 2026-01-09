%% Test_RRCModel_CC_Protocol
% Test script: Set up RRC model, simple CC/CV charge/discharge protocol, and run with SimulatedTester
close all
% Define RRC model parameters
params = struct();
params.R0 = 0.05;      % Ohm
params.R1 = 0.01;      % Ohm
params.C1 = 2000;      % Farad
params.Qref = 2.2;     % Ah
ocv_soc = [0, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95, 1.0];
ocv_volt = [2.8, 3.0, 3.2, 3.4, 3.5, 3.6, 3.65, 3.7, 3.82, 3.9, 4.1, 4.15, 4.2];
params.OCV = @(soc) interp1(ocv_soc, ocv_volt, min(max(soc,0),1), 'linear', 'extrap');

% Initial state: SOC = 0.1, V_RC = 0
x0 = [0.1; 0];

% Create RRC model
rrc = RRCModel(params, x0);

% Create adaptor
adaptor = BatteryAdaptor(rrc, params.Qref, 4.2, 3.1);

% Define protocol: 1 CC charge, 1 CV charge, 1 CC discharge, 1 CV discharge
cc_charge = CCStep('Name', 'CCCharge','CRate',1.0, 'Direction', 'Charge', ...
    'EndCriteria', {VoltageEndCriterion('useAdaptorUpper', 'Above')}, 'FixedStepNumber', 100);
cv_charge = CVStep('Name', 'Wurstbrot', 'Voltage', 'useAdaptorUpper', 'Direction', 'Charge', ...
    'EndCriteria', {CurrentEndCriterion(0.1, 'Below')}, 'FixedStepNumber', 3);
cc_discharge = CCStep('Name', 'CCDischarge', 'CRate', 2.0, 'Direction', 'Discharge', ...
    'EndCriteria', {VoltageEndCriterion('useAdaptorLower', 'Below')}, 'FixedStepNumber', 100);
cv_discharge = CVStep('Name', 'CVDischarge', 'Voltage', 'useAdaptorLower', 'Direction', 'Discharge', ...
    'EndCriteria', {CurrentEndCriterion(-0.1, 'Above')}, 'FixedStepNumber', 20);


plan = TestPlan('Name', 'Simple CC/CV Protocol', 'Description', 'CC/CV charge and discharge', ...
    'Steps', {cc_charge, cv_charge, cc_discharge, cv_discharge});

% Create simulated tester
tester = SimulatedTester(adaptor, plan);

disp('--- Running RRC Model CC/CV Protocol ---');
tester.run();
disp('Simulation TestResult:');
disp(tester.TestResult);

BatteryLoggerPlot.plotVoltageAndCurrentVsTime(tester.TestResult);

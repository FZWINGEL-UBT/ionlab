%% Test_P2DBatteryModel_CC_Protocol
% Test script: Set up P2DBatteryModel, simple CC/CV charge/discharge protocol, and run with SimulatedTester
close all

% Load system parameters
sys_json = fileread(fullfile('06_parameters','system','P2DBatteryModel','PAT.json'));
config = jsondecode(sys_json);

% Load component parameters (updated paths and filenames)
anode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','anode.json'));
cathode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','cathode.json'));
separator_json = fileread(fullfile('06_parameters','component','P2DSeparatorComponent','separator.json'));
electrolyte_json = fileread(fullfile('06_parameters','component','P2DElectrolyteComponent','electrolyte.json'));

anode = jsondecode(anode_json);
cathode = jsondecode(cathode_json);
separator = jsondecode(separator_json);
electrolyte = jsondecode(electrolyte_json);

% Assemble config struct for P2DBatteryModel
%config = struct();
%config.SystemParameters = systemParams;
%config.Components = struct();
config.Components.NegativeElectrode = anode;
config.Components.PositiveElectrode = cathode;
config.Components.Separator = separator;
config.Components.Electrolyte =  electrolyte;

% Construct the battery model
battery = P2DBatteryModel(config);
% This can be used to reset the number of grid elements. If not set 10
% elements are default
%battery.reInitializeGrid(5, 5, 5, 5, 5)

% --- Setup Adaptor ---
Qref = 0.008;
upperV = 4.2;
lowerV = 3;
adaptor = BatteryAdaptor(battery, Qref, upperV, lowerV);

% --- Define Protocol: 1 CC charge, 1 CV charge, 1 CC discharge, 1 CV discharge ---
cc_charge = CCStep('Name', 'CCCharge', 'CRate', 1.0, 'Direction', 'Charge', ...
    'EndCriteria', {VoltageEndCriterion(4.2, 'Above')}, 'FixedStepNumber', 100);
cv_charge = CVStep('Name', 'CVCharge', 'Voltage', 4.2, 'Direction', 'Charge', ...
    'EndCriteria', {CurrentEndCriterion(0.0008, 'Below')}, 'FixedStepNumber', 10);
cc_discharge = CCStep('Name', 'CCDischarge', 'CRate', 2.0, 'Direction', 'Discharge', ...
    'EndCriteria', {VoltageEndCriterion(3, 'Below')}, 'FixedStepNumber', 100);
cv_discharge = CVStep('Name', 'CVDischarge', 'Voltage', 3, 'Direction', 'Discharge', ...
    'EndCriteria', {TimeEndCriterion(300)}, 'FixedStepNumber', 10);

plan = TestPlan('Name', 'Simple CC/CV Protocol', 'Description', 'CC/CV charge and discharge', ...
    'Steps', {cc_charge, cv_charge,cc_discharge,cv_discharge});

% --- Create simulated tester ---
tester = SimulatedTester(adaptor, plan);

disp('--- Running P2DBatteryModel CC/CV Protocol ---');
tester.run();
disp('Simulation TestResult:');
disp(tester.TestResult);

% --- Plot results ---
SimpleBatteryTimeSeriesPlot.plotPropertiesVsTime(tester.TestResult,{'Voltage','Current','Capacity_Step','Potential_NegativeElectrode','Potential_PositiveElectrode'});
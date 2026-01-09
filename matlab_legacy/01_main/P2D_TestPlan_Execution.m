%% P2DBatteryModel with Basytec Test Plan
% Test script: Set up P2DBatteryModel, import basytec protocol, and run with SimulatedTester
clear
clc

%% %%%%% Setup P2DBatteryModel %%%%% %%

% Load system parameters
sys_json = fileread(fullfile('06_parameters','system','P2DBatteryModel','PAT.json'));
systemParams = jsondecode(sys_json);

% Load component parameters
anode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','anode.json'));
cathode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','cathode.json'));
separator_json = fileread(fullfile('06_parameters','component','P2DSeparatorComponent','separator.json'));
electrolyte_json = fileread(fullfile('06_parameters','component','P2DElectrolyteComponent','electrolyte.json'));

anode = jsondecode(anode_json);
cathode = jsondecode(cathode_json);
separator = jsondecode(separator_json);
electrolyte = jsondecode(electrolyte_json);

config = struct();
config.SystemParameters = systemParams;
config.Components = struct();
config.Components.NegativeElectrode = anode;
config.Components.PositiveElectrode = cathode;
config.Components.Separator = separator;
config.Components.Electrolyte = electrolyte;

battery = P2DBatteryModel(config);
% This can be used to reset the number of grid elements. If not set 10
% elements are default
battery.reInitializeGrid(5, 5, 5, 5, 5)

% --- Setup Adaptor ---
Qref = 0.008;
upperV = 4.2;
lowerV = 3;
adaptor = BatteryAdaptor(battery, Qref, upperV, lowerV);

%% %%% Import Basytec Test Plan %%%%% %%

examplePLNFile = fullfile('.', 'Files Sophia', 'Test Files',['250725_Marination_Formation_BOL.pln']);

% Test importing the PLN file
plan = BaSyTecPLNTestPlan.importFromPLN(examplePLNFile);

%% %%%%% Simulation %%%%% %%
% --- Create simulated tester ---
tester = SimulatedTester(adaptor, plan);

disp('--- Running P2DBatteryModel based on Basytec Script ---');
tester.run();
disp('Simulation TestResult:');
disp(tester.TestResult);

% --- Plot results ---
SimpleBatteryTimeSeriesPlot.plotPropertiesVsTime(tester.TestResult,{'Voltage','Current'});






% Test script for reading and plotting Zahner impedance data
% Usage: Place a Zahner data file in the same folder or provide the path below

clear all
close all

% Specify the Zahner data file path
%filePath = fullfile('..','04_toolbox','DataHandling','ExampleResults','cathode_tro_2.txt');
%filePath = 'C:\Users\frido\Documents\work\00_desk\2412_GITT_Paper\trotousity\12.08.2025\12.08.2025\anode_avl01_tor.txt'
%filePath = 'C:\Users\frido\Documents\work\00_desk\2412_GITT_Paper\trotousity\12.08.2025\12.08.2025\anode_avl01_tor_02.txt'
filePath = 'C:\Users\frido\Documents\work\00_desk\2412_GITT_Paper\trotousity\12.08.2025\12.08.2025\anode_avl02_con.txt'
filePath = 'C:\Users\frido\Documents\work\00_desk\2412_GITT_Paper\trotousity\12.08.2025\12.08.2025\cathode_avl02_con.txt'

%filePath = fullfile('..','04_toolbox','DataHandling','ExampleResults','cathode_leit_2.txt');

% Read the impedance data using Dev_Zahner
resultStep = Dev_Zahner.translateFileToTestResultStep(filePath);

% Create a TestResult and add the TestResultStep
result = TestResult('ZahnerTest', struct(), [], [], []);
result.StepResults{end+1} = resultStep;

% Plot impedance using ResultStepPlot

ResultStepPlot.plotImpedance(resultStep);

% Extract EISStep from Zahner file
eisStep = Dev_Zahner.makeEISStepFromFile(filePath);

% Create TLMQModel (use reasonable parameters)
params = struct();
params.R_ion = 10;      % Ohm
params.R0 = 8.08;          % Ohm
params.Q_S = 1e-3;      % F
params.gamma = 0.8;     % exponent
x0 = [];
model = TLMQModel(params, x0);
Qref = 1;
upperV = 5;
lowerV = 0;
adaptor = BatteryAdaptor(model, Qref, upperV, lowerV);

% Create TestPlan with extracted EISStep
testPlan = TestPlan('Name', 'Simulated Zahner EIS', 'Steps', {eisStep}, 'Variables', struct());

% Simulate protocol
tester = SimulatedTester(adaptor, testPlan);
tester.run();

% Extract simulated impedance results
simStep = tester.TestResult.StepResults{1};


% Compare experimental and simulated impedance in one plot

%ResultStepPlot.CompareImpedance({resultStep, simStep}, {'Experiment', 'Simulation'});
ResultStepPlot.plotImpedance(resultStep);

% --- Parameter Estimation ---
paramInit = params;
paramNames = {'R_ion', 'R0', 'Q_S', 'gamma'};
x0 = [];
adaptorArgs = {Qref, upperV, lowerV};
options = optimset('Display','iter');
[optParams, resHistory] = ImpedanceParameterEstimator.estimateParams(@TLMQModel, paramInit, paramNames, resultStep, eisStep, x0, adaptorArgs, options);

% Simulate with optimized parameters
optModel = TLMQModel(optParams, x0);
optAdaptor = BatteryAdaptor(optModel, Qref, upperV, lowerV);
optTester = SimulatedTester(optAdaptor, testPlan);
optTester.run();
optStep = optTester.TestResult.StepResults{1};

% Compare all: experiment, initial simulation, optimized simulation
ResultStepPlot.CompareImpedance({resultStep,  optStep}, {'Experiment', 'Optimized'});



R_ion= optParams.R_ion;
A=pi*(0.009)^2;
d=0.000055519;
kappa= 0.175; % S/m (example value, adjust as needed)
eps= 1-0.56019-0.043294; % 
tau = (R_ion * A * kappa*eps)/(2*d)
beta=log(1/tau)/log(eps)+1

% comression_factor = 0.32308;
% R0_electrode = 1.7;
% R_sep=optParams.R0-R0_electrode;
% d_sep=(260*10^-6)*comression_factor
% eps_sep_PM=0.1/comression_factor
% eps_sep = 1-eps_sep_PM
% tau_sep= (R_sep * A * kappa*eps_sep)/(d_sep)
%  beta_sep=log(1/tau_sep)/log(eps_sep)+1


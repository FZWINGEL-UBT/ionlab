% Test script for TLMQModel impedance simulation
close all;
clear all

% Define TLMQModel parameters
params = struct();
params.R_ion = 10;      % Ohm
params.R0 = 2;      % Ohm
params.Q_S = 1e-3;      % F
params.gamma = 0.8;     % exponent
x0 = [];                % Initial state (not used for impedance)

% Create TLMQModel
model = TLMQModel(params, x0);

% Create BatteryAdaptor for TLMQModel
Qref = 1; % Reference capacity (Ah), not used for impedance but required by adaptor
upperV = 5; % Upper voltage cutoff (V)
lowerV = 0; % Lower voltage cutoff (V)
adaptor = BatteryAdaptor(model, Qref, upperV, lowerV);

% Define frequency vector (Hz)
freqs = logspace(0, 5, 50); % 1 Hz to 100 kHz

% Create EIS test step and test plan
EISstep = EISStep('Name', 'EIS', 'Frequencies', freqs, 'Amplitude', 0.01, 'Mode', 'potentiostatic');
testPlan = TestPlan('Name', 'TLMQ Impedance Test', 'Steps', {EISstep}, 'Variables', struct());

% Optionally, run with SimulatedTester (if implemented)
% Run protocol with SimulatedTester
tester = SimulatedTester(adaptor, testPlan);
tester.run();

% Extract and plot simulated impedance results from TestResultStep
resultStep = tester.TestResult.StepResults{2};


ResultStepPlot.plotImpedance(resultStep);

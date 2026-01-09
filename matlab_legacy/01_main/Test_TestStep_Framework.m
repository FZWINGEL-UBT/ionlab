%% Test_TestStep_Framework
% Test script for TestStep, CCStep, CVStep, LoopStep, TestPlan, and EndCriteria classes

% Import EndCriterion classes
% (Assumes path is set or use addpath if needed)

% Create end criteria objects
voltageEnd = VoltageEndCriterion(4.2, 'Above');
timeEnd = TimeEndCriterion(3600); % 1 hour
currentEnd = CurrentEndCriterion(0.05, 'Below');
%cRateEnd = CRateEndCriterion(0.1, 'Below');

% System-referenced end criteria
voltageSysUpper = VoltageEndCriterion('UpperVoltageCutoff', 'Above');
voltageSysLower = VoltageEndCriterion('LowerVoltageCutoff', 'Below');
currentSysCutoff = CurrentEndCriterion('CurrentCutoff', 'Below');
%cRateSysCutoff = CRateEndCriterion(@(sys) sys.DynamicCRate, 'Below');

% Create constant current steps with new EndCriterion objects
cc1 = CCStep('Name', 'Charge', 'Current', 1.0, 'Direction', 'Charge', 'EndCriteria', {voltageEnd, timeEnd, voltageSysUpper}, 'FixedStepNumber', 100);
cc2 = CCStep('Name', 'Discharge', 'CRate', 0.5, 'Direction', 'Discharge', 'EndCriteria', {voltageSysLower}, 'FixedStepNumber', 100);

% Create a constant voltage step
%cv1 = CVStep('Name', 'CV Hold', 'Voltage', 4.2, 'Direction', 'Charge', 'EndCriteria', {currentEnd, timeEnd, currentSysCutoff, cRateSysCutoff}, 'FixedStepNumber', 100);

% Create a loop step with the CC and CV steps
loop = LoopStep('Name', 'Basic Loop', 'Steps', {cc1, cc2}, 'NumCycles', 3, 'EndCriteria', {});

% Create a test plan with the loop step
plan = TestPlan('Name', 'Demo Protocol', 'Description', 'A protocol with CC and CV steps in a loop', 'Steps', {loop});

disp('--- CCStep 1 ---');
disp(cc1);
disp('--- CCStep 2 ---');
disp(cc2);
disp('--- LoopStep ---');
disp(loop);
disp('--- TestPlan ---');
disp(plan);

% Example: get execution params for a dummy electrochemical system
DummyECSys = struct('Qref', 2.2, ...
    'UpperVoltageCutoff', 4.25, ...
    'LowerVoltageCutoff', 3.0); % e.g., 2.2 Ah, system cutoffs
params1 = cc1.getExecutionParams(DummyECSys);
params2 = cc2.getExecutionParams(DummyECSys);
paramsLoop = loop.getExecutionParams(DummyECSys);
paramsPlan = plan.getAllExecutionParams(DummyECSys);

disp('--- Execution Params for CCStep 1 ---');
disp(params1);
disp('--- Execution Params for CCStep 2 ---');
disp(params2);
disp('--- Execution Params for LoopStep ---');
disp(paramsLoop);
disp('--- Execution Params for TestPlan ---');
disp(paramsPlan);

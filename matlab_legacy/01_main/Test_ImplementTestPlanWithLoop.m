%% Test_CyclingStep_Protocol
% Test script for LoopStep and CCStep classes

% Create two constant current steps
cc1 = CCStep('Name', 'Charge', 'Current', 1.0, 'Direction', 'Charge', 'EndCriteria', {VoltageEndCriterion(4.2, 'Above')}, 'LogConfig', FixedStepNumberLogger(10));
cc2 = CCStep('Name', 'Discharge', 'CRate', 0.5, 'Direction', 'Discharge', 'EndCriteria', {VoltageEndCriterion(3.0, 'Below')}, 'LogConfig', FixedStepNumberLogger(10));

% Create a loop step with the two CC steps
loop = LoopStep('Name', 'Basic Loop', 'Steps', {cc1, cc2}, 'NumCycles', 3, 'EndCriteria', {}, 'LogConfig', FixedStepNumberLogger(10));

% Print step info
disp('--- CCStep 1 ---');
disp(cc1);
disp('--- CCStep 2 ---');
disp(cc2);
disp('--- LoopStep ---');
disp(loop);

% Example: get execution params for a dummy electrochemical system
DummyECSys = struct('Qref', 2.2); % e.g., 2.2 Ah
params1 = cc1.getExecutionParams(DummyECSys);
params2 = cc2.getExecutionParams(DummyECSys);
paramsLoop = loop.getExecutionParams(DummyECSys);

% Display execution parameters
disp('--- Execution Params for CCStep 1 ---');
disp(params1);
disp('--- Execution Params for CCStep 2 ---');
disp(params2);
disp('--- Execution Params for LoopStep ---');
disp(paramsLoop);

% Test script for loading a test file and linking to EIS steps
close all;

% Define the file path for the example test plan
exampleTestPlanPath = fullfile('..', '04_toolbox', 'ElectrochemicalTest', 'TestPlan', 'BaSyTec_Examples', 'Param_v9_short.pln');

testPlan = BaSyTecPLNTestPlan.importFromPLN(exampleTestPlanPath);

% Define the file path for the example result
exampleResultPath = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults', 'Param_AVL01_PAT_2915_short.txt');

testResult = Dev_Basytec.loadExperimentalResult(exampleResultPath);
Dev_Basytec.resultSteplinkTestPlanToResult(testPlan, testResult);
filepath{1} = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults','Kanal_9_250430221016_ser00.txt' );
filepath{2} = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults','Kanal_9_250430221016_ser01.txt' );
filepath{3} = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults','Kanal_9_250430221016_ser03.txt' );
filepath{4} = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults','Kanal_9_250501100350_ser00.txt' );
filepath{5} = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults','Kanal_9_250501100350_ser01.txt' );
filepath{6} = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults','Kanal_9_250501100350_ser03.txt' );
Dev_Basytec.AddEISData(filepath,testResult)

BatteryLoggerPlot.plotVoltageAndCurrentVsTime(testResult)

EISDataInResults = testResult.StepResults{58};
ResultStepPlot.plotImpedance(EISDataInResults)

% Extract all EIS steps using the new method
EISSteps = testResult.getStepsByCriteria(@(step) isa(step.TestStep, 'EISStep'));
for i = 1:numel(EISSteps)
    label{i} = EISSteps{i}.TestStep.TickLabel;
end

ResultStepPlot.CompareThreeElectrodeImpedance(EISSteps, label);
% Display the extracted EIS steps
disp('Extracted EIS Steps:');
disp(EISSteps);
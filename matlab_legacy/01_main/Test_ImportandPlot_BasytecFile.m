% Test script for importing Basytec results
close all
% Define the file path for the example result
%exampleFilePath = fullfile('..', '04_toolbox', 'DataHandling', 'ExampleResults', 'OCV_Gr_AVL_hr_17.txt');
exampleFilePath = "C:\Users\frido\Downloads\2371SoSo_CustomCell_Gr_NMC622250725_Marination_Formation_BOLSophia.txt"

%load Test Result
testResult = Dev_Basytec.loadExperimentalResult(exampleFilePath);
SimpleBatteryTimeSeriesPlot.plotPropertiesVsTime(testResult,{'Voltage','Current','Tamb','Capacity_Step'});

% Define the file path for the example test plan
%exampleTestPlanPath = fullfile('..', '04_toolbox', 'ElectrochemicalTest', 'TestPlan', 'BasyTec_Examples', '250129 General_OCV_Test_slow_hr.pln');
exampleTestPlanPath = "C:\Users\frido\Downloads\250725_Marination_Formation_BOL.pln"

% Load Testplan
testPlan = BaSyTecPLNTestPlan.importFromPLN(exampleTestPlanPath);

% Link the test plan to the test result
Dev_Basytec.resultSteplinkTestPlanToResult(testPlan, testResult);

% Plot Result
%SimpleBatteryTimeSeriesPlot.plotPropertiesVsTime(testResult,{'Voltage','Current'}, 'Highlight_Criteria', {struct('Type', 'StepLabel', 'Value', 'DCH_BREAK'), struct('Type', 'StepLabel', 'Value', 'CH_BREAK')});
SimpleBatteryTimeSeriesPlot.plotPropertiesVsTime(testResult,{'Voltage','Current','Tamb','Capacity_Step'}, 'Highlight_Criteria', {struct('Type', 'StepLabel', 'Value', 'A_LABEL')});

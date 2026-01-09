classdef SimulateCRateTest
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'Order_Polynom_Entropy', 'Type', 'double'),
                struct('Name', 'Order_Redlic_Kister', 'Type', 'double'),
                struct('Name', 'Electrode', 'Type', 'string'),
            };
        end

        

        % Define feasible file types
        function fileTypes = getFeasibleFileTypes()
            fileTypes = {'OCVTable','OCVInfoFile'};
        end

        % Define execution logic
        function execute(step, project)
            fprintf('Executing PreProcessOCV step: %s\n', step.Name);
            fprintf('Using project: %s\n', project.Name);
            fprintf('Cooler name');

            close all

            pp_specs = step.Properties; 
            projectpath = project.FileBase; % Assuming FileBase is the path to the project
            inputfiles = step.InputFiles; % Define the path to raw data
            outputfiles = step.OutputFiles; % Define the path to raw data


            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
                p2dmodel = project.Resources{ires}.Instance;
            end
            end

            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'CRATEData')
                crateData = project.Resources{ires}.Instance;
            end
            end

% Define protocol: 1 CC charge, 1 CV charge, 1 CC discharge, 1 CV discharge
cc_Discharge(1) = CCStep('Name', 'CCCharge', 'CRate', 0.05, 'Direction', 'Discharge', ...
    'EndCriteria', {VoltageEndCriterion(3, 'Below')}, 'FixedStepNumber', 100);
discret(:,1)=[4,4,4,5,5];
soc(1)=1;
cc_Discharge(2) = CCStep('Name', 'CCCharge', 'CRate', 0.2, 'Direction', 'Charge', ...
    'EndCriteria', {VoltageEndCriterion(4.2, 'Above')}, 'FixedStepNumber', 100);
discret(:,2)=[6,6,6,9,9];
soc(2)=0;
cc_Discharge(3) = CCStep('Name', 'CCCharge', 'CRate', 0.5, 'Direction', 'Discharge', ...
    'EndCriteria', {VoltageEndCriterion(3, 'Below')}, 'FixedStepNumber', 100);
            discret(:,3)=[8,8,8,8,8];%[8,8,8,8,8];
soc(3)=1;
cc_Discharge(4) = CCStep('Name', 'CCCharge', 'CRate', 2, 'Direction', 'Discharge', ...
    'EndCriteria', {VoltageEndCriterion(3, 'Below')}, 'FixedStepNumber', 100);
           discret(:,4)=[8,8,8,10,10];
soc(4)=1;
cc_Discharge(5) = CCStep('Name', 'CCCharge', 'CRate', 5, 'Direction', 'Discharge', ...
    'EndCriteria', {VoltageEndCriterion(3, 'Below')}, 'FixedStepNumber', 100);
            discret(:,5)=[10,10,10,12,12];%[12,12,12,20,20];
soc(5)=1;

simrats=[1,2,3,4,5];

%TestResults={TestResult,numel(simrats)};
N = numel(simrats);
TestResults = cell(1, N);  % Preallocate cell array

% for i = 1:N
%     TestResults{i} = TestResult();  % Replace with your class constructor
% end

% p2dmodel.NegativeElectrode.Parameters.p_Ds=[1e-12;1e-12];
% p2dmodel.PositiveElectrode.Parameters.p_Ds=[1e-12;1e-12];
% p2dmodel.NegativeElectrode.Parameters.sigma_s=10;
% p2dmodel.PositiveElectrode.Parameters.sigma_s=10;
% p2dmodel.NegativeElectrode.Parameters.beta=1.5;
% p2dmodel.PositiveElectrode.Parameters.beta=1.5;
for i=1:numel(simrats)
simID=simrats(i);
simID
plan = TestPlan('Name', 'Simple CC/CV Protocol', 'Description', 'CC/CV charge and discharge', ...
    'Steps', {cc_Discharge(simID)});


QRef = 0.0066;
upperV = 4.25;
lowerV = 3.0;
p2dmodel.reInitializeGrid(discret(1,simID),discret(2,simID),discret(3,simID),discret(4,simID),discret(5,simID));
model = p2dmodel;
batteryAdaptor = BatteryAdaptor(model, QRef, upperV, lowerV); % Wrap the model in the adaptor

% Create a simulated tester
tester = SimulatedTester(batteryAdaptor, plan);

% Run the test
tester.run('SOC',soc(simID));



TestResults{i}=tester.TestResult;

end

exprimentalResult = {};
exprimentalResult{1} = TestResult('Name','CRATE1','');
exprimentalResult{1}.StepResults = {crateData{1}};
exprimentalResult{2} = TestResult('Name','CRATE2','');
exprimentalResult{2}.StepResults = {crateData{2}};
exprimentalResult{3} = TestResult('Name','CRATE3','');
exprimentalResult{3}.StepResults = {crateData{3}};
exprimentalResult{4} = TestResult('Name','CRATE4','');
exprimentalResult{4}.StepResults = {crateData{4}};
exprimentalResult{5} = TestResult('Name','CRATE5','');
exprimentalResult{5}.StepResults = {crateData{5}};


%BatteryLoggerPlot.plotThreeElectrodeVoltageAndCurrentVsTime(tester.TestResult);
winterCol = winter(4);
autmnCol = autumn(3);


% Run the test with multiple test results and custom colors/line types
% BatteryLoggerPlot.plotThreeElectrodeVoltageAndCurrentVsCapacity(TestResults, ...
%     'Colors', {winterCol(1,:),winterCol(2,:), [1, 0, 0], [0.5, 0.5, 0.5]}, ...
%     'LineTypes', {'-', '-', ':', '-.'});
% 
% 
% 
% BatteryLoggerPlot.plotThreeElectrodeVoltageAndCurrentVsCapacity(exprimentalResult, ...
%     'Colors', {winterCol(1,:),autmnCol(2,:),winterCol(2,:), winterCol(3,:), winterCol(4,:)}, ...
%     'LineTypes', {'-', '-', '-', '-', '-'});

BatteryLoggerPlot.plotThreeElectrodeVoltageAndCurrentVsCapacity([TestResults,exprimentalResult], ...
    'Colors', {winterCol(1,:),autmnCol(2,:),winterCol(2,:), winterCol(3,:), winterCol(4,:),winterCol(1,:),autmnCol(2,:),winterCol(2,:), winterCol(3,:), winterCol(4,:)}, ...
    'LineTypes', {'-', '-', '-', '-', '-','--', '--', '--', '--', '--'});


% BatteryLoggerPlot.plotThreeElectrodeVoltageAndCurrentVsCapacity([TestResults,exprimentalResult], ...
%     'Colors', {winterCol(1,:),autmnCol(2,:),winterCol(2,:),winterCol(1,:),autmnCol(2,:),winterCol(2,:), winterCol(3,:), winterCol(4,:)}, ...
%     'LineTypes', {'-','-','-', '--', '--', '--', '--', '--'});
% 
% BatteryLoggerPlot.plotThreeElectrodeVoltageAndCurrentVsCapacity([TestResults,exprimentalResult], ...
%     'Colors', {winterCol(1,:),winterCol(1,:),autmnCol(2,:),winterCol(2,:), winterCol(3,:), winterCol(4,:)}, ...
%     'LineTypes', {'-', '--', '--', '--', '--', '--'});
      
        end

    end
end

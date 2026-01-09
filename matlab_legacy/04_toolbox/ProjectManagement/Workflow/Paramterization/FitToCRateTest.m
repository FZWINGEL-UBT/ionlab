classdef FitToCRateTest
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
            fprintf('Executing FitToCRateTest step: %s\n', step.Name);
            fprintf('Using project: %s\n', project.Name);

            close all

            pp_specs = step.Properties; 
            projectpath = project.FileBase; % Assuming FileBase is the path to the project
            inputfiles = step.InputFiles; % Define the path to raw data
            outputfiles = step.OutputFiles; % Define the path to raw data

            % Load resources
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

            % Define protocol: CC charge/discharge steps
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
            discret(:,3)=[8,8,8,8,8];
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

            % Preallocate cell array for test results
            N = numel(simrats);
            TestResults = cell(1, N);

            % Fit model to experimental data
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

            % Define parameter bounds directly in the execute method
            bounds = struct();
            bounds.beta_neg = [1.2, 4]; % Lower and upper bounds for beta_neg
            bounds.sigma_neg = [0.1, 100]; % Lower and upper bounds for sigma_neg
            bounds.Ds_neg = [13, 15]; % Lower and upper bounds for Ds_neg
            bounds.beta_pos = [1.2, 4]; % Lower and upper bounds for beta_pos
            bounds.sigma_pos = [0.1, 100]; % Lower and upper bounds for sigma_pos
            bounds.Ds_pos = [13, 15]; % Lower and upper bounds for Ds_pos

            % Optimization logic
            opts = optimoptions('surrogateopt','MaxFunctionEvaluations',500,'UseParallel',true);
            optimumParmaters = surrogateopt(@(params) FitToCRateTest.objectiveFunction(params, p2dmodel, simrats, cc_Discharge, soc,discret, exprimentalResult,projectpath), ...
                [bounds.beta_neg(1), bounds.sigma_neg(1), bounds.Ds_neg(1), bounds.beta_pos(1), bounds.sigma_pos(1), bounds.Ds_pos(1)], ...
                [bounds.beta_neg(2), bounds.sigma_neg(2), bounds.Ds_neg(2), bounds.beta_pos(2), bounds.sigma_pos(2), bounds.Ds_pos(2)],opts);


            beta_neg = optimumParmaters(1);
            sigma_neg = optimumParmaters(2);
            Ds_neg = optimumParmaters(3);
            beta_pos = optimumParmaters(4);
            sigma_pos = optimumParmaters(5);
            Ds_pos = optimumParmaters(6);
            for ires=1:numel(project.Resources)
                if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
                   % project.Resources{ires}.Instance.NegativeElectrode.beta
                    project.Resources{ires}.Instance.NegativeElectrode.Parameters.beta = beta_neg;
                    project.Resources{ires}.Instance.NegativeElectrode.Parameters.sigma_s = sigma_neg;
                    project.Resources{ires}.Instance.NegativeElectrode.Parameters.p_Ds = 1*10^(-Ds_neg).*ones(1,2);
                    project.Resources{ires}.Instance.PositiveElectrode.Parameters.beta = beta_pos;
                    project.Resources{ires}.Instance.PositiveElectrode.Parameters.sigma_s = sigma_pos;
                    project.Resources{ires}.Instance.PositiveElectrode.Parameters.p_Ds = 1*10^(-Ds_pos).*ones(1,2);
                end
            end

        end

        % Define objective function for optimization
        function error = objectiveFunction(params, p2dmodel, simrats, cc_Discharge, soc,discret, experimentalResults,projectpath)
            % Simulate the model with the given parameters
            simulatedResults = FitToCRateTest.simulateModel(params, p2dmodel, simrats, cc_Discharge, soc,discret);

            % Initialize error
            error = 0;

            % Compare simulated results with experimental results
            for i = 1:numel(simulatedResults)
                simResult = simulatedResults{i};
                expResult = experimentalResults{i};

                % Interpolate to get 20 equidistant points for comparison
                numPoints = 40;
                if isfield(simResult.StepResults{1}.Data, 'Capacity_Step') && isfield(expResult.StepResults{1}.Data, 'Capacity_Step')
                    stepCapacitySim = linspace(min(simResult.StepResults{1}.Data.Capacity_Step), max(simResult.StepResults{1}.Data.Capacity_Step), numPoints);
                    stepCapacityExp = linspace(min(expResult.StepResults{1}.Data.Capacity_Step), max(expResult.StepResults{1}.Data.Capacity_Step), numPoints);
                    error = error + 1/numPoints.*sum(((stepCapacitySim - stepCapacityExp)./stepCapacityExp(end)).^2);
                end

                if isfield(simResult.StepResults{1}.Data, 'Potential_NegativeElectrode') && isfield(expResult.StepResults{1}.Data, 'Potential_NegativeElectrode')
                    potentialNegSim = interp1(real(simResult.StepResults{1}.Data.Capacity_Step), real(simResult.StepResults{1}.Data.Potential_NegativeElectrode), stepCapacitySim);
                    potentialNegExp = interp1(expResult.StepResults{1}.Data.Capacity_Step, expResult.StepResults{1}.Data.Potential_NegativeElectrode, stepCapacityExp);
                    error = error +  1/numPoints.*sum(((potentialNegSim - potentialNegExp)./(potentialNegExp(end)-potentialNegExp(1))).^2);
                end

                if isfield(simResult.StepResults{1}.Data, 'Potential_PositiveElectrode') && isfield(expResult.StepResults{1}.Data, 'Potential_PositiveElectrode')
                    potentialPosSim = interp1(real(simResult.StepResults{1}.Data.Capacity_Step), real(simResult.StepResults{1}.Data.Potential_PositiveElectrode), stepCapacitySim);
                    potentialPosExp = interp1(expResult.StepResults{1}.Data.Capacity_Step, expResult.StepResults{1}.Data.Potential_PositiveElectrode, stepCapacityExp);
                    error = error +  1/numPoints.*sum(((potentialPosSim - potentialPosExp)./(potentialNegExp(end)-potentialNegExp(1))).^2);
                end
                
                figure(99)
                subplot(5,1,i)
                hold off
                plot(-stepCapacitySim,potentialNegSim,'r*')
                hold on
                plot(-stepCapacityExp,potentialNegExp,'bo')
                hFig2 = gcf;
                % Save the figure to a .fig file
                if i==numel(simulatedResults)
                figFilePath = fullfile(projectpath,'/04_results', sprintf('Figure_FitToCRate_OptPrgress_neg'));
                savefig(hFig2, figFilePath);
                end
                figure(98)
                subplot(5,1,i)
                hold off
                plot(-stepCapacitySim,potentialPosSim,'r*')
                hold on
                plot(-stepCapacityExp,potentialPosExp,'bo')
                hFig2 = gcf;
                % Save the figure to a .fig file
                if i==numel(simulatedResults)
                figFilePath = fullfile(projectpath,'/04_results', sprintf('Figure_FitToCRate_OptPrgress_pos'));
                savefig(hFig2, figFilePath);
                end
            end
        end
        
        function [TestResults] = simulateModel(params, p2dmodel, simrats, cc_Discharge, soc,discret)
            % Extract parameters for negative and positive electrodes
            beta_neg = params(1);
            sigma_neg = params(2);
            Ds_neg = params(3);
            beta_pos = params(4);
            sigma_pos = params(5);
            Ds_pos = params(6);

            % Update the P2D model with the provided parameters
            p2dmodel.NegativeElectrode.Parameters.beta = beta_neg;
            p2dmodel.NegativeElectrode.Parameters.sigma_s = sigma_neg;
            p2dmodel.NegativeElectrode.Parameters.p_Ds = 1*10^(-Ds_neg).*ones(1,2);
            p2dmodel.PositiveElectrode.Parameters.beta = beta_pos;
            p2dmodel.PositiveElectrode.Parameters.sigma_s = sigma_pos;
            p2dmodel.PositiveElectrode.Parameters.p_Ds = 1*10^(-Ds_pos).*ones(1,2);

            % Preallocate cell array for test results
            N = numel(simrats);
            TestResults = cell(1, N);

            % Run simulations for each C-rate
            parfor i = 1:numel(simrats)
                simID = simrats(i);
                plan = TestPlan('Name', 'Simple CC/CV Protocol', 'Description', 'CC/CV charge and discharge', ...
                    'Steps', {cc_Discharge(simID)});

                QRef = 0.0076;
                upperV = 4.25;
                lowerV = 3.0;
                model = p2dmodel.reInitializeGrid(discret(1,simID),discret(2,simID),discret(3,simID),discret(4,simID),discret(5,simID));
                batteryAdaptor = BatteryAdaptor(model, QRef, upperV, lowerV); % Wrap the model in the adaptor

                % Create a simulated tester
                tester = SimulatedTester(batteryAdaptor, plan);

                % Run the test
                tester.run('SOC', soc(simID));

                % Store test results
                TestResults{i} = tester.TestResult;
            end

            % Return the simulated test results
            %simulateModel = TestResults;
        end
    end
end

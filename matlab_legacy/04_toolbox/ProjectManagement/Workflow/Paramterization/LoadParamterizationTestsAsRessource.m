classdef LoadParamterizationTestsAsRessource 
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'Electrode', 'Type', 'string'),
            };
        end

        % Define feasible file types
        function fileTypes = getFeasibleFileTypes()
            fileTypes = {'ParameterizationDataMainFile','ParmeterizationTestplan'};
        end

        % Define execution logic
        function execute(step, project)
            fprintf('Executing PreProcessOCV step: %s\n', step.Name);
            fprintf('Using project: %s\n', project.Name);
            fprintf('Cooler name');

            pp_specs = step.Properties; 
            projectpath = project.FileBase; % Assuming FileBase is the path to the project
            inputfiles = step.InputFiles; % Define the path to raw data
            outputfiles = step.OutputFiles; % Define the path to raw data

            DataMainFileID = [];
            for iData=1:numel(inputfiles)
                if strcmp(inputfiles(iData).Type,'ParameterizationDataMainFile')
                    DataMainFileID(end+1)= iData;
                elseif strcmp(inputfiles(iData).Type,'ParmeterizationTestplan')
                    PlanID=iData;
                end
    
            end


                        step.Result = {};
            step.Result.Figures = {};
            close all



            % Use the folder path from inputfiles.ParameterizationDataMainFile
            paramTestPlanPath = fullfile(projectpath, inputfiles(PlanID).FolderPath, inputfiles(PlanID).Filename);
            testPlan = BaSyTecPLNTestPlan.importFromPLN(paramTestPlanPath);
            
            % Loop over all provided ParameterizationTestFolder paths
            for iFolder = 1:numel(DataMainFileID)
                paramTestMainFilePath = fullfile(projectpath, inputfiles(DataMainFileID(iFolder)).FolderPath, inputfiles(DataMainFileID(iFolder)).Filename);

                % Search for Kanal files
                EISFiles = dir(fullfile(projectpath,inputfiles(DataMainFileID(iFolder)).FolderPath, 'Kanal*.txt'));

                % Filter Kanal files to remove those containing 'ser02' or 'ser04' in the name
                EISFiles = EISFiles(~contains({EISFiles.name}, {'ser02', 'ser04'}));

                testResult = Dev_Basytec.loadExperimentalResult(paramTestMainFilePath);
                Dev_Basytec.resultSteplinkTestPlanToResult(testPlan, testResult);
                EISfilePaths = fullfile({EISFiles.folder}, {EISFiles.name});
                Dev_Basytec.AddEISData(EISfilePaths,testResult);

                BatteryLoggerPlot.plotVoltageAndCurrentVsTime(testResult)

                hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);
                
                
                % Store the file path in the Result.Figures cell array
                step.Result.Figures{end+1} = figFilePath;

                % EISDataInResults = testResult.StepResults{58};
                % ResultStepPlot.plotImpedance(EISDataInResults)
                
                % Extract all EIS steps using the new method
                [REFsteps,REF_IDs] = testResult.getStepsByCriteria(@(step) contains(step.TestStep.TickLabel , 'REF' ));
                [PULSsteps,PULS_IDs] = testResult.getStepsByCriteria(@(step) contains(step.TestStep.TickLabel , 'PULS' ));
                [EISSteps,EIS_IDs] = testResult.getStepsByCriteria(@(step) isa(step.TestStep, 'EISStep'));
                [CRATEsteps,CRATE_IDs] = testResult.getStepsByCriteria(@(step) contains(step.TestStep.TickLabel , 'CRATE' ));

                AllSTeps = testResult.StepResults;


                for i=1:numel(EIS_IDs)
                    for j=1:EIS_IDs(i)
                        if isfield(AllSTeps{EIS_IDs(i)-j}.Data,'Capacity')
                            Q_EIS(i)=AllSTeps{EIS_IDs(i)-j}.Data.Capacity(end);
                            break;
                        end
                    end
                    for k=1:numel(REF_IDs)
                        if REF_IDs(end+1-k) < EIS_IDs(i)
                            NextRef=numel(REF_IDs)+1-k;
                            Q_EIS_Ref(i)=REFsteps{NextRef}.Data.Capacity(end);
                            V_EIS_Ref(i)=REFsteps{NextRef}.Data.Voltage(end);
                            V_neg_EIS_Ref(i)=REFsteps{NextRef}.Data.Potential_NegativeElectrode(end);
                            V_pos_EIS_Ref(i)=REFsteps{NextRef}.Data.Potential_PositiveElectrode(end);
                            break;
                        end
                    end
                    EISSteps{i}.Metadata.Qmeas=Q_EIS(i);
                    EISSteps{i}.Metadata.Qref=Q_EIS_Ref(i);
                    EISSteps{i}.Metadata.Uref=V_EIS_Ref(i);
                    EISSteps{i}.Metadata.Uref_pos=V_pos_EIS_Ref(i);
                    EISSteps{i}.Metadata.Uref_neg=V_neg_EIS_Ref(i);
                end

                for i=1:numel(PULS_IDs)
                    for j=1:PULS_IDs(i)
                        if isfield(AllSTeps{PULS_IDs(i)-j}.Data,'Capacity')
                            Q_PULS(i)=AllSTeps{PULS_IDs(i)-j}.Data.Capacity(end);
                            break;
                        end
                    end
                    for k=1:numel(REF_IDs)
                        if REF_IDs(end+1-k) < PULS_IDs(i)
                            NextRef=numel(REF_IDs)+1-k;
                            Q_PULS_Ref(i)=REFsteps{NextRef}.Data.Capacity(end);
                            V_PULS_Ref(i)=REFsteps{NextRef}.Data.Voltage(end);
                            V_neg_PULS_Ref(i)=REFsteps{NextRef}.Data.Potential_NegativeElectrode(end);
                            V_pos_PULS_Ref(i)=REFsteps{NextRef}.Data.Potential_PositiveElectrode(end);
                           
                            break;
                        end
                    end
                    PULSsteps{i}.Metadata.Qmeas=Q_PULS(i);
                    PULSsteps{i}.Metadata.Qref=Q_PULS_Ref(i);
                    PULSsteps{i}.Metadata.Uref=V_PULS_Ref(i);
                    PULSsteps{i}.Metadata.Uref_pos=V_pos_PULS_Ref(i);
                    PULSsteps{i}.Metadata.Uref_neg=V_neg_PULS_Ref(i);
                end





          
                EISSteps25grad = testResult.getStepsByCriteria(@(step) isa(step.TestStep, 'EISStep') && contains( step.TestStep.TickLabel , 'TTwoFive' ));
                EISStepsTvariation40 = testResult.getStepsByCriteria(@(step) isa(step.TestStep, 'EISStep') && contains( step.TestStep.TickLabel , 'SOCFourZero' ));
                EISStepsTvariation60 = testResult.getStepsByCriteria(@(step) isa(step.TestStep, 'EISStep') && contains( step.TestStep.TickLabel , 'SOCSixZero' ));
                %EISSteps25grad(end)=[];
                for i = 1:numel(EISSteps25grad)
                    label25{i} = EISSteps25grad{i}.TestStep.TickLabel;
                end
                for i = 1:numel(EISStepsTvariation40)
                    label40{i} = EISStepsTvariation40{i}.TestStep.TickLabel;
                end
                for i = 1:numel(EISStepsTvariation60)
                    label60{i} = EISStepsTvariation60{i}.TestStep.TickLabel;
                end
                
                ResultStepPlot.CompareThreeElectrodeImpedance(EISSteps25grad, label25);
                hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);
step.Result.Figures{end+1} = figFilePath;

                ResultStepPlot.CompareThreeElectrodeImpedance(EISStepsTvariation40, label40);
                hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);
step.Result.Figures{end+1} = figFilePath;

                ResultStepPlot.CompareThreeElectrodeImpedance(EISStepsTvariation60, label60);
                hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);
step.Result.Figures{end+1} = figFilePath;
                
                exprimentalResult = {};
                exprimentalResult{1} = TestResult('Name','CRATE1','');
                exprimentalResult{1}.StepResults = {CRATEsteps{1}};
                exprimentalResult{2} = TestResult('Name','CRATE2','');
                exprimentalResult{2}.StepResults = {CRATEsteps{2}};
                exprimentalResult{3} = TestResult('Name','CRATE3','');
                exprimentalResult{3}.StepResults = {CRATEsteps{3}};
                exprimentalResult{4} = TestResult('Name','CRATE4','');
                exprimentalResult{4}.StepResults = {CRATEsteps{4}};
                exprimentalResult{5} = TestResult('Name','CRATE5','');
                exprimentalResult{5}.StepResults = {CRATEsteps{5}};

                winterCol = winter(4);
                autmnCol = autumn(3);

                BatteryLoggerPlot.plotThreeElectrodeVoltageAndCurrentVsCapacity(exprimentalResult, ...
    'Colors', {winterCol(1,:),autmnCol(2,:),winterCol(2,:), winterCol(3,:), winterCol(4,:)}, ...
    'LineTypes', {'-', '-', '-', '-', '-'});

                hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);
step.Result.Figures{end+1} = figFilePath;

                project.Resources{end+1}.Name=['EISData_',num2str(iFolder)];
                project.Resources{end}.Type='EISData';
                project.Resources{end}.Instance=EISSteps;

                project.Resources{end+1}.Name=['PULSData_',num2str(iFolder)];
                project.Resources{end}.Type='PULSData';
                project.Resources{end}.Instance=PULSsteps;

                project.Resources{end+1}.Name=['CRATEData_',num2str(iFolder)];
                project.Resources{end}.Type='CRATEData';
                project.Resources{end}.Instance=CRATEsteps;


            end
        end

    end
end

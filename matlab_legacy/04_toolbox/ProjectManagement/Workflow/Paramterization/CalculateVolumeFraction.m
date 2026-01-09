classdef CalculateVolumeFraction
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'Electrode', 'Type', 'string'),...
                struct('Name', 'OCVCellDiameter_mm', 'Type', 'double')
            };
        end

        % Define feasible file types
        function fileTypes = getFeasibleFileTypes()
            fileTypes = {'OCVInfoFile','Composition'};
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

            step.Result = {};
            step.Result.Figures = {};
            close all

            for iData=1:numel(inputfiles)
                if strcmp(inputfiles(iData).Type,'OCVInfoFile')
                    OCVInfoID= iData;
                elseif strcmp(inputfiles(iData).Type,'Composition')
                    CompositionID=iData;
                end
    
            end
            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
                p2dmodel = project.Resources{ires}.Instance;
            end
            end

            % filePath_prtocol = fullfile(projectpath,inputfiles(PtocolD).FolderPath, inputfiles(PtocolD).Filename);
            % TestPlan = BaSyTecPLNTestPlan.importFromPLN(filePath_prtocol);

            OCVInfoFilePath= fullfile(projectpath,inputfiles(OCVInfoID).FolderPath, inputfiles(OCVInfoID).Filename);
            electrode_probs = readtable(OCVInfoFilePath);
            CompositionFilePath= fullfile(projectpath,inputfiles(CompositionID).FolderPath, inputfiles(CompositionID).Filename);
            composition = readtable(CompositionFilePath);


d_in_mm = pp_specs.OCVCellDiameter_mm;
r=(d_in_mm/2)/1000; %%% I think that should be smaller ... this is from coin cell measurment
A = pi*(r^2);
F = 96485.3321;
electrode_capacity =  electrode_probs.Electrode_Capacity*3600; %in coloumb;
c_max = p2dmodel.(pp_specs.Electrode).Parameters.c_max;

capacity_per_m3 = c_max*F;
m3_active_material = electrode_capacity/capacity_per_m3;
L_AM = p2dmodel.(pp_specs.Electrode).Parameters.L_AM;
m3 = L_AM*A;
eps_am = m3_active_material/m3

V_active =0;
V_passive=0;
for i=1:size(composition,1)
if composition.Material_Type{i,1}=="active"
    V_active = V_active+composition.Material_Mass_Fraction(i,1)/composition.Material_Density(i,1);
else
    V_passive = V_passive+composition.Material_Mass_Fraction(i,1)/composition.Material_Density(i,1);
end
end

eps_pmPEReps_am= V_passive/V_active;
eps_pm = eps_am*eps_pmPEReps_am


            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
% Store the file path in the Result.Figures cell array
project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.eps_AM = eps_am;
project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.eps_PM = eps_pm;

            end
            end



      
        end

    end
end

classdef SetMeanThickness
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
            fileTypes = {'ThicknessTable'};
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
                if strcmp(inputfiles(iData).Type,'ThicknessTable')
                    ThicknessTableID= iData;
                end
            end


            LtableFilePath= fullfile(projectpath,inputfiles(ThicknessTableID).FolderPath, inputfiles(ThicknessTableID).Filename);
            L  = readtable(LtableFilePath);


            L_AM=mean(L{:,1});


            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
            project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.L_AM = L_AM;
            project.Resources{ires}.Instance.reInitializeGrid(project.Resources{ires}.Instance.gridProperties.N_x_neg,...
                project.Resources{ires}.Instance.gridProperties.N_x_pos,...
                project.Resources{ires}.Instance.gridProperties.N_x_sep,...
                project.Resources{ires}.Instance.gridProperties.N_r_neg,...
                project.Resources{ires}.Instance.gridProperties.N_x_pos)
            end
            end
      
      
        end

    end
end

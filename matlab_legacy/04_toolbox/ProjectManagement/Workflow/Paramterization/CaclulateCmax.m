classdef CaclulateCmax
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
            fileTypes = {'CompositionTable'};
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
                if strcmp(inputfiles(iData).Type,'CompositionTable')
                    CompositionTableID= iData;
                end
            end


            input_filename=fullfile(projectpath,inputfiles(CompositionTableID).FolderPath, inputfiles(CompositionTableID).Filename);
            composition = readtable(input_filename);

            k=1;
            for i=1:size(composition,1)
            if composition.Material_Type{i,1}=="active"
                if composition.LiFilled(i,1)==1
                     cmax(k) = composition.Material_Density(i,1)/composition.Molar_mass_with_Li(i,1);
                     
                else
                     cmax(k) = composition.Material_Density(i,1)/composition.Molar_mass_without_Li(i,1);
                end
                IDs(k)=i;
                fraction(k) = composition.Material_Mass_Fraction(i,1);
                k=k+1;
                
            end
            end

            fractionsum = sum(fraction);
            fraction_active = fraction./fractionsum;
            volume_fraction_perkg = fraction_active./(composition.Material_Density(IDs,1)');
            volume_fraction_perkg_sum = sum(volume_fraction_perkg);
            volume_fraction = volume_fraction_perkg./volume_fraction_perkg_sum;
            cmax_lumped = sum(cmax.*volume_fraction)


          

            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
            project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.c_max =cmax_lumped;
            end
            end

      
      
        end

    end
end

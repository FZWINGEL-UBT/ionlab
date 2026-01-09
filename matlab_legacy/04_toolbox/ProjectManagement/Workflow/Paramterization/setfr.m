classdef setfr
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'Electrode', 'Type', 'string'),
                struct('Name', 'SurfaceRoughness', 'Type', 'double'),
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
            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
            project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.f_r = pp_specs.SurfaceRoughness;
            end
            end
      
      
        end

    end
end

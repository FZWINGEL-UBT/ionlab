classdef ResourceRegistry
    properties
        Resources % List of possible resources with constructor metadata and generation functions
    end

    methods
        % Constructor
        function obj = ResourceRegistry()
            obj.Resources = { ...
                struct('Name', 'P2DBatteryModel', 'Type', 'P2DBatteryModel', 'Constructor', @obj.ConstructP2DBatteryModel)...
                            };
        end

        % Add a new resource to the registry
        function addResource(obj, name, type, constructor, defaultConfig, generateFunction)
            obj.Resources{end + 1} = struct('Name', name, 'Type', type, 'Constructor', constructor, 'DefaultConfig', defaultConfig, 'GenerateFunction', generateFunction);
        end

        % Retrieve all resources
        function resources = getResources(obj)
            resources = obj.Resources;
        end

        % Retrieve resource names
        function names = getResourceNames(obj)
            names = cellfun(@(res) res.Name, obj.Resources, 'UniformOutput', false);
        end

        % Create an instance of a resource using the specified constructor
        function resourceStruct = createResource(obj, name, varargin)
            resource = [];
            for i = 1:numel(obj.Resources)
                if isfield(obj.Resources{i}, 'Name') && strcmp(obj.Resources{i}.Name, name)
                    resource = obj.Resources{i};
                    break;
                end
            end
            if isempty(resource)
                error('Resource not found in registry.');
            end
            constructorFunc = resource.Constructor;
            instance = constructorFunc(varargin{:});
            resourceStruct = struct('Name', resource.Name, 'Type', resource.Type, 'Instance', instance);
        end

        % Resource-specific generation functions
        function resource = ConstructP2DBatteryModel(obj)
            sys_json = fileread(fullfile('06_parameters', 'system', 'P2DBatteryModel', 'PAT.json'));
            systemParams = jsondecode(sys_json);
        
            anode_json = fileread(fullfile('06_parameters', 'component', 'P2DElectrodeComponent', 'anode.json'));
            cathode_json = fileread(fullfile('06_parameters', 'component', 'P2DElectrodeComponent', 'cathode.json'));
            separator_json = fileread(fullfile('06_parameters', 'component', 'P2DSeparatorComponent', 'separator.json'));
            electrolyte_json = fileread(fullfile('06_parameters', 'component', 'P2DElectrolyteComponent', 'electrolyte.json'));
        
            anode = jsondecode(anode_json);
            cathode = jsondecode(cathode_json);
            separator = jsondecode(separator_json);
            electrolyte = jsondecode(electrolyte_json);
        
            config = struct();
            config.SystemParameters = systemParams;
            config.Components = struct();
            config.Components.NegativeElectrode = anode;
            config.Components.PositiveElectrode = cathode;
            config.Components.Separator = separator;
            config.Components.Electrolyte = electrolyte;
        
            resource = P2DBatteryModel(config);
        end
    end
end



classdef TestPlan < handle
    % TestPlan: Top-level protocol container for test steps/loops
    properties
        Name        % Name of the protocol
        Description % Description or metadata
        Steps       % Cell array of TestStep objects (can include LoopStep, CCStep, etc.)
        Variables   % Struct to hold variable values
    end
    methods
        function obj = TestPlan(varargin)
            % Parse name-value pairs
            obj.Name = '';
            obj.Description = '';
            obj.Steps = {};
            for k = 1:2:length(varargin)
                if isprop(obj, varargin{k})
                    obj.(varargin{k}) = varargin{k+1};
                end
            end
            % Ensure T_amb variable is always defined
            if ~isfield(obj.Variables, 'T_amb')
                obj.Variables.T_amb = 298.15; % Default ambient temperature in Kelvin
            end
            % Ensure As_step and Ws_step variables are always defined
            if ~isfield(obj.Variables, 'As_step')
                obj.Variables.As_step = [];
            end
            if ~isfield(obj.Variables, 'Ws_step')
                obj.Variables.Ws_step = [];
            end
        end
        function disp(obj)
            fprintf('TestPlan: %s\n', obj.Name);
            fprintf('Description: %s\n', obj.Description);
            fprintf('Number of Steps: %d\n', numel(obj.Steps));
            for i = 1:numel(obj.Steps)
                fprintf('  Step %d: %s\n', i, obj.Steps{i}.Name);
            end
        end
        function allParams = getAllExecutionParams(obj, ecsys)
            % Collect execution params for all steps
            allParams = cell(1, numel(obj.Steps));
            for i = 1:numel(obj.Steps)
                allParams{i} = obj.Steps{i}.getExecutionParams(ecsys);
            end
        end
    end
end

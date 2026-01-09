classdef (Abstract) TestStep
    % Abstract base class for a protocol step (composite pattern)
    properties
        Name           % Step name or label
        EndCriteria    % Cell array or struct of end criteria
        LogConfig      % LogConfig object specifying what/how to log
        TickLabel = '' % String for variable name, default is empty
        Metadata = struct() % Metadata for the step
    end
    methods
        function obj = TestStep(varargin)
            % Parse name-value pairs for properties
            p = inputParser;
            addParameter(p, 'Name', '', @ischar);
            addParameter(p, 'EndCriteria', {}, @(x) iscell(x) || isstruct(x));
            addParameter(p, 'LogConfig', []);
            addParameter(p, 'FixedStepNumber', []);
            addParameter(p, 'TickLabel', '', @ischar); % Add TickLabel parameter
            parse(p, varargin{:});
            obj.Name = p.Results.Name;
            obj.EndCriteria = p.Results.EndCriteria;
            obj.TickLabel = p.Results.TickLabel; % Set TickLabel property
            % LogConfig construction logic (only FixedStepNumberLogger supported)
            if ischar(p.Results.LogConfig)
                switch lower(p.Results.LogConfig)
                    case 'fixedstepnumberlogger'
                        if ~isempty(p.Results.FixedStepNumber)
                            obj.LogConfig = FixedStepNumberLogger(p.Results.FixedStepNumber);
                        else
                            obj.LogConfig = FixedStepNumberLogger(10);
                        end
                    otherwise
                        error('TestStep:UnknownLogConfig', 'Unknown LogConfig type. Only FixedStepNumberLogger is supported.');
                end
            elseif isa(p.Results.LogConfig, 'LogConfig')
                obj.LogConfig = p.Results.LogConfig;
            elseif isempty(p.Results.LogConfig)
                if ~isempty(p.Results.FixedStepNumber)
                    obj.LogConfig = FixedStepNumberLogger(p.Results.FixedStepNumber);
                else
                    obj.LogConfig = FixedStepNumberLogger(100); % Default logger
                end
            else
                error('TestStep:InvalidLogConfig', 'LogConfig must be a LogConfig object or string.');
            end
        end
    end
    methods (Abstract)
        t = getType(obj)   % Return step type as string
        params = getExecutionParams(obj, ecsys) % Return struct of execution parameters
    end
end

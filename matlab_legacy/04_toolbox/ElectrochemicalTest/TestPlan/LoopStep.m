classdef LoopStep < TestStep
    % LoopStep: composite, contains other TestStep objects
    properties
        Steps      % Cell array of TestStep objects
        NumCycles  % Number of repetitions
    end
    methods
        function obj = LoopStep(varargin)
            % Parse name-value pairs
            for k = 1:2:length(varargin)
                if isprop(obj, varargin{k})
                    obj.(varargin{k}) = varargin{k+1};
                end
            end
        end
        function t = getType(obj)
            t = 'Loop';
        end
        function params = getExecutionParams(obj, ecsys)
            % Return struct of execution parameters for LoopStep
            params.Type = 'Loop';
            params.NumCycles = obj.NumCycles;
            params.Steps = obj.Steps;
            params.EndCriteria = obj.EndCriteria;
            params.LogConfig = obj.LogConfig;
        end
    end
end

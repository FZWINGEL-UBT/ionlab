classdef CalculationStep < TestStep
    % A TestStep subclass for performing calculations on TestPlan variables
    properties
        VariableName % Name of the variable in TestPlan to modify
        Calculation % Function handle for the calculation
    end

    methods
        function obj = CalculationStep(varargin)
            % Parse name-value pairs for properties
            teststep_fields = {'Name','EndCriteria','LogConfig','FixedStepNumber'};
            teststep_args = {};
            calculationstep_args = {};
            for k = 1:2:length(varargin)
                if any(strcmpi(varargin{k}, teststep_fields))
                    teststep_args = [teststep_args varargin(k:k+1)];
                else
                    calculationstep_args = [calculationstep_args varargin(k:k+1)];
                end
            end

            % Call the superclass constructor
            obj@TestStep(teststep_args{:});

            % Parse CalculationStep-specific arguments
            p = inputParser;
            addParameter(p, 'VariableName', '', @ischar);
            addParameter(p, 'Calculation', [], @(x) isa(x, 'function_handle'));
            parse(p, calculationstep_args{:});

            % Assign properties
            obj.VariableName = p.Results.VariableName;
            obj.Calculation = p.Results.Calculation;
        end

        function execute(obj, testPlan,ecsys)
            % Perform the calculation on the specified variable in TestPlan.Variables
            if isfield(testPlan.Variables, obj.VariableName) && isa(obj.Calculation, 'function_handle')
                % Pass the entire TestPlan.Variables to the calculation function
                testPlan.Variables.(obj.VariableName) = obj.Calculation(ecsys,testPlan.Variables);
            else
                error('Invalid variable name or calculation function.');
            end
        end

        function params = getExecutionParams(obj, ecsys)
            % Return struct of execution parameters
            params = struct('VariableName', obj.VariableName, 'Calculation', func2str(obj.Calculation));
        end

        function t = getType(obj)
            % Return step type as string
            t = 'CalculationStep';
        end
    end
end

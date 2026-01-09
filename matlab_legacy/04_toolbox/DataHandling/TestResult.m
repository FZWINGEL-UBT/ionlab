classdef TestResult < handle
    properties
        TestPlan % Associated TestPlan object
        StepResults % Cell array of TestResultStep objects
        Name % Name of the TestResult
        Metadata % Struct to store additional metadata
        Tester % Tester used for the test (e.g., IonLab SimulatedTester for simulations)
        SystemAdaptor % Object of the BatteryAdaptor
    end

    methods
        % Constructor
        function obj = TestResult(name, metadata, tester, testPlan, systemAdaptor)
            if nargin < 4 || isempty(testPlan)
                testPlan = []; % Default to empty if not provided
            elseif ~isa(testPlan, 'TestPlan')
                error('TestPlan must be a TestPlan object or empty.');
            end

            if nargin < 5 || isempty(systemAdaptor)
                systemAdaptor = []; % Default to empty if not provided
            end

            obj.TestPlan = testPlan; % Assign TestPlan
            obj.StepResults = {}; % Initialize as empty
            obj.Name = name; % Assign name
            obj.Metadata = metadata; % Assign metadata
            obj.Tester = tester; % Assign tester
            obj.SystemAdaptor = systemAdaptor; % Assign SystemAdaptor
        end

        % Add a TestResultStep
        function addStepResult(obj, stepResult)
            if ~isa(stepResult, 'TestResultStep')
                error('Input must be a TestResultStep object.');
            end
            obj.StepResults{end+1} = stepResult;
        end

        % Get results for a specific step
        function stepResult = getStepResult(obj, stepName)
            for i = 1:numel(obj.StepResults)
                if strcmp(obj.StepResults{i}.StepName, stepName)
                    stepResult = obj.StepResults{i};
                    return;
                end
            end
            error('Step result for "%s" not found.', stepName);
        end

        % Generate a cell array with steps based on a criteria
        function [stepCell,IDs] = getStepsByCriteria(obj, criteriaFunc)
            % Initialize an empty cell array
            stepCell = {};
            IDs =[];

            % Iterate through all StepResults
            for i = 1:numel(obj.StepResults)
                stepResult = obj.StepResults{i};

                % Check if the step meets the criteria
                if  ~isempty(stepResult.TestStep)
                    if criteriaFunc(stepResult)
                        stepCell{end+1} = stepResult;
                        IDs(end+1) = i;
                    end
                end
            end
        end
    end
end

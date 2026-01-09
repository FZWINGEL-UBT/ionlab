classdef TestResultStep < handle
    properties
        StepName % Name of the test step (e.g., CC, CV)
        Data % Table to store step-specific results
        TestStep % Direct link to the corresponding TestStep
        Metadata = struct(); % Metadata for the step result
    end

    methods
        % Constructor
        function obj = TestResultStep(stepName, data, testStep)
            obj.StepName = stepName;
            if nargin < 2 || isempty(data)
                obj.Data = table(); % Initialize as empty table if no data provided
            else
                obj.Data = data;
            end
            if nargin < 3 || isempty(testStep)
                testStep = []; % Default to empty if not provided
            elseif ~isa(testStep, 'TestStep')
                error('TestStep must be a TestStep object or empty.');
            end
            obj.TestStep = testStep; % Assign TestStep
        end

        % Add data to the step result
        function addData(obj, newData)
            if ~istable(newData)
                error('Input must be a table.');
            end
            obj.Data = [obj.Data; newData]; % Append new data
        end

        % Method to update TestStep link
        function setTestStep(obj, testStep)
            if ~isa(testStep, 'TestStep')
                error('TestStep must be a TestStep object.');
            end
            obj.TestStep = testStep;
        end
    end
end

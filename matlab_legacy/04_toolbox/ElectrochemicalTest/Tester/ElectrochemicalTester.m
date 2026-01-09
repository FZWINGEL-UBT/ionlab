classdef (Abstract) ElectrochemicalTester < handle
    % Abstract base class for an electrochemical test executor
    %
    % The 'SystemAdaptor' property and constructor argument must be an ElectrochemicalSystemAdaptor,
    % not a raw model. The adaptor standardizes the interface for measurement and control.
    properties
        SystemAdaptor      % ElectrochemicalSystemAdaptor (not a raw model)
        TestPlan          % TestPlan object
        TestResult        % Stores the TestResult object
    end
    methods (Abstract)
        run(obj)
        % Execute the test plan on the system
    end
    methods
        function obj = ElectrochemicalTester(systemAdaptor, testPlan)
            % systemAdaptor: must be an ElectrochemicalSystemAdaptor (not a raw model)
            if nargin > 0
                obj.SystemAdaptor = systemAdaptor;
            end
            if nargin > 1
                obj.TestPlan = testPlan;
            end
            % Initialize TestResult
            if ~isempty(obj.TestPlan) && ~isempty(obj.SystemAdaptor)
                obj.TestResult = TestResult(obj.TestPlan.Name, struct(), obj, obj.TestPlan, obj.SystemAdaptor);
            else
                obj.TestResult = []; % Default to empty if dependencies are missing
            end
        end
    end
end

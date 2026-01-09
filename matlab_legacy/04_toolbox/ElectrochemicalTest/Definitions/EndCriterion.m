classdef (Abstract) EndCriterion
    % Abstract base class for an end criterion in an electrochemical test
    properties (Abstract)
        Type   % String identifier for the criterion type (e.g., 'Voltage', 'Time')
        Action
    end
    methods (Abstract)
        tf = isMet(obj, data)
        % Returns true if the criterion is met, given the current test data
    end
end

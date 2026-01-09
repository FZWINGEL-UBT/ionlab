classdef (Abstract) ElectrochemicalSystemAdaptor
    % Adaptor: Wraps a model and exposes tester-facing interface
    properties (Abstract)
        Model   % Underlying model object
    end
    methods (Abstract)
        U = measureVoltage(obj, x, u)
        % Return terminal voltage for given state x and input u (current or voltage)
        I = measureCurrent(obj, x, u)
        % Return terminal current for given state x and input u (current or voltage)
    end
    methods
        function obj = ElectrochemicalSystemAdaptor(model)
            if nargin > 0
                obj.Model = model;
            end
        end
    end
end

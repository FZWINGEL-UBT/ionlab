classdef (Abstract) DynamicModelBase < ModelBase
    % DynamicModelBase: Base class for models with states and ODEs
    % Inherits from ModelBase and adds state and ODE interface
    properties (Abstract)
        State   % State vector or struct
    end
    methods (Abstract)
        x0 = getInitialState(obj)
        dx = dxdt(obj, t, x, u)
        y = measure(obj, x, u)
    end
end

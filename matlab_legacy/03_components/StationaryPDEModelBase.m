classdef (Abstract) StationaryPDEModelBase < ModelBase
    % StationaryPDEModelBase: Base class for models with stationary PDEs or algebraic equations
    % Inherits from ModelBase and adds interface for stationary equations
    properties (Abstract)
        PDEs % struct or containers.Map of PDEWithAssembler objects, one per PDE in the component
    end
    methods (Abstract)
        % Abstract methods to be implemented by subclasses
        y = measure(obj, x, u)
    end
end

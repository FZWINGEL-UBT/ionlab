classdef (Abstract) ModelBase < handle
    % ModelBase: Most general base class for all models (algebraic or dynamic)
    % Requires a parameter set, variable set, and physical constants
    properties (Abstract)
        Parameters   % Struct or object containing model parameters
        Variables    % Struct or object containing model variables (states, algebraic, etc.)
        PhysicalConstants % Struct or object containing physical constants (e.g., F, R, T)
    end
end

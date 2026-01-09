classdef DiscretizedResistorModel < BatteryModelBase
    % DiscretizedResistorModel: System-level model using DiscretizedResistorComponent
    %
    % Note:
    % The DiscretizedResistorComponent is always initialized with Dirichlet boundary conditions (phi_left, phi_right).
    % These are required for constructing the grid and metadata, and for use in the default stationary equation.
    % However, when using the system model (DiscretizedResistorModel), the actual boundary conditions may be
    % redefined at runtime depending on the simulation mode:
    %   - For voltage-controlled mode, the provided phi_left and phi_right are used directly.
    %   - For current-controlled mode, the model applies a Dirichlet BC at one end and a Neumann (current) BC at the other,
    %     overriding the initial Dirichlet BCs for the purpose of solving the system.
    % This approach allows the component to be flexible and reusable, but users should be aware that the
    % runtime boundary conditions may differ from those set at initialization.
    properties
        Component % Instance of DiscretizedResistorComponent
    end
    properties (Dependent)
        Parameters
        Variables
        PhysicalConstants
    end
    methods
        function val = get.Parameters(obj)
            if isprop(obj.Component, 'Parameters')
                val = obj.Component.Parameters;
            else
                val = [];
            end
        end
        function val = get.Variables(obj)
            if isprop(obj.Component, 'Variables')
                val = obj.Component.Variables;
            else
                val = [];
            end
        end
        function val = get.PhysicalConstants(obj)
            if isprop(obj.Component, 'PhysicalConstants')
                val = obj.Component.PhysicalConstants;
            else
                val = [];
            end
        end
        function obj = DiscretizedResistorModel(params,grid)
            if nargin > 0
                obj.Component = DiscretizedResistorComponent(params, grid);
            end
        end
        function U = measureVoltage(obj, ~, I)
           U = obj.Component.measureVoltage(I);
        end
        function I = measureCurrent(obj, ~, U)
           I = obj.Component.measureCurrent(U);
        end
        function y = measure(obj, ~, u)
            % Returns measured voltage and current as a struct
            y.Voltage = obj.measureVoltage([], u);
            y.Current = obj.measureCurrent([], u);
        end
        function dx = dxdt(~, ~, ~, ~, ~)
            % Stationary model: no dynamics
            dx = [];
        end
        function x0 = getInitialState(~)
            % Stationary model: no state
            x0 = [];
        end
    end
end

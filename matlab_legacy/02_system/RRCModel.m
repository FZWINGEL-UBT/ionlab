classdef RRCModel < DynamicBatteryModelBase
    % RRCModel: Battery model wrapper for RRCModelComponent, compatible with BatteryAdaptor
    properties
        Component % Instance of RRCModelComponent
    end
    properties (Dependent)
        Parameters
        State
        Variables
        PhysicalConstants
        IntialValues
    end
    methods
        function [Re, Im] = measureImpedance(obj, freqs)
            % Analytical impedance for RRC circuit
            p = obj.Parameters;
            R0 = p.R0;
            R1 = p.R1;
            C1 = p.C1;
            omega = 2*pi*freqs;
            Zrc = R1 ./ (1 + 1i*omega*R1*C1);
            Z = R0 + Zrc;
            Re = real(Z);
            Im = imag(Z);
        end
        function val = get.Parameters(obj)
            val = obj.Component.Parameters;
        end
        function val = get.State(obj)
            val = obj.Component.State;
        end
        function val = get.Variables(obj)
            % Return Variables from component if defined, otherwise empty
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
        function obj = RRCModel(params, x0)
            if nargin > 0
                obj.Component = RRCModelComponent(params, x0);
            end
        end
        function x0 = getInitialState(obj)
            x0 = obj.Component.getInitialState();
        end
        function x0 = getInitialStateBasedonSOC(obj,SOC)
            x0 = obj.Component.getInitialState();
        end
        function dx = dxdt(obj, t, x, u, mode)
            % System-level mode logic: delegate to components dual dxdt interface
            if ~isfield(u, 'T_amb')
                error('RRCModel:dxdt', 'Ambient temperature (T_amb) must be provided in u.');
            end
            if nargin < 5 || strcmpi(mode, 'Current')
                dx = obj.Component.dxdtCurrent(t, x, u.Value, u.T_amb);
            elseif strcmpi(mode, 'Voltage')
                dx = obj.Component.dxdtVoltage(t, x, u.Value, u.T_amb);
            else
                error('RRCModel:dxdt', 'Unknown mode. Use ''Current'' or ''Voltage''.');
            end
        end
        function U = measureVoltage(obj, x, I, T_amb)
            if nargin < 4
                error('RRCModel:measureVoltage', 'Ambient temperature (T_amb) must be provided.');
            end
            U = obj.Component.measureVoltage(x, I, T_amb);
        end
        function I = measureCurrent(obj, x, U, T_amb)
            if nargin < 4
                error('RRCModel:measureCurrent', 'Ambient temperature (T_amb) must be provided.');
            end
            I = obj.Component.measureCurrent(x, U, T_amb);
        end
        function U = measureVoltageWithVoltage(obj,x, u, T_amb)
            U=u;
        end
        function y = measure(obj, x, u)
            % Returns measured voltage and current as a struct
            y.Voltage = obj.measureVoltage(x, u);
            y.Current = obj.measureCurrent(x, u);
        end
    end
end

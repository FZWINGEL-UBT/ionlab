classdef SeriesRRCModel < DynamicBatteryModelBase
    % SeriesRRCModel: System-level model of two RRC cells in series
    properties
        Component1 % First RRCModelComponent (Cell 1)
        Component2 % Second RRCModelComponent (Cell 2)
    end
    properties (Dependent)
        Parameters
        State
        Variables
        PhysicalConstants
    end
    methods
        function obj = SeriesRRCModel(params1, x01, params2, x02)
            if nargin > 0
                obj.Component1 = RRCModelComponent(params1, x01);
                obj.Component2 = RRCModelComponent(params2, x02);
            end
        end
        function val = get.Parameters(obj)
            val.Component1 = obj.Component1.Parameters;
            val.Component2 = obj.Component2.Parameters;
        end
        function val = get.State(obj)
            val = [obj.Component1.State; obj.Component2.State];
        end
        function val = get.Variables(obj)
            val.Component1 = obj.Component1.Variables;
            val.Component2 = obj.Component2.Variables;
        end
        function val = get.PhysicalConstants(obj)
            val.Component1 = obj.Component1.PhysicalConstants;
            val.Component2 = obj.Component2.PhysicalConstants;
        end
        function x0 = getInitialState(obj)
            x0 = [obj.Component1.getInitialState(); obj.Component2.getInitialState()];
        end
        function dx = dxdt(obj, t, x, u, mode)
            % x = [x1; x2], u = current or voltage (series connection)
            n1 = numel(obj.Component1.State);
            x1 = x(1:n1);
            x2 = x(n1+1:end);
            if nargin < 5 || strcmpi(mode, 'Current')
                I = u;
                dx1 = obj.Component1.dxdtCurrent(t, x1, I);
                dx2 = obj.Component2.dxdtCurrent(t, x2, I);
            elseif strcmpi(mode, 'Voltage')
                U = u;
                % Series: U = U1 + U2, need to solve for I
                % Use a simple nonlinear solver (fzero) to find I such that U1(I) + U2(I) = U
                fun = @(I) obj.Component1.measureVoltage(x1, I) + obj.Component2.measureVoltage(x2, I) - U;
                I0 = 0; % Initial guess
                I = fzero(fun, I0);
                dx1 = obj.Component1.dxdtCurrent(t, x1, I);
                dx2 = obj.Component2.dxdtCurrent(t, x2, I);
            else
                error('SeriesRRCModel:dxdt', 'Unknown mode. Use ''Current'' or ''Voltage''.')
            end
            dx = [dx1; dx2];
        end
        function U = measureVoltage(obj, x, I)
            n1 = numel(obj.Component1.State);
            x1 = x(1:n1);
            x2 = x(n1+1:end);
            U = obj.Component1.measureVoltage(x1, I) + obj.Component2.measureVoltage(x2, I);
        end
        function I = measureCurrent(obj, x, U)
            n1 = numel(obj.Component1.State);
            x1 = x(1:n1);
            x2 = x(n1+1:end);
            fun = @(I) obj.Component1.measureVoltage(x1, I) + obj.Component2.measureVoltage(x2, I) - U;
            I0 = 0;
            I = fzero(fun, I0);
        end
        function y = measure(obj, x, u)
            % Returns measured voltage and current as a struct
            y.Voltage = obj.measureVoltage(x, u);
            y.Current = obj.measureCurrent(x, u);
        end
    end
end

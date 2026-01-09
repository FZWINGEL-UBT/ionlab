classdef RRCModelComponent < DynamicModelBase
    % RRCModelComponent: Core R-RC battery equivalent circuit (no battery interface)
    %   V = OCV(SOC) + I*R0 + V_RC
    %   dV_RC/dt = -V_RC/(R1*C1) + I/C1
    %   dSOC/dt = I/Qref/3600
    properties
        Parameters % Struct with fields: R0, R1, C1, OCV (function handle or value), Qref (Ah)
        State      % State vector: [SOC; V_RC]
        Equations  % Struct or cell array of Equation objects
    end
    properties (Dependent)
        Variables
        PhysicalConstants
    end
    methods
        function obj = RRCModelComponent(params, x0)
            if nargin > 0
                obj.Parameters = params;
                obj.State = x0; % x0 = [SOC0; V_RC0]
                % Use EquationLibrary for ODEs and terminal voltage
                obj.Equations.socODE = EquationLibrary.socODE();
                obj.Equations.rcODE = EquationLibrary.rcCircuitODE();
                obj.Equations.rrcTerminalVoltage = EquationLibrary.rrcTerminalVoltage();
                obj.Equations.currentFromDeltaU = EquationLibrary.currentFromDeltaU();
            end
        end
        function x0 = getInitialState(obj)
            x0 = obj.State;
        end
        function dx = dxdtCurrent(obj, t, x, I, T_amb)
            % ODEs for current input (standard mode)
            if nargin < 5
                error('RRCModelComponent:dxdtCurrent', 'Ambient temperature (T_amb) must be provided.');
            end
            eqs = obj.Equations;
            SOC = x(1);
            V_RC = x(2);
            Q = obj.Parameters.Qref;
            R1 = obj.Parameters.R1;
            C1 = obj.Parameters.C1;
            dx1 = eqs.socODE.Expression(I, Q); % dSOC/dt
            dx2 = eqs.rcODE.Expression(R1, C1, V_RC, I); % dV_RC/dt
            dx = [dx1; dx2];
        end
        function dx = dxdtVoltage(obj, t, x, U, T_amb)
            % ODEs for voltage input (voltage-controlled mode)
            if nargin < 5
                error('RRCModelComponent:dxdtVoltage', 'Ambient temperature (T_amb) must be provided.');
            end
            eqs = obj.Equations;
            SOC = x(1);
            V_RC = x(2);
            Q = obj.Parameters.Qref;
            R0 = obj.Parameters.R0;
            R1 = obj.Parameters.R1;
            C1 = obj.Parameters.C1;
            OCV = obj.Parameters.OCV;
            if isa(OCV, 'function_handle')
                ocv_val = OCV(SOC);
            else
                ocv_val = OCV;
            end
            I = eqs.currentFromDeltaU.Expression(U, ocv_val + V_RC, R0);
            dx1 = eqs.socODE.Expression(I, Q); % dSOC/dt
            dx2 = eqs.rcODE.Expression(R1, C1, V_RC, I); % dV_RC/dt
            dx = [dx1; dx2];
        end
        function dx = dxdt(obj, t, x, u)
            % Default ODE interface: current-controlled
            dx = obj.dxdtCurrent(t, x, u);
        end
        function U = measureVoltage(obj, x, I, T_amb)
            % Only accepts numeric current input
            if nargin < 4
                error('RRCModelComponent:measureVoltage', 'Ambient temperature (T_amb) must be provided.');
            end
            R0 = obj.Parameters.R0;
            OCV = obj.Parameters.OCV;
            V_RC = x(2);
            SOC = x(1);
            if isa(OCV, 'function_handle')
                ocv_val = OCV(SOC);
            else
                ocv_val = OCV;
            end
            U = obj.Equations.rrcTerminalVoltage.Expression(ocv_val, R0, I, V_RC);
        end
        function I = measureCurrent(obj, x, U, T_amb)
            % Only accepts numeric voltage input
            if nargin < 4
                error('RRCModelComponent:measureCurrent', 'Ambient temperature (T_amb) must be provided.');
            end
            R0 = obj.Parameters.R0;
            OCV = obj.Parameters.OCV;
            V_RC = x(2);
            SOC = x(1);
            if isa(OCV, 'function_handle')
                ocv_val = OCV(SOC);
            else
                ocv_val = OCV;
            end
            I = obj.Equations.currentFromDeltaU.Expression(U, ocv_val + V_RC, R0);
        end
        function y = measure(obj, x, u)
            % Returns measured voltage and current as a struct
            y.Voltage = obj.measureVoltage(x, u);
            y.Current = obj.measureCurrent(x, u);
        end
        function val = get.Variables(obj)
            val = obj.State;
        end
        function val = get.PhysicalConstants(obj)
            val = [];
        end
        % No measure method; measurement should be handled at the system level
    end
end

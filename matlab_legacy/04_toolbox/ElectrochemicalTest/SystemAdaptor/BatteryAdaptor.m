classdef BatteryAdaptor < ElectrochemicalSystemAdaptor
    % Adaptor for a battery model without a reference electrode
    properties
        Model   % Underlying BatteryModel object
        Qref
        UpperVoltageCutoff
        LowerVoltageCutoff
        % Add more tester-facing properties as needed
    end
    methods
        function [Re, Im] = measureImpedance(obj, freqs)
            % Delegate impedance measurement to underlying model if available
            if ismethod(obj.Model, 'measureImpedance') 
                
                try
                    [Re, Im] = obj.Model.measureImpedance(freqs);
                catch
                    warning('measureImpedance did not return expected outputs. Using default values.');
                       Re = zeros(size(freqs));
                       Im = zeros(size(freqs));
                end

            else
                error('BatteryAdaptor:NoImpedanceMethod', 'Underlying model does not support measureImpedance.');
            end
        end
        function obj = BatteryAdaptor(model, Qref, upperV, lowerV)
            obj@ElectrochemicalSystemAdaptor(model);
            obj.Qref = Qref;
            obj.UpperVoltageCutoff = upperV;
            obj.LowerVoltageCutoff = lowerV;
        end
        function U = measureVoltage(obj, x, u)
            % Ensure u includes T_amb
            if ~isfield(u, 'T_amb')
                u.T_amb = 298.15; % Default ambient temperature in Kelvin
            end

            % u: struct with fields 'Mode' ('Current' or 'Voltage'), 'Value'
            if isstruct(u) && isfield(u, 'Mode') && strcmpi(u.Mode, 'Current')
                I = u.Value;
                U = obj.Model.measureVoltage(x, I, u.T_amb);

                % Check if the model returns multiple voltages (three-electrode system)
                if isstruct(U) && isfield(U, 'Potential_NegativeElectrode') && isfield(U, 'Potential_PositiveElectrode')
                    U = struct('Voltage', U.Voltage, 'Potential_NegativeElectrode', U.Potential_NegativeElectrode, 'Potential_PositiveElectrode', U.Potential_PositiveElectrode);
                else
                    U = struct('Voltage', U);
                end

            elseif isstruct(u) && isfield(u, 'Mode') && strcmpi(u.Mode, 'Voltage')
                % In CV mode, the voltage is set by the tester
                %U = u.Value;
                U = obj.Model.measureVoltageWithVoltage(x, u.Value, u.T_amb);

                % Check if the model returns multiple voltages (three-electrode system)
                if isstruct(U) && isfield(U, 'Potential_NegativeElectrode') && isfield(U, 'Potential_PositiveElectrode')
                    U = struct('Voltage', U.Voltage, 'Potential_NegativeElectrode', U.Potential_NegativeElectrode, 'Potential_PositiveElectrode', U.Potential_PositiveElectrode);
                else
                    U = struct('Voltage', U);
                end

            else
                error('BatteryAdaptor:InvalidInput', 'Input u must specify Mode and Value.');
            end
        end
        function I = measureCurrent(obj, x, u)
            % Ensure u includes T_amb
            if ~isfield(u, 'T_amb')
                u.T_amb = 298.15; % Default ambient temperature in Kelvin
            end

            % u: struct with fields 'Mode' ('Current' or 'Voltage'), 'Value'
            if isstruct(u) && isfield(u, 'Mode') && strcmpi(u.Mode, 'Voltage')
                U = u.Value;
                % In CV mode, compute current required to maintain voltage
                I = obj.Model.measureCurrent(x, U, u.T_amb);
            elseif isstruct(u) && isfield(u, 'Mode') && strcmpi(u.Mode, 'Current')
                % In CC mode, current is set by the tester
                I = u.Value;
            else
                error('BatteryAdaptor:InvalidInput', 'Input u must specify Mode and Value.');
            end
        end
    end
end

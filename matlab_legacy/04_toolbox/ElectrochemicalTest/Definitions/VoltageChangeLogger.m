classdef VoltageChangeLogger < LogConfig
    % VoltageChangeLogger: Log whenever the voltage changes by a specified amount
    properties
        VoltageChange % Voltage change threshold for logging
    end
    methods
        function obj = VoltageChangeLogger(voltageChange)
            if nargin > 0
                obj.VoltageChange = voltageChange;
            else
                obj.VoltageChange = 0.01; % Default to 10 mV
            end
        end
        function logTimes = getLogTimes(obj, T, U)
            % Log times based on voltage change
            logTimes = T([true; abs(diff(U)) >= obj.VoltageChange]);
        end
    end
end

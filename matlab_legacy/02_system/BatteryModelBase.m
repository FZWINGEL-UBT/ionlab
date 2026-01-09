classdef (Abstract) BatteryModelBase < ModelBase
    % BatteryModelBase: Abstract base class for battery models compatible with BatteryAdaptor
    % Defines required interface for all battery models
    methods (Abstract)
        x0 = getInitialState(obj)
        dx = dxdt(obj, t, x, u, mode)
        y = measure(obj, x, I)
        U = measureVoltage(obj, x, u)
        I = measureCurrent(obj, x, u)
    end
end

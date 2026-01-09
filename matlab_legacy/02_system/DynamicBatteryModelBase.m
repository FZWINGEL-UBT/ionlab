classdef (Abstract) DynamicBatteryModelBase < DynamicPDEModelBase
    % DynamicBatteryModelBase: Abstract base class for dynamic battery models compatible with BatteryAdaptor
    % Inherits from DynamicModelBase and adds battery-specific interface
    methods (Abstract)
        U = measureVoltage(obj, x, I)
        I = measureCurrent(obj, x, U)
        [Re, Im] = measureImpedance(obj, f)
    end
end

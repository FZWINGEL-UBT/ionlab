classdef (Abstract) LogConfig
    % Abstract base class for logging configuration for a protocol step
    methods (Abstract)
        % Given the simulation time vector T and a variable (e.g., voltage, current, etc.), return the log times
        logTimes = getLogTimes(obj, T, variable)
    end
end

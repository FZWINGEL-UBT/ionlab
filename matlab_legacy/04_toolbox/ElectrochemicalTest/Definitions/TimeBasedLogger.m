classdef TimeBasedLogger < LogConfig
    % TimeBasedLogger: Log at specified time intervals (dt)
    properties
        dt % Logging interval in seconds
    end
    methods
        function obj = TimeBasedLogger(dt)
            if nargin > 0
                obj.dt = dt;
            else
                obj.dt = 1; % Default 1 second
            end
        end
        function logTimes = getLogTimes(obj, T)
            % Return log times from min(T) to max(T) in steps of dt
            tStart = T(1);
            tEnd = T(end);
            logTimes = tStart:obj.dt:tEnd;
            % Ensure last point is included if not exactly on grid
            if logTimes(end) < tEnd
                logTimes = [logTimes tEnd];
            end
        end
    end
end

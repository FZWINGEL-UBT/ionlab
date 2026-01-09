classdef FixedStepNumberLogger < LogConfig
    % FixedStepNumberLogger: Log at a fixed number of equally spaced time points
    properties
        Nsteps % Number of log points (including start and end)
    end
    methods
        function obj = FixedStepNumberLogger(Nsteps)
            if nargin > 0
                obj.Nsteps = Nsteps;
            else
                obj.Nsteps = 10; % Default to 10 log points
            end
        end
        function logTimes = getLogTimes(obj, T, ~)
            % Distribute log times equally between T(1) and T(end)
            tStart = T(1);
            tEnd = T(end);
            if obj.Nsteps < 2
                logTimes = tStart;
            else
                logTimes = linspace(tStart, tEnd, obj.Nsteps)';
            end
        end
    end
end

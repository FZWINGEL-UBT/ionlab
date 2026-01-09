classdef TimeEndCriterion < EndCriterion
    % End criterion: time threshold (seconds)
    properties
        Type = 'Time';
        Duration   % Duration threshold (seconds)
        Action = 'NEXT'; % Default action
    end
    methods
        function obj = TimeEndCriterion(duration, action)
            if nargin > 0
%                if duration > 0
                    obj.Duration = duration;
  %              else
  %                  error('TimeEndCriterion:InvalidDuration', ...
  %                      'Duration must be positive.');
  %              end
            end
            if nargin > 1
                    obj.Action = action;
            else
                obj.Action = 'NEXT'; % Default action   
            end
        end
        function tf = isMet(obj, data)
            % data must have a field 'Time' (seconds elapsed)
            if ~isfield(data, 'Time')
                error('TimeEndCriterion:MissingData', 'Input data must have a field "Time".');
            end
            tf = data.Time >= obj.Duration;
        end
    end
end

classdef CurrentEndCriterion < EndCriterion
    % End criterion: current threshold (above or below)
    properties
        Type = 'Current';
        Current   % Current threshold (A), string (field name), or function handle
        Direction % 'Above' or 'Below'
        Action = 'NEXT'; % Default action
    end
    methods
        function obj = CurrentEndCriterion(current, direction, action)
            if nargin > 0
                obj.Current = current;
            end
            if nargin > 1
                if ismember(direction, {'Above','Below'})
                    obj.Direction = direction;
                else
                    error('CurrentEndCriterion:InvalidDirection', ...
                        'Direction must be "Above" or "Below".');
                end
            end
            if nargin > 2
                    obj.Action = action;
            else
                obj.Action = 'NEXT'; % Default action   
            end
        end
        function tf = isMet(obj, data, ecsys)
            % data must have a field 'Current'; ecsys is the system struct
            if ~isfield(data, 'Current')
                error('CurrentEndCriterion:MissingData', 'Input data must have a field "Current".');
            end
            % Resolve threshold
            if ischar(obj.Current)
                threshold = ecsys.(obj.Current);
            elseif isa(obj.Current, 'function_handle')
                threshold = obj.Current(ecsys);
            else
                threshold = obj.Current;
            end
            switch obj.Direction
                case 'Above'
                    tf = data.Current >= threshold;
                case 'Below'
                    tf = data.Current <= threshold;
                otherwise
                    error('CurrentEndCriterion:InvalidDirection', 'Unknown direction.');
            end
        end
    end
end

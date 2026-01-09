classdef CapacityEndCriterion < EndCriterion
    % End criterion: capacity threshold (above or below)
    properties
        Type = 'Capacity';
        Capacity   % Capacity threshold (Ah), string (field name), or function handle
        Direction  % 'Above' or 'Below'
        Action = 'NEXT'; % Default action
    end
    methods
        function obj = CapacityEndCriterion(capacity, direction, action)
            if nargin > 0
                obj.Capacity = capacity;
            end
            if nargin > 1
                if ismember(direction, {'Above', 'Below'})
                    obj.Direction = direction;
                else
                    error('CapacityEndCriterion:InvalidDirection', ...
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
            % data must have a field 'Capacity'; ecsys is the system struct
            if ~isfield(data, 'Capacity')
                error('CapacityEndCriterion:MissingData', 'Input data must have a field "Capacity".');
            end
            % Resolve threshold
            if ischar(obj.Capacity)
                threshold = ecsys.(obj.Capacity);
            elseif isa(obj.Capacity, 'function_handle')
                threshold = obj.Capacity(ecsys);
            else
                threshold = obj.Capacity;
            end
            switch obj.Direction
                case 'Above'
                    tf = data.Capacity >= threshold;
                case 'Below'
                    tf = data.Capacity <= threshold;
                otherwise
                    error('CapacityEndCriterion:InvalidDirection', 'Unknown direction.');
            end
        end
    end
end

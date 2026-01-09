classdef VoltageEndCriterion < EndCriterion
    % End criterion: voltage threshold (above or below)
    properties
        Type = 'Voltage';
        Voltage   % Voltage threshold (V), string (field name), or function handle
        Direction % 'Above' or 'Below'
        Action = 'NEXT'; % Default action
    end
    methods
        function obj = VoltageEndCriterion(voltage, direction, action)
            if nargin > 0
                obj.Voltage = voltage;
            end
            if nargin > 1
                if ismember(direction, {'Above','Below'})
                    obj.Direction = direction;
                else
                    error('VoltageEndCriterion:InvalidDirection', ...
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
            % data must have a field 'Voltage'; ecsys is the system struct
            if ~isfield(data, 'Voltage')
                error('VoltageEndCriterion:MissingData', 'Input data must have a field "Voltage".');
            end
            % Resolve threshold
            if ischar(obj.Voltage)
                threshold = ecsys.(obj.Voltage);
            elseif isa(obj.Voltage, 'function_handle')
                threshold = obj.Voltage(ecsys);
            else
                threshold = obj.Voltage;
            end
            switch obj.Direction
                case 'Above'
                    tf = data.Voltage >= threshold;
                case 'Below'
                    tf = data.Voltage <= threshold;
                otherwise
                    error('VoltageEndCriterion:InvalidDirection', 'Unknown direction.');
            end
        end
    end
end

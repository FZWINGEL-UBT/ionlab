classdef CRateEndCriterion < EndCriterion
    % End criterion: C-rate threshold (above or below)
    properties
        Type = 'CRate';
        CRate      % C-rate threshold (1/h), string (field name), or function handle
        Direction  % 'Above' or 'Below'
        Action = 'NEXT'; % Default action
    end
    methods
        function obj = CRateEndCriterion(cRate, direction, action)
            if nargin > 0
                obj.CRate = cRate;
            end
            if nargin > 1
                if ismember(direction, {'Above','Below'})
                    obj.Direction = direction;
                else
                    error('CRateEndCriterion:InvalidDirection', ...
                        'Direction must be "Above" or "Below".');
                end
            end
            if nargin > 2
                obj.Action = action;
            else
                obj.Action = 'NEXT';
            end
        end
        function tf = isMet(obj, data, ecsys)
            % data must have a field 'Current'; ecsys is the system struct and must have Qref
            if ~isfield(data, 'Current')
                error('CRateEndCriterion:MissingData', 'Input data must have a field "Current".');
            end
            if ~isfield(ecsys, 'Qref') || isempty(ecsys.Qref)
                error('CRateEndCriterion:MissingQref', 'C-rate end criterion requires system with Qref (reference capacity).');
            end
            % Resolve CRate threshold
            if ischar(obj.CRate)
                cRateVal = ecsys.(obj.CRate);
            elseif isa(obj.CRate, 'function_handle')
                cRateVal = obj.CRate(ecsys);
            else
                cRateVal = obj.CRate;
            end
            currentThreshold = cRateVal * ecsys.Qref;
            switch obj.Direction
                case 'Above'
                    tf = data.Current >= currentThreshold;
                case 'Below'
                    tf = data.Current <= currentThreshold;
                otherwise
                    error('CRateEndCriterion:InvalidDirection', 'Unknown direction.');
            end
        end
    end
end

classdef CVStep < TestStep
    % Constant Voltage step (leaf in composite pattern)
    properties
        Voltage     % Set voltage value (V)
        Direction   % 'Charge' or 'Discharge'
    end
    methods
        function obj = CVStep(varargin)
            % Split varargin into TestStep and CVStep properties
            teststep_fields = {'Name','EndCriteria','LogConfig','FixedStepNumber'};
            teststep_args = {};
            cvstep_args = {};
            for k = 1:2:length(varargin)
                if any(strcmpi(varargin{k}, teststep_fields))
                    teststep_args = [teststep_args varargin(k:k+1)];
                else
                    cvstep_args = [cvstep_args varargin(k:k+1)];
                end
            end
            obj@TestStep(teststep_args{:});
            % Set CVStep-specific properties
            for k = 1:2:length(cvstep_args)
                if isprop(obj, cvstep_args{k})
                    obj.(cvstep_args{k}) = cvstep_args{k+1};
                end
            end
            % Validate EndCriteria types if set (object-oriented)
            allowedEndCriteria = {'Current','CRate','Time'};
            if isprop(obj, 'EndCriteria') && ~isempty(obj.EndCriteria)
                if iscell(obj.EndCriteria)
                    crits = obj.EndCriteria;
                else
                    crits = {obj.EndCriteria};
                end
                for i = 1:numel(crits)
                    ec = crits{i};
                    if ~isa(ec, 'EndCriterion')
                        error('CVStep:InvalidEndCriterion', 'Each EndCriteria must be an EndCriterion object.');
                    end
                    if ~ismember(ec.Type, allowedEndCriteria)
                        error('CVStep:InvalidEndCriterionType', ...
                            'EndCriterion type "%s" is not allowed for CVStep. Allowed: %s', ...
                            ec.Type, strjoin(allowedEndCriteria, ', '));
                    end
                end
            end
        end
        function t = getType(obj)
            t = 'CV';
        end
        function params = getExecutionParams(obj, ecsys)
            % Return struct of execution parameters for Electrochemical System Tester
            params.Type = 'CV';
            params.Voltage = obj.Voltage;
            params.Direction = obj.Direction;
            params.EndCriteria = obj.EndCriteria;
            params.LogConfig = obj.LogConfig;
        end
    end
end

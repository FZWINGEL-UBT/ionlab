classdef CCStep < TestStep
    % Constant Current step (leaf in composite pattern)
    properties
        Current      % Set current value (A)
        CRate        % Set C-Rate (1/h)
        CurrentMode = 'Auto' % 'Auto', 'Current', or 'CRate'
        Direction    % 'Charge' or 'Discharge'
    end
    methods
        function obj = CCStep(varargin)
            % Split varargin into TestStep and CCStep properties
            teststep_fields = {'Name','EndCriteria','LogConfig','FixedStepNumber'};
            teststep_args = {};
            ccstep_args = {};
            for k = 1:2:length(varargin)
                if any(strcmpi(varargin{k}, teststep_fields))
                    teststep_args = [teststep_args varargin(k:k+1)];
                else
                    ccstep_args = [ccstep_args varargin(k:k+1)];
                end
            end
            obj@TestStep(teststep_args{:});
            % Set CCStep-specific properties
            for k = 1:2:length(ccstep_args)
                if isprop(obj, ccstep_args{k})
                    obj.(ccstep_args{k}) = ccstep_args{k+1};
                end
            end
            % If CurrentMode is not set explicitly, set it based on which value is provided
            if ~any(strcmpi('CurrentMode', varargin(1:2:end)))
                if ~isempty(obj.Current)
                    obj.CurrentMode = 'Current';
                elseif ~isempty(obj.CRate)
                    obj.CurrentMode = 'CRate';
                end
            end
            % Validate CurrentMode
            validModes = {'Auto','Current','CRate'};
            if ~ismember(obj.CurrentMode, validModes)
                error('CCStep:InvalidCurrentMode', 'CurrentMode must be one of: %s', strjoin(validModes, ', '));
            end
            % Validate EndCriteria types if set (object-oriented)
            allowedEndCriteria = {'Voltage','Time','Capacity'};
            if isprop(obj, 'EndCriteria') && ~isempty(obj.EndCriteria)
                if iscell(obj.EndCriteria)
                    crits = obj.EndCriteria;
                else
                    crits = {obj.EndCriteria};
                end
                for i = 1:numel(crits)
                    ec = crits{i};
                    if ~isa(ec, 'EndCriterion')
                        error('CCStep:InvalidEndCriterion', 'Each EndCriteria must be an EndCriterion object.');
                    end
                    if ~ismember(ec.Type, allowedEndCriteria)
                        error('CCStep:InvalidEndCriterionType', ...
                            'EndCriterion type "%s" is not allowed for CCStep. Allowed: %s', ...
                            ec.Type, strjoin(allowedEndCriteria, ', '));
                    end
                end
            end
        end
        function t = getType(obj)
            t = 'CC';
        end
        function params = getExecutionParams(obj, ecsys)
            % Return struct of execution parameters for Electrochemical System Tester
            if nargin < 2
                Qref = [];
            else
                if isobject(ecsys)
                    if isprop(ecsys, 'Qref')
                        Qref = ecsys.Qref;
                    else
                        Qref = [];
                    end
                elseif isstruct(ecsys)
                    if isfield(ecsys, 'Qref')
                        Qref = ecsys.Qref;
                    else
                        Qref = [];
                    end
                else
                    Qref = [];
                end
            end
            params.Type = 'CC';
            params.Current = obj.getCurrentToUse(Qref);
            params.Direction = obj.Direction;
            params.EndCriteria = obj.EndCriteria;
            params.LogConfig = obj.LogConfig;
        end
        function val = getCurrentToUse(obj, Qref)
            % Decide which current to use based on CurrentMode
            switch obj.CurrentMode
                case 'Current'
                    val = obj.Current;
                case 'CRate'
                    if isempty(Qref)
                        error('CCStep:MissingQref', 'C-rate mode requires system with Qref (reference capacity).');
                    end
                    val = obj.CRate * Qref;
                case 'Auto'
                    if ~isempty(obj.Current)
                        val = obj.Current;
                    elseif ~isempty(obj.CRate)
                        if isempty(Qref)
                            error('CCStep:MissingQref', 'C-rate mode requires system with Qref (reference capacity).');
                        end
                        val = obj.CRate * Qref;
                    else
                        error('CCStep:NoCurrentSpecified', 'Neither Current nor CRate specified.');
                    end
            end
        end
    end
end

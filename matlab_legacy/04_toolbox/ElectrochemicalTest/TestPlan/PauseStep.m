classdef PauseStep < CCStep
    % A TestStep subclass for implementing a pause step with zero current
    methods
        function obj = PauseStep(varargin)
            % Call the CCStep constructor with zero current
            obj@CCStep(varargin{:}, 'Current', 0);
        end

        function t = getType(obj)
            % Return step type as string
            t = 'PauseStep';
        end
    end
end

classdef GeneralBatteryModelBase < DynamicBatteryModelBase
    % GeneralBatteryModelBase: Abstract base for general battery models.
    % All equations and components are to be constructed automatically from config.
    properties
        Parameters           % System-level parameters
        nextStateIdx
        stateMap
        gridProperties
        InitialConditionsInfo
    end
    properties (Dependent)
        State
        Variables
        PhysicalConstants
    end
    methods
        function obj = GeneralBatteryModelBase(config)
            % Constructor: accepts a struct (parsed from JSON) with system and equation definitions
            % To be implemented in derived classes
        end
        function val = get.State(obj)
            % To be implemented in derived classes
        end
        function val = get.Variables(obj)
            % To be implemented in derived classes
        end
        function val = get.PhysicalConstants(obj)
            % To be implemented in derived classes
        end
        function x0 = getInitialState(obj)
            % To be implemented in derived classes
        end
        function dx = dxdt(obj, t, x, u, mode)
            % To be implemented in derived classes
        end
        function obj = reInitializeGrid(obj, varargin)
            % To be implemented in derived classes
        end
    end
    methods (Access = protected)
        function obj = addStateToMap(obj, name, shape)
            sz = prod(shape);
            idx = reshape(obj.nextStateIdx:(obj.nextStateIdx+sz-1), shape);
            obj.stateMap.(name) = idx;
            obj.nextStateIdx = obj.nextStateIdx + sz;
        end
        function obj = addInputToMap(obj, name, shape)
            sz = prod(shape);
            idx = reshape(obj.nextInputIdx:(obj.nextInputIdx+sz-1), shape);
            obj.inputMap.(name) = idx;
            obj.nextInputIdx = obj.nextInputIdx + sz;
        end
    end
end
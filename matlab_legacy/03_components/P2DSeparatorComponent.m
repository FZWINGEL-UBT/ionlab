
classdef P2DSeparatorComponent < DynamicPDEModelBase
    % P2DSeparatorComponent: Holds grid and parameters for the separator region (no equations)
    properties
        config % Store the config struct (from JSON)
        Parameters % Store the processed parameters (consts)
        gridSeparator % Grid1D object for the separator
        PhysicalConstants
        nextStateIdx
        stateMap
        Equations = struct();
        PDEs = struct();
        Variables = struct();
        N_x % Number of x grid points (separator)
    end
    methods
        function obj = P2DSeparatorComponent(config, constInput)
            % Constructor: set up config and grid for separator
            if nargin > 0
                obj.processConfigStruct(config);
               
                if nargin < 2 || isempty(constInput.grid)
                N_x=10;
                obj.gridSeparator = Grid1D.equidistant(obj.Parameters.L_SEP, N_x);
                else
                gridFunc = str2func(constInput.grid.Type);
                if ~isa(constInput.grid.Args.L, 'double')
                    gridLength = obj.Parameters.(constInput.grid.Args.L);
                else
                    gridLength = constInput.grid.Args.L;
                end
                N_x = constInput.grid.Args.N;
                obj.gridSeparator = feval(gridFunc, gridLength, constInput.grid.Args.N);

                end
                %obj.gridSeparator = Grid1D.equidistant(L_SEP, N_SEP);
                %obj.N_x = N_SEP;
                obj.N_x=N_x;
                obj.nextStateIdx = 1;
                obj.stateMap = struct();
            end
        end
        function obj = initializeCoupling(initCoupling)
            %Nothing to do
        end
        function props = getElectrolyteProperties(obj)
            % Returns struct with fields eps_e and beta for each grid point in the separator
            eps_e = ones(obj.N_x,1) * (1 - obj.Parameters.eps_PM);
            beta = ones(obj.N_x,1) * obj.Parameters.beta;
            props.eps_e = eps_e;
            props.beta = beta;
        end
        function grid = getGrid(obj)
            grid = obj.gridSeparator;
        end
        function param = getParameters(obj)
            param = obj.Parameters;
        end
        function map = getStateMap(obj)
            map = obj.stateMap;
        end
        function idx = getNextStateIdx(obj)
            idx = obj.nextStateIdx;
        end
        function setNextStateIdx(obj, idx)
            obj.nextStateIdx = idx;
        end
        function dx = dxdt(obj, ~, ~, ~)
            % No dynamics for separator
            dx = [];
        end
        function x0 = getInitialState(obj)
            % No state for separator
            x0 = [];
        end
    end
end

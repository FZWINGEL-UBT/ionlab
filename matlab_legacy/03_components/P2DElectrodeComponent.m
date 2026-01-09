classdef P2DElectrodeComponent < DynamicPDEModelBase
    % P2DElectrodeComponent: Electrode with solid-phase diffusion, solid-phase potential, and double-layer ODE
    % Handles anode/cathode distinction for solid potential BCs via 'side' property.
    properties
        config % Store the config struct (from JSON)
        Parameters % Store the processed parameters (consts and function handles)
        gridSolidDiffusion
        gridSolidPotential
        side % 'positive' or 'negative'
        eqSolidPotential % Store the solid potential PDEEquation
        eqSolidDiffusion % Store the solid diffusion PDEEquation
        PDEs % Struct to hold PDEWithAssembler objects
        Variables
        PhysicalConstants
        Equations
        nextStateIdx
        nextInputIdx
        stateMap
        inputMap
        DefaultInitialState
        gridProperties % Struct with N_x and N_r
    end

    methods
        function obj = P2DElectrodeComponent(config, constInput)
            % Constructor: set up config and side ('negative' or 'positive')
            if nargin > 0
                obj.config = config;
                if nargin < 2 || isempty(constInput.side)
                    obj.side = 'negative'; % default
                else
                    obj.side = lower(constInput.side);
                end
                % Setup internal config for all needed equations (minimal setup)
                internal_config.solidPhaseDiffusionP2D = struct(...
                    'Type', 'PDEEquation', ...
                    'Name', 'solidPhaseDiffusionP2D' ...
                );
                % Add solidPhasePotential equation depending on side
                if strcmp(obj.side, 'negative')
                    internal_config.solidPhasePotentialP2D = struct(...
                        'Type', 'PDEEquation', ...
                        'Name', 'solidPhasePotentialNegativeElectrodeP2D' ...
                    );
                    internal_config.solidPhasePotentialP2D_CV = struct(...
                        'Type', 'PDEEquation', ...
                        'Name', 'solidPhasePotentialNegativeElectrodeP2D_CV' ...
                    );
                elseif strcmp(obj.side, 'positive')
                    internal_config.solidPhasePotentialP2D = struct(...
                        'Type', 'PDEEquation', ...
                        'Name', 'solidPhasePotentialPositiveElectrodeP2D' ...
                    );
                    internal_config.solidPhasePotentialP2D_CV = struct(...
                        'Type', 'PDEEquation', ...
                        'Name', 'solidPhasePotentialPositiveElectrodeP2D_CV' ...
                    );
                end
                internal_config.dPhidt = struct(...
                    'Type', 'Equation', ...
                    'Name', 'doubleLayerODE' ...
                );
                internal_config.Ds = struct(...
                    'Type', 'Equation', ...
                    'Name', 'solidDiffusivity' ...
                );
                internal_config.Ds0 = struct(...
                    'Type', 'Equation', ...
                    'Name', 'solidDiffusivityD0' ...
                );
                internal_config.DsSplineParams = struct(...
                    'Type', 'Equation', ...
                    'Name', 'calcSolidDiffusivitySplineParamters' ...
                );
                internal_config.a_s = struct(...
                    'Type', 'Equation', ...
                    'Name', 'specificSurfaceArea' ...
                );
                internal_config.x_s = struct(...
                    'Type', 'Equation', ...
                    'Name', 'specificSurfaceArea' ...
                );
                internal_config.sigma_s_eff = struct(...
                    'Type', 'Equation', ...
                    'Name', 'effectiveConductivitySolid' ...
                );
                internal_config.E0 = struct(...
                    'Type', 'Equation', ...
                    'Name', 'redlichKisterOCV' ...
                );
                internal_config.S0 = struct(...
                    'Type', 'Equation', ...
                    'Name', 'entropyPolynomial' ...
                );
                internal_config.j_Li = struct(...
                    'Type', 'Equation', ...
                    'Name', 'intercalationCurrentDensity' ...
                );
                internal_config.i0_Li = struct(...
                    'Type', 'Equation', ...
                    'Name', 'exchangeCurrentDensity' ...
                );
                internal_config.eta = struct(...
                    'Type', 'Equation', ...
                    'Name', 'overpotential' ...
                );
                internal_config.j_DL = struct(...
                    'Type', 'Equation', ...
                    'Name', 'doubleLayerCurrentDensity' ...
                );
                internal_config.Phi_s = struct(...
                    'Type', 'Equation', ...
                    'Name', 'solidPhasePotential' ...
                );
                internal_config.E_eq = struct(...
                    'Type', 'Equation', ...
                    'Name', 'electrodeEquilibriumPotential' ...
                );
                internal_config.x_s = struct(...
                    'Type', 'Equation', ...
                    'Name', 'degreeOfLithiation' ...
                );
                internal_config.eta = struct(...
                    'Type', 'Equation', ...
                    'Name', 'overpotential' ...
                );
                internal_config.eps_e = struct(...
                    'Type', 'Equation', ...
                    'Name', 'porosityElectrolyte' ...
                );

                % Recursively process internal_config
                obj.processConfigStruct(internal_config);
                % Process config after internal_config can add and also
                % overide equations as defined in the config (i.e. json)
                obj.processConfigStruct(config);

                % Setup Grids
               % N_r = 10;
                % Directly evaluate the grid function using feval
                if nargin < 2 || isempty(constInput.gridElectrode)
                N_x=10;
                obj.gridSolidPotential = Grid1D.equalVolumeSphere(obj.Parameters.L_AM, N_x);
                else
                gridFunc = str2func(constInput.gridElectrode.Type);
                if ~isa(constInput.gridElectrode.Args.L, 'double')
                    gridLength = obj.Parameters.(constInput.gridElectrode.Args.L);
                else
                    gridLength = constInput.gridElectrode.Args.L;
                end
                N_x = constInput.gridElectrode.Args.N;
                obj.gridSolidPotential = feval(gridFunc, gridLength, constInput.gridElectrode.Args.N);

                end

                % Directly evaluate the grid function using feval
                if nargin < 2 || isempty(constInput.gridParticle)
                    N_r=10;
                    obj.gridSolidDiffusion = Grid1D.equalVolumeSphere(obj.Parameters.R_AM, N_r);
                else

                    gridFunc = str2func(constInput.gridParticle.Type);
                    if ~isa(constInput.gridParticle.Args.L, 'double')
                        gridLength = obj.Parameters.(constInput.gridParticle.Args.L);
                    else
                        gridLength = constInput.gridParticle.Args.L;
                    end
                    N_r = constInput.gridParticle.Args.N;                   
                    obj.gridSolidDiffusion = feval(gridFunc, gridLength, constInput.gridElectrode.Args.N);

                end


                obj.gridProperties = struct('N_x', N_x, 'N_r', N_r);

                % Setup state map using helper method (with shape matrix)
                obj.nextStateIdx = 1;
                if strcmp(obj.side, 'negative')
                    obj = obj.addStateToMap('c_s', [obj.gridProperties.N_r, obj.gridProperties.N_x],obj.Parameters.c_max*0.2);
                else
                    obj = obj.addStateToMap('c_s', [obj.gridProperties.N_r, obj.gridProperties.N_x],obj.Parameters.c_max*0.8);
                end
                obj = obj.addStateToMap('DeltaPhi', [obj.gridProperties.N_x, 1],0);
                % Add more states as needed

                obj.nextInputIdx = 1;
                % Setup input map for inputs j, x_e, T
                obj = obj.addInputToMap('j', [obj.gridProperties.N_x, 1]);
                obj = obj.addInputToMap('x_e', [obj.gridProperties.N_x, 1]);
                obj = obj.addInputToMap('T', [1, 1]);
            end
        end
        function obj = initializeCoupling(initCoupling)
            %Nothing to do
        end
        function props = getElectrolyteProperties(obj)
            % Returns struct with fields eps_e and beta for each grid point in the electrode
            N_x = obj.gridProperties.N_x;
            props.eps_e = ones(N_x,1) * obj.Variables.eps_e([], obj.Parameters, obj.PhysicalConstants, obj.Variables, [], []);
            props.beta = ones(N_x,1) * obj.Parameters.beta;
        end

        function eq = getSolidDiffusionEquation(obj)
            eq = obj.eqSolidDiffusion;
        end

        function eq = getSolidPotentialEquation(obj)
            eq = obj.eqSolidPotential;
        end

        function pde = getSolidDiffusionPDEWithAssembler(obj)
            pde = obj.PDEs.SolidPhaseDiffusion;
        end

        function pde = getSolidPotentialPDEWithAssembler(obj)
            pde = obj.PDEs.SolidPhasePotential;
        end

        function eq = getDoubleLayerODE(obj)
            eq = P2DEquationLibrary.doubleLayerODE();
        end

        function [A,b] = assembleLinearSystem(obj,currentDensityAtBound)
            input.i=currentDensityAtBound;
            [A, b] = obj.PDEs.solidPhasePotentialP2D.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.solidPhasePotentialP2D.Equation, obj.gridSolidPotential);
        end
        function [A,b] = assembleLinearSystem_CV(obj,U)
            input.i=U;
            [A, b] = obj.PDEs.solidPhasePotentialP2D_CV.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.solidPhasePotentialP2D_CV.Equation, obj.gridSolidPotential);
        end

        function dx = dxdt(obj, t, x, u)
            % Unpack the state vector into named fields
            state = obj.unpackState(x);
            % Unpack the input vector into named fields
            input_u = obj.unpackInput(u);
            % --- Begin your original logic ---
            c_s_surf = calcParticleSurfaceConcentration(obj, state.c_s);
            N_x = obj.gridProperties.N_x;
            j = zeros(N_x,1);
            for i = 1:N_x
                input.c_s = c_s_surf(i);
                input.x_e = input_u.x_e(i);
                input.T=input_u.T;
                input.x_s_surf = obj.Variables.x_s([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                input.DeltaPhi = state.DeltaPhi(i);
                
                %
                % Temporery for debugging 
                %E0 = obj.Variables.E0([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                %S0 = obj.Variables.S0([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                %S0durchF = S0 / obj.PhysicalConstants.F;
                %E_eq = obj.Variables.E_eq([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                %eta = obj.Variables.eta([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                %
                eta = obj.Variables.eta([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                input.j_int_Li = obj.Variables.j_Li([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                [M, A, b] = obj.PDEs.solidPhaseDiffusionP2D.Assembler.assembleODESystem(...
                    state.c_s(:,i), obj.Parameters, obj.PhysicalConstants, obj.Variables, input, ...
                    obj.PDEs.solidPhaseDiffusionP2D.Equation, obj.gridSolidDiffusion);
                dcs(:,i) = M \ (A * state.c_s(:,1) + b);
                input.j = input_u.j(i);
                obj.Variables.j_DL([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
                dDeltaPhi(i,1) = obj.Variables.dPhidt([], obj.Parameters, obj.PhysicalConstants, obj.Variables, input, []);
            end
            dstate = struct();
            dstate.c_s = dcs;
            dstate.DeltaPhi = dDeltaPhi;
            % (add other states as needed)

            % Pack the derivatives back into a vector
            dx = obj.packState(dstate);
        end

        function x0 = getInitialState(obj)
            % TODO: Implement initial state logic for electrode
            error('getInitialState not yet implemented in P2DElectrodeComponent.');
        end

        function state = unpackState(obj, x)
            % Unpack the state vector x into a struct with named fields using shapeMap
            state = struct();
            stateNames = fieldnames(obj.stateMap);
            for k = 1:numel(stateNames)
                name = stateNames{k};
                idxMatrix = obj.stateMap.(name);
                state.(name) = x(idxMatrix);
            end
        end

        function x = packState(obj, state)
            % Pack the state struct into a vector x using shapeMap
            x = zeros(obj.nextStateIdx-1, 1);
            stateNames = fieldnames(obj.stateMap);
            for k = 1:numel(stateNames)
                name = stateNames{k};
                idxMatrix = obj.stateMap.(name);
                x(idxMatrix) = state.(name);
            end
        end
        function input = unpackInput(obj, u)
            % Unpack the input vector u into a struct with named fields using inputMap
            input = struct();
            inputNames = fieldnames(obj.inputMap);
            for k = 1:numel(inputNames)
                name = inputNames{k};
                idxMatrix = obj.inputMap.(name);
                input.(name) = u(idxMatrix);
            end
        end

        function c_s_surf = calcParticleSurfaceConcentration(obj, c_s)
            % Calculates the particle surface concentration at each x position
            % using linear extrapolation from the last two grid points in r.
            %
            % c_s: [N_r, N_x] matrix (concentration in each particle at each x)
            % Returns:
            %   c_s_surf: [1, N_x] vector of surface concentrations

            r = obj.gridSolidDiffusion.centers; % [N_r, 1] vector of radial grid points
            N_r = size(c_s, 1);

            % Indices of the last two grid points in r
            r1 = r(N_r-1);
            r2 = r(N_r);
            c1 = c_s(N_r-1, :);
            c2 = c_s(N_r, :);

            % Extrapolate to the actual particle surface at r = obj.Parameters.R_AM
            R = obj.Parameters.R_AM;
            c_s_surf = c2 + (c2 - c1) ./ (r2 - r1) .* (R - r2);
        end
        function obj = addStateToMap(obj, name, shape,daufiltInit)
            % shape: e.g. [N_r, N_x] or [N_x, 1] or [1, 1]
            % if ~isfield(obj, 'nextStateIdx') || isempty(obj.nextStateIdx)
            %     obj.nextStateIdx = 1;
            % end
            sz = prod(shape);
            idx = reshape(obj.nextStateIdx:(obj.nextStateIdx+sz-1), shape);
            obj.stateMap.(name) = idx;
            obj.DefaultInitialState.(name)=ones(shape).*daufiltInit;
            obj.nextStateIdx = obj.nextStateIdx + sz;
        end
        function obj = addInputToMap(obj, name, shape)
            % Adds an input to the inputMap with the given shape.
            % shape: e.g. [N_r, N_x] or [N_x, 1] or [1, 1]
            % if ~isfield(obj, 'nextInputIdx') || isempty(obj.nextInputIdx)
            %     obj.nextInputIdx = 1;
            % end
            sz = prod(shape);
            idx = reshape(obj.nextInputIdx:(obj.nextInputIdx+sz-1), shape);
            obj.inputMap.(name) = idx;
            obj.nextInputIdx = obj.nextInputIdx + sz;
        end
    end
end
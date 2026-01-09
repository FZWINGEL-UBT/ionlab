classdef P2DElectrolyteComponent < DynamicPDEModelBase
    % P2DElectrolyteComponent: Electrolyte with PDEs for concentration and potential
    % Mirrors structure and modularity of P2DElectrodeComponent for consistency.
    properties
        config % Store the config struct (from JSON)
        Parameters % Store the processed parameters (consts and function handles)
        gridElectrolyte
        eqElectrolytePotential % Store the electrolyte potential PDEEquation
        eqElectrolyteConcentration % Store the electrolyte concentration PDEEquation
        PDEs % Struct to hold PDEWithAssembler objects
        Variables
        PhysicalConstants
        Equations
        nextStateIdx
        nextInputIdx
        stateMap
        inputMap
        DefaultInitialState
    end

    methods
        function obj = P2DElectrolyteComponent(config)
            % Constructor: set up config and build joint electrolyte grid from electrode and separator grids
            if nargin > 0
                obj.config = config;
                % Setup internal config for all needed equations (minimal setup)
                % Add electrolyte-specific equations to internal_config
                internal_config.electrolyteDiffusionP2D = struct(...
                    'Type', 'PDEEquation', ...
                    'Name', 'electrolyteDiffusionP2D' ...
                );
                internal_config.electrolytePotentialP2D = struct(...
                    'Type', 'PDEEquation', ...
                    'Name', 'electrolytePotentialP2D' ...
                );
                internal_config.electrolytePotentialP2D_CV = struct(...
                    'Type', 'PDEEquation', ...
                    'Name', 'electrolytePotentialP2D_CV' ...
                );
                internal_config.electrolyteDivergenceTermP2D = struct(...
                    'Type', 'PDEEquation', ...
                    'Name', 'electrolyteDivergenceTermP2D' ...
                );
                internal_config.LiMigrationElectrolyteP2D = struct(...
                    'Type', 'PDEEquation', ...
                    'Name', 'LiMigrationElectrolyteP2D' ...
                );
                internal_config.LiMigrationElectrolyteDivergenceTermP2D = struct(...
                    'Type', 'PDEEquation', ...
                    'Name', 'LiMigrationElectrolyteDivergenceTermP2D' ...
                );
                % Add electrolyte-specific equations from P2DEquationLibrary
                internal_config.D_e_eff = struct(...
                    'Type', 'Equation', ...
                    'Name', 'effectiveDiffusivityElectrolyte' ...
                );
                internal_config.tau_e = struct(...
                    'Type', 'Equation', ...
                    'Name', 'tortuosityElectrolyte' ...
                );
                internal_config.sigma_e_eff = struct(...
                    'Type', 'Equation', ...
                    'Name', 'effectiveConductivityElectrolyte' ...
                );
                internal_config.x_e = struct(...
                    'Type', 'Equation', ...
                    'Name', 'relativeConcentrationElectrolyte' ...
                );
                % Add Landesfeind equations for electrolyte
                internal_config.sigma_e = struct(...
                    'Type', 'Equation', ...
                    'Name', 'sigma_e_Landesfeind' ...
                );
                internal_config.D_e = struct(...
                    'Type', 'Equation', ...
                    'Name', 'D_Landesfeind' ...
                );
                internal_config.TDF = struct(...
                    'Type', 'Equation', ...
                    'Name', 'TDF_Landesfeind' ...
                );
                internal_config.tp = struct(...
                    'Type', 'Equation', ...
                    'Name', 'tp_Landesfeind' ...
                );
                obj.processConfigStruct(internal_config);
                obj.processConfigStruct(config);

                % Build joint grid from the three regions
                % Assume each grid is a Grid1D object with .bounds
                %boundsNeg = gridNegative.bounds;
                %boundsSep = gridSeparator.bounds;
                %boundsPos = gridPositive.bounds;
                % Remove duplicate at boundaries
                %boundsJoint = [boundsNeg(1:end-1), boundsNeg(end)+boundsSep(1:end-1), boundsNeg(end)+boundsSep(end)+boundsPos];
                %obj.gridElectrolyte = Grid1D.fromBounds(boundsJoint);

                %N_x = numel(obj.gridElectrolyte.centers);
                %obj.nextStateIdx = 1;
                %obj = obj.addStateToMap('c_e', [N_x, 1]);
                %obj.nextInputIdx = 1;
                %obj = obj.addInputToMap('T', [1, 1]);
                %obj = obj.addInputToMap('eps_e', [N_x, 1]);
                %obj = obj.addInputToMap('beta', [N_x, 1]);
                %obj = obj.addInputToMap('j_Li', [N_x, 1]);
                %obj = obj.addInputToMap('phi_e', [N_x, 1]);
            end
        end

        function obj = initializeCoupling(obj,initCoupling)
            boundsNeg = initCoupling.gridNegative.bounds;
            boundsSep = initCoupling.gridSeparator.bounds;
            boundsPos = initCoupling.gridPositive.bounds;
            %Remove duplicate at boundaries
            boundsJoint = [boundsNeg(1:end-1), boundsNeg(end)+boundsSep(1:end-1), boundsNeg(end)+boundsSep(end)+boundsPos];
            obj.gridElectrolyte = Grid1D.fromBounds(boundsJoint);

            N_x = numel(obj.gridElectrolyte.centers);        
            obj.nextStateIdx = 1;
            obj = obj.addStateToMap('c_e', [N_x, 1],1000);
            obj.nextInputIdx = 1;
            obj = obj.addInputToMap('T', [1, 1]);
            obj = obj.addInputToMap('eps_e', [N_x, 1]);
            obj = obj.addInputToMap('beta', [N_x, 1]);
            obj = obj.addInputToMap('j_Li', [N_x, 1]);
            obj = obj.addInputToMap('phi_e', [N_x, 1]);
        end

        function [A,b] = assembleLinearSystem(obj,x,u)
            %Unack state and input
            state = obj.unpackState(x);
            input_u = obj.unpackInput(u);

            %Set Input for equations
            input.eps_e=@(i)input_u.eps_e(i);
            input.beta=@(i)input_u.beta(i);
            input.T=input_u.T;
            input.c_e=@(i)state.c_e(i);
            input.j=@(i)0;

            %Solve the PDE of the Axulilarity term (i.e. the log(c_e)
            %driven Charge transport
            [A_aux, b_aux] = obj.PDEs.electrolyteDivergenceTermP2D.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.electrolyteDivergenceTermP2D.Equation, obj.gridElectrolyte);
            source=A_aux*(log(state.c_e))+b_aux;
            input.source=@(i)source(i);
            
            %Prepare A,b for the electrolyte Potential
            [A, b] = obj.PDEs.electrolytePotentialP2D.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.electrolytePotentialP2D.Equation, obj.gridElectrolyte);
        end
        function [A,b] = assembleLinearSystem_CV(obj,x,u)
            %Unack state and input
            state = obj.unpackState(x);
            input_u = obj.unpackInput(u);

            %Set Input for equations
            input.eps_e=@(i)input_u.eps_e(i);
            input.beta=@(i)input_u.beta(i);
            input.T=input_u.T;
            input.c_e=@(i)state.c_e(i);
            input.j=@(i)0;

            %Solve the PDE of the Axulilarity term (i.e. the log(c_e)
            %driven Charge transport
            [A_aux, b_aux] = obj.PDEs.electrolyteDivergenceTermP2D.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.electrolyteDivergenceTermP2D.Equation, obj.gridElectrolyte);
            source=A_aux*(log(state.c_e))+b_aux;
            input.source=@(i)source(i);
            
            %Prepare A,b for the electrolyte Potential
            [A, b] = obj.PDEs.electrolytePotentialP2D_CV.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.electrolytePotentialP2D_CV.Equation, obj.gridElectrolyte);
        end


        function eq = getElectrolyteConcentrationEquation(obj)
            eq = obj.eqElectrolyteConcentration;
        end

        function eq = getElectrolytePotentialEquation(obj)
            eq = obj.eqElectrolytePotential;
        end

        function pde = getElectrolyteConcentrationPDEWithAssembler(obj)
            pde = obj.PDEs.ElectrolyteConcentration;
        end

        function pde = getElectrolytePotentialPDEWithAssembler(obj)
            pde = obj.PDEs.ElectrolytePotential;
        end

        function x0 = getInitialState(obj)
            error('getInitialState not yet implemented in P2DElectrolyteComponent.');
        end

        function state = unpackState(obj, x)
            state = struct();
            stateNames = fieldnames(obj.stateMap);
            for k = 1:numel(stateNames)
                name = stateNames{k};
                idxMatrix = obj.stateMap.(name);
                state.(name) = x(idxMatrix);
            end
        end

        function x = packState(obj, state)
            x = zeros(obj.nextStateIdx-1, 1);
            stateNames = fieldnames(obj.stateMap);
            for k = 1:numel(stateNames)
                name = stateNames{k};
                idxMatrix = obj.stateMap.(name);
                x(idxMatrix) = state.(name);
            end
        end

        function input = unpackInput(obj, u)
            input = struct();
            inputNames = fieldnames(obj.inputMap);
            for k = 1:numel(inputNames)
                name = inputNames{k};
                idxMatrix = obj.inputMap.(name);
                input.(name) = u(idxMatrix);
            end
        end

        function dx = dxdt(obj, t, x, u)
            %Unack state and input
            state = obj.unpackState(x);
            input_u = obj.unpackInput(u);

            %Set Input for equations
            input.eps_e=@(i)input_u.eps_e(i);
            input.beta=@(i)input_u.beta(i);
            input.T=input_u.T;
            input.c_e=@(i)state.c_e(i);
            input.j=@(i)0;

            %Solve the PDE of the Axulilarity term (i.e. the log(c_e)
            %driven Charge transport
            [A_aux, b_aux] = obj.PDEs.LiMigrationElectrolyteDivergenceTermP2D.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.LiMigrationElectrolyteDivergenceTermP2D.Equation, obj.gridElectrolyte);
            source=A_aux*(log(state.c_e))+b_aux;
            input.source=@(i)source(i);
            
            %Prepare A,b for the electrolyte Potential
            [A, b] = obj.PDEs.LiMigrationElectrolyteP2D.Assembler.assembleLinearSystem(obj.Parameters,obj.PhysicalConstants,obj.Variables, input, obj.PDEs.LiMigrationElectrolyteP2D.Equation, obj.gridElectrolyte);
            source_diff=input_u.j_Li./obj.PhysicalConstants.F-A*input_u.phi_e+b;

            input.source=@(i)source_diff(i);
            [M, A, b] = obj.PDEs.electrolyteDiffusionP2D.Assembler.assembleODESystem(...
                    state.c_e, obj.Parameters, obj.PhysicalConstants, obj.Variables, input, ...
                    obj.PDEs.electrolyteDiffusionP2D.Equation, obj.gridElectrolyte);
            dce = M \ (A * state.c_e+ b);
            dx=dce;
        end
        function obj = addStateToMap(obj, name, shape,defaultValue)
            % if ~isfield(obj, 'nextStateIdx') || isempty(obj.nextStateIdx)
            %     obj.nextStateIdx = 1;
            % end
            sz = prod(shape);
            idx = reshape(obj.nextStateIdx:(obj.nextStateIdx+sz-1), shape);
            obj.stateMap.(name) = idx;
            obj.DefaultInitialState.(name)=ones(shape).*defaultValue;
            obj.nextStateIdx = obj.nextStateIdx + sz;
        end
        function obj = addInputToMap(obj, name, shape)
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

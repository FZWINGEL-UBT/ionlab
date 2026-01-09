classdef P2DBatteryModel < DynamicBatteryModelBase
    % P2DBatteryModel: System-level model for a P2D battery
    % Contains four main components: Negative Electrode, Positive Electrode, Electrolyte, Separator
    properties
        components          % Struct containing all components
        Parameters          % Only system-level parameters, set from config.SystemParameters
        Variables
        nextStateIdx
        stateMap
        DefaultInitialState
        % Grid size properties struct
        gridProperties
        IntitialConditionsInfo
        Equations	% defined in DynamicPDEModelBase
        PDEs     	% defined in DynamicPDEModelBase
        State
        PhysicalConstants
    end
    methods
        function obj = P2DBatteryModel(config)
            % Constructor: accepts a struct (parsed from JSON) with system and component definitions
            if nargin > 0
                % Set Parameters (system-level) from config
                if isfield(config, 'SystemParameters')
                    obj.Parameters = config.SystemParameters;
                end
                comps = config.Components;
                % Store all components in the struct property 'components'
                componentNames = fieldnames(comps);
                for k = 1:numel(componentNames)
                    compName = componentNames{k};
                    compDef = comps.(compName);
                    if isfield(compDef, 'Type') && isfield(compDef, 'ConstructorInput')
                        obj.components.(compName) = feval(compDef.Type, compDef, compDef.ConstructorInput);
                    else
                        obj.components.(compName) = feval(compDef.Type, compDef);
                    end
                end

                compsCouple = config.Coupling.Components;
                componentNames = fieldnames(compsCouple);
                for k = 1:numel(compsCouple)
                    componentNames2 = fieldnames(compsCouple.(componentNames{k}));
                    for j = 1:numel(componentNames2)
                        fieldStr = (config.Coupling.Components.(componentNames{k}).(componentNames2{j}));
                        parts = strsplit(fieldStr, '.');
                        initCoupling.(componentNames2{j})  = obj.components;
                        for i = 1:numel(parts)
                            initCoupling.(componentNames2{j})  = initCoupling.(componentNames2{j}) .(parts{i});
                        end

                    end
                    obj.components.(componentNames{k}).initializeCoupling(initCoupling);
                end

                obj.processConfigStruct(config)

                % Set grid size properties struct
                % obj.gridProperties = struct();
                % obj.gridProperties.N_x_elyte = numel(obj.components.Electrolyte.gridElectrolyte.centers);
                % obj.gridProperties.N_x_neg = numel(obj.components.NegativeElectrode.gridSolidPotential.centers);
                % obj.gridProperties.N_r_neg = numel(obj.components.NegativeElectrode.gridSolidDiffusion.centers);
                % obj.gridProperties.N_x_pos = numel(obj.components.PositiveElectrode.gridSolidPotential.centers);
                % obj.gridProperties.N_r_pos = numel(obj.components.PositiveElectrode.gridSolidDiffusion.centers);
                % obj.gridProperties.N_x_sep = obj.gridProperties.N_x_elyte - obj.gridProperties.N_x_neg - obj.gridProperties.N_x_pos;

                % Merge state maps from all components
                obj.nextStateIdx = 1;
                obj.stateMap = struct();
                compNames = fieldnames(obj.components);
                for k = 1:numel(compNames)
                    comp = obj.components.(compNames{k});
                    if isprop(comp, 'stateMap')
                        stateNames = fieldnames(comp.stateMap);
                        for s = 1:numel(stateNames)
                            mapName = [compNames{k} '_' stateNames{s}];
                            shape = size(comp.stateMap.(stateNames{s}));
                            sz = prod(shape);
                            idx = reshape(obj.nextStateIdx:(obj.nextStateIdx+sz-1), shape);
                            obj.stateMap.(mapName) = idx;
                            obj.DefaultInitialState.(mapName)=comp.DefaultInitialState.(stateNames{s});
                            obj.nextStateIdx = obj.nextStateIdx + sz;
                        end
                    end
                end
            end
        end
        % function val = get.State(obj)
        %     val = [obj.components.NegativeElectrode.State;
        %            obj.components.PositiveElectrode.State;
        %            obj.components.Electrolyte.State;
        %            obj.components.Separator.State];
        % end
        % function val = get.Variables(obj)
        %     val.NegativeElectrode = obj.components.NegativeElectrode.Variables;
        %     val.PositiveElectrode = obj.components.PositiveElectrode.Variables;
        %     val.Electrolyte = obj.components.Electrolyte.Variables;
        %     val.Separator = obj.components.Separator.Variables;
        % end
        % function val = get.PhysicalConstants(obj)
        %     val.NegativeElectrode = obj.components.NegativeElectrode.PhysicalConstants;
        %     val.PositiveElectrode = obj.components.PositiveElectrode.PhysicalConstants;
        %     val.Electrolyte = obj.components.Electrolyte.PhysicalConstants;
        %     val.Separator = obj.components.Separator.PhysicalConstants;
        % end
        function x0 = getInitialState(obj)
            % gp = obj.gridProperties;
            % initialstate.c_e=ones(gp.N_x_elyte,1).*1000;
            % initialstate.c_s_neg=ones(gp.N_r_neg,gp.N_x_neg).*100;
            % initialstate.c_s_pos=ones(gp.N_r_pos,gp.N_x_pos).*obj.components.PositiveElectrode.Parameters.c_max*0.8;
            % input.x_s_surf = initialstate.c_s_neg(1)/obj.components.NegativeElectrode.Parameters.c_max;
            % input.x_e=1;
            % input.T=300;
            % Eeq_neg=obj.components.NegativeElectrode.Variables.E_eq([],obj.components.NegativeElectrode.Parameters,obj.components.NegativeElectrode.PhysicalConstants,obj.components.NegativeElectrode.Variables,input,[]);
            % initialstate.DeltaPhi_neg=ones(gp.N_x_neg,1).*Eeq_neg;
            % input.x_s_surf = initialstate.c_s_pos(1)/obj.components.PositiveElectrode.Parameters.c_max;
            % input.x_e=1;
            % input.T=300;
            % Eeq_pos=obj.components.PositiveElectrode.Variables.E_eq([],obj.components.PositiveElectrode.Parameters,obj.components.PositiveElectrode.PhysicalConstants,obj.components.PositiveElectrode.Variables,input,[]);
            % initialstate.DeltaPhi_pos=ones(gp.N_x_pos,1).*Eeq_pos;
            x0= obj.packState(obj.DefaultInitialState);
        end
        function x0 = getInitialStateWithSOC(obj,SOC)
            gp = obj.gridProperties;


            initialstate.c_e=ones(gp.N_x_elyte,1).*1000;
            initialstate.c_s_neg=ones(gp.N_r_neg,gp.N_x_neg).*100;
            initialstate.c_s_pos=ones(gp.N_r_pos,gp.N_x_pos).*obj.components.PositiveElectrode.Parameters.c_max*0.8;
            input.x_s_surf = initialstate.c_s_neg(1)/obj.components.NegativeElectrode.Parameters.c_max;
            input.x_e=1;
            input.T=300;
            Eeq_neg=obj.components.NegativeElectrode.Variables.E_eq([],obj.components.NegativeElectrode.Parameters,obj.components.NegativeElectrode.PhysicalConstants,obj.components.NegativeElectrode.Variables,input,[]);
            initialstate.DeltaPhi_neg=ones(gp.N_x_neg,1).*Eeq_neg;
            input.x_s_surf = initialstate.c_s_pos(1)/obj.components.PositiveElectrode.Parameters.c_max;
            input.x_e=1;
            input.T=300;
            Eeq_pos=obj.components.PositiveElectrode.Variables.E_eq([],obj.components.PositiveElectrode.Parameters,obj.components.PositiveElectrode.PhysicalConstants,obj.components.PositiveElectrode.Variables,input,[]);
            initialstate.DeltaPhi_pos=ones(gp.N_x_pos,1).*Eeq_pos;

            x_neg= SOC * (obj.IntitialConditionsInfo.x_neg_1-obj.IntitialConditionsInfo.x_neg_0) + obj.IntitialConditionsInfo.x_neg_0;
            x_pos= SOC * (obj.IntitialConditionsInfo.x_pos_1-obj.IntitialConditionsInfo.x_pos_0) + obj.IntitialConditionsInfo.x_pos_0;

            cLi_Neg   = obj.NegativeElectrode.Parameters.c_max .* x_neg;
            cLi_Pos   = obj.PositiveElectrode.Parameters.c_max .* x_pos;
            cLi_Elyte = 1000;

            initialstate.c_e=ones(gp.N_x_elyte,1).*cLi_Elyte;
            initialstate.c_s_neg=ones(gp.N_r_neg,gp.N_x_neg).*cLi_Neg;
            initialstate.c_s_pos=ones(gp.N_r_pos,gp.N_x_pos).*cLi_Pos;

            input.x_s_surf = initialstate.c_s_neg(1)/obj.components.NegativeElectrode.Parameters.c_max;
            input.x_e=1;
            input.T=300;
            Eeq_neg=obj.components.NegativeElectrode.Variables.E_eq([],obj.components.NegativeElectrode.Parameters,obj.components.NegativeElectrode.PhysicalConstants,obj.components.NegativeElectrode.Variables,input,[]);
            initialstate.DeltaPhi_neg=ones(gp.N_x_neg,1).*Eeq_neg;
            input.x_s_surf = initialstate.c_s_pos(1)/obj.components.PositiveElectrode.Parameters.c_max;
            input.x_e=1;
            input.T=300;
            Eeq_pos=obj.components.PositiveElectrode.Variables.E_eq([],obj.components.PositiveElectrode.Parameters,obj.components.PositiveElectrode.PhysicalConstants,obj.components.PositiveElectrode.Variables,input,[]);
            initialstate.DeltaPhi_pos=ones(gp.N_x_pos,1).*Eeq_pos;
            x0= obj.packState(initialstate);
        end
        function I = measureCurrent(obj, x, U, T_amb)
            state = obj.unpackState(x);
            gp = obj.gridProperties;
                % Get electrolyte properties from each component
                eps_e = [obj.components.NegativeElectrode.getElectrolyteProperties().eps_e;
                         obj.components.Separator.getElectrolyteProperties().eps_e;
                         obj.components.PositiveElectrode.getElectrolyteProperties().eps_e];
                beta  = [obj.components.NegativeElectrode.getElectrolyteProperties().beta;
                         obj.components.Separator.getElectrolyteProperties().beta;
                         obj.components.PositiveElectrode.getElectrolyteProperties().beta];
                u_elyte = [T_amb; eps_e; beta; zeros(gp.N_x_elyte,1); zeros(gp.N_x_elyte,1)];
            [phi_e, phi_s, ~] = obj.assembleAndSolveLinearSystem_CV(state, U, u_elyte);
            assembler = obj.components.NegativeElectrode.PDEs.solidPhasePotentialP2D_CV.Assembler;
            params = obj.components.NegativeElectrode.Parameters;
            PC = obj.components.NegativeElectrode.PhysicalConstants;
            variables = obj.components.NegativeElectrode.Variables;
            input = []; % If needed, pass input struct
            eq = obj.components.NegativeElectrode.PDEs.solidPhasePotentialP2D_CV.Equation;
            grid = obj.components.NegativeElectrode.gridSolidPotential;
            % Evaluate boundary fluxes (ql: left, qr: right)
            input.i = -U;
            [~, ~, ql, ~] = assembler.evaluateBoundaryStatesAndFluxes(phi_s(1:gp.N_x_neg,1), params, PC, variables, input, eq, grid);
            % The current is proportional to the left boundary flux (ql)
            % Multiply by electrode area if needed
            I = ql * obj.Parameters.A_cell.Value;
        end

        function U = measureVoltage(obj, x, I, T_amb)
            u.Value=I;
            u.T_amb=T_amb;
            state = obj.unpackState(x);
            gp = obj.gridProperties;
                % Get electrolyte properties from each component
                eps_e = [obj.components.NegativeElectrode.getElectrolyteProperties().eps_e;
                         obj.components.Separator.getElectrolyteProperties().eps_e;
                         obj.components.PositiveElectrode.getElectrolyteProperties().eps_e];
                beta  = [obj.components.NegativeElectrode.getElectrolyteProperties().beta;
                         obj.components.Separator.getElectrolyteProperties().beta;
                         obj.components.PositiveElectrode.getElectrolyteProperties().beta];
                u_elyte = [T_amb; eps_e; beta; zeros(gp.N_x_elyte,1); zeros(gp.N_x_elyte,1)];
            [phi_e, phi_s, ~] = obj.assembleAndSolveLinearSystem(state, u, u_elyte);
            percentpos=0.84;
            ref_position = obj.components.NegativeElectrode.Parameters.L_AM+obj.components.Separator.Parameters.L_SEP*percentpos;
            phi_ref = interp1(obj.Electrolyte.gridElectrolyte.centers, phi_e, ref_position, 'linear', 'extrap');
            U.Voltage = phi_s(end) - phi_s(1);
            U.Potential_NegativeElectrode = phi_s(1)- phi_ref;
            U.Potential_PositiveElectrode = phi_s(end)- phi_ref;

        end
        function U = measureVoltageWithVoltage(obj, x, Voltage, T_amb)
            U.Voltage=Voltage;
            state = obj.unpackState(x);
            gp = obj.gridProperties;
                % Get electrolyte properties from each component
                eps_e = [obj.components.NegativeElectrode.getElectrolyteProperties().eps_e;
                         obj.components.Separator.getElectrolyteProperties().eps_e;
                         obj.components.PositiveElectrode.getElectrolyteProperties().eps_e];
                beta  = [obj.components.NegativeElectrode.getElectrolyteProperties().beta;
                         obj.components.Separator.getElectrolyteProperties().beta;
                         obj.components.PositiveElectrode.getElectrolyteProperties().beta];
                u_elyte = [T_amb; eps_e; beta; zeros(gp.N_x_elyte,1); zeros(gp.N_x_elyte,1)];
            [phi_e, phi_s, ~] = obj.assembleAndSolveLinearSystem_CV(state, U.Voltage, u_elyte);
            percentpos=0.84;
            ref_position = obj.components.NegativeElectrode.Parameters.L_AM+obj.components.Separator.Parameters.L_SEP*percentpos;
            phi_ref = interp1(obj.Electrolyte.gridElectrolyte.centers, phi_e, ref_position, 'linear', 'extrap');
            %U.Voltage = phi_s(end) - phi_s(1);
            U.Potential_NegativeElectrode = phi_s(1)- phi_ref;
            U.Potential_PositiveElectrode = phi_s(end)- phi_ref;

        end

        function out = measure(obj, varargin)
            % TODO: Implement general measurement logic for P2D model
            % For now, return a placeholder or error
            error('measure not yet implemented.');
        end
        function dx = dxdt(obj, t, x, u, mode)
            T_amb = u.T_amb;
            % System-level mode logic: delegate to components dual dxdt interface
            state = obj.unpackState(x);
            gp = obj.gridProperties;
            % Get electrolyte properties from each component
            eps_e = [obj.components.NegativeElectrode.getElectrolyteProperties().eps_e;
                     obj.components.Separator.getElectrolyteProperties().eps_e;
                     obj.components.PositiveElectrode.getElectrolyteProperties().eps_e];
            beta  = [obj.components.NegativeElectrode.getElectrolyteProperties().beta;
                     obj.components.Separator.getElectrolyteProperties().beta;
                     obj.components.PositiveElectrode.getElectrolyteProperties().beta];
            u_elyte = [T_amb; eps_e; beta; zeros(gp.N_x_elyte,1); zeros(gp.N_x_elyte,1)];

            if nargin < 5 || strcmpi(mode, 'Current')
                [phi_e, phi_s, j] = obj.assembleAndSolveLinearSystem(state, u, u_elyte);
                % Preallocate dx
                dx = zeros(numel(x), 1);
                % Negative electrode
                x_neg = [x(obj.stateMap.c_s_neg(1):obj.stateMap.c_s_neg(end)); x(obj.stateMap.DeltaPhi_neg(1):obj.stateMap.DeltaPhi_neg(end))];
                x_e = state.c_e ./ obj.Electrolyte.Parameters.c_e0;
                u_neg = [j(1:gp.N_x_neg,1); x_e(1:gp.N_x_neg,1); T_amb];
                dx_neg = obj.components.NegativeElectrode.dxdt(t, real(x_neg), u_neg);
                % Positive electrode
                x_pos = [x(obj.stateMap.c_s_pos(1):obj.stateMap.c_s_pos(end)); x(obj.stateMap.DeltaPhi_pos(1):obj.stateMap.DeltaPhi_pos(end))];
                u_pos = [j(gp.N_x_elyte-gp.N_x_pos+1:gp.N_x_elyte,1); x_e(gp.N_x_elyte-gp.N_x_pos+1:gp.N_x_elyte,1); T_amb];
                dx_pos = obj.components.PositiveElectrode.dxdt(t, real(x_pos), u_pos);
                % Electrolyte
                x_elyte = x(obj.stateMap.c_e(1):obj.stateMap.c_e(end));
                dx_elyte = obj.components.Electrolyte.dxdt(t, x_elyte, u_elyte);
                % Assign to dx
                dx(obj.stateMap.c_s_neg(1):obj.stateMap.c_s_neg(end),1) = dx_neg(1:gp.N_x_neg*gp.N_r_neg,1);
                dx(obj.stateMap.DeltaPhi_neg(1):obj.stateMap.DeltaPhi_neg(end),1) = dx_neg(gp.N_x_neg*gp.N_r_neg+1:end,1);
                dx(obj.stateMap.c_s_pos(1):obj.stateMap.c_s_pos(end),1) = dx_pos(1:gp.N_x_pos*gp.N_r_pos,1);
                dx(obj.stateMap.DeltaPhi_pos(1):obj.stateMap.DeltaPhi_pos(end),1) = dx_pos(gp.N_x_pos*gp.N_r_pos+1:end,1);
                dx(obj.stateMap.c_e(1):obj.stateMap.c_e(end),1) = dx_elyte;
            elseif strcmpi(mode, 'Voltage')
                [phi_e, phi_s, j] = obj.assembleAndSolveLinearSystem_CV(state, u.Value, u_elyte);
                % Preallocate dx
                dx = zeros(numel(x), 1);
                % Negative electrode
                x_neg = [x(obj.stateMap.c_s_neg(1):obj.stateMap.c_s_neg(end)); x(obj.stateMap.DeltaPhi_neg(1):obj.stateMap.DeltaPhi_neg(end))];
                x_e = state.c_e ./ obj.Electrolyte.Parameters.c_e0;
                u_neg = [j(1:gp.N_x_neg,1); x_e(1:gp.N_x_neg,1); T_amb];
                dx_neg = obj.components.NegativeElectrode.dxdt(t, x_neg, u_neg);
                % Positive electrode
                x_pos = [x(obj.stateMap.c_s_pos(1):obj.stateMap.c_s_pos(end)); x(obj.stateMap.DeltaPhi_pos(1):obj.stateMap.DeltaPhi_pos(end))];
                u_pos = [j(gp.N_x_elyte-gp.N_x_pos+1:gp.N_x_elyte,1); x_e(gp.N_x_elyte-gp.N_x_pos+1:gp.N_x_elyte,1); T_amb];
                dx_pos = obj.components.PositiveElectrode.dxdt(t, x_pos, u_pos);
                % Electrolyte
                x_elyte = x(obj.stateMap.c_e(1):obj.stateMap.c_e(end));
                dx_elyte = obj.components.Electrolyte.dxdt(t, x_elyte, u_elyte);
                % Assign to dx
                dx(obj.stateMap.c_s_neg(1):obj.stateMap.c_s_neg(end),1) = dx_neg(1:gp.N_x_neg*gp.N_r_neg,1);
                dx(obj.stateMap.DeltaPhi_neg(1):obj.stateMap.DeltaPhi_neg(end),1) = dx_neg(gp.N_x_neg*gp.N_r_neg+1:end,1);
                dx(obj.stateMap.c_s_pos(1):obj.stateMap.c_s_pos(end),1) = dx_pos(1:gp.N_x_pos*gp.N_r_pos,1);
                dx(obj.stateMap.DeltaPhi_pos(1):obj.stateMap.DeltaPhi_pos(end),1) = dx_pos(gp.N_x_pos*gp.N_r_pos+1:end,1);
                dx(obj.stateMap.c_e(1):obj.stateMap.c_e(end),1) = dx_elyte;
            else
                error('P2DModel:dxdt', 'Unknown mode. Use ''Current'' or ''Voltage''.');
            end
        end
        function [phi_e, phi_s, j] = assembleAndSolveLinearSystem(obj, state, u,u_elyte)
            % Standard (CC) mode: assemble and solve using current as input
            inputCurrent=u.Value;
            gp = obj.gridProperties;
            if isscalar(inputCurrent)
                CurrentDensityAtBound = inputCurrent / (obj.Parameters.A_cell.Value);
            else
                CurrentDensityAtBound = inputCurrent;
            end
            [A_neg, b_neg] = obj.components.NegativeElectrode.assembleLinearSystem(CurrentDensityAtBound);
            [A_pos, b_pos] = obj.components.PositiveElectrode.assembleLinearSystem(-CurrentDensityAtBound);
            [A_elyte, b_eleyte] = obj.components.Electrolyte.assembleLinearSystem(state.c_e, u_elyte);
            deltaPhi = [state.DeltaPhi_neg; sparse(gp.N_x_sep,1); state.DeltaPhi_pos];
            [phi_e, phi_s, j] = obj.solveBlockSystem(A_neg, b_neg, A_pos, b_pos, A_elyte, b_eleyte, deltaPhi);
        end

        function [phi_e, phi_s, j] = assembleAndSolveLinearSystem_CV(obj, state, voltage,u_elyte)
            % CV mode: assemble and solve using voltage as input
            gp = obj.gridProperties;
            % Example: only negative electrode gets voltage, positive gets no input
            [A_neg, b_neg] = obj.components.NegativeElectrode.assembleLinearSystem_CV(-voltage);
            [A_pos, b_pos] = obj.components.PositiveElectrode.assembleLinearSystem_CV(0);
            [A_elyte, b_eleyte] = obj.components.Electrolyte.assembleLinearSystem_CV(state.c_e, u_elyte);
            deltaPhi = [state.DeltaPhi_neg; sparse(gp.N_x_sep,1); state.DeltaPhi_pos];
            [phi_e, phi_s, j] = obj.solveBlockSystem(A_neg, b_neg, A_pos, b_pos, A_elyte, b_eleyte, deltaPhi);
        end

        function [phi_e, phi_s, j] = solveBlockSystem(obj, A_neg, b_neg, A_pos, b_pos, A_elyte, b_eleyte, deltaPhi)
            % Shared block assembly and solution logic for both CC and CV modes
            gp = obj.gridProperties;
            A_solid = blkdiag(A_neg, sparse(gp.N_x_sep, gp.N_x_sep), A_pos);
            b_solid = [b_neg; sparse(gp.N_x_sep,1); b_pos];
            phi_e = (A_solid + A_elyte) \ (-b_eleyte - A_solid*deltaPhi - b_solid);
            phi_s = (A_solid + A_elyte) \ (-b_eleyte + A_elyte*deltaPhi - b_solid);
            j = A_elyte*phi_e + b_eleyte;
            %j2 = -A_solid*phi_s - b_solid;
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
        function [Re, Im] = measureImpedance(obj, freqs)
            % Not implemented
        end
        function obj = reInitializeGrid(obj, N_x_neg, N_x_pos, N_x_sep, N_r_neg, N_r_pos)
            % Reinitialize grids for all subcomponents based on updated parameters

            % Update Negative Electrode grid
            obj.components.NegativeElectrode.gridSolidPotential = Grid1D.equidistant(obj.components.NegativeElectrode.Parameters.L_AM, N_x_neg);
            obj.components.NegativeElectrode.gridSolidDiffusion = Grid1D.equalVolumeSphere(obj.components.NegativeElectrode.Parameters.R_AM, N_r_neg);
            obj.components.NegativeElectrode.gridProperties = struct('N_x', N_x_neg, 'N_r', N_r_neg);

            % Update Positive Electrode grid
            obj.components.PositiveElectrode.gridSolidPotential = Grid1D.equidistant(obj.components.PositiveElectrode.Parameters.L_AM, N_x_pos);
            obj.components.PositiveElectrode.gridSolidDiffusion = Grid1D.equalVolumeSphere(obj.components.PositiveElectrode.Parameters.R_AM, N_r_pos);
            obj.components.PositiveElectrode.gridProperties = struct('N_x', N_x_pos, 'N_r', N_r_pos);

            % Update Separator grid
            obj.components.Separator.gridSeparator = Grid1D.equidistant(obj.components.Separator.Parameters.L_SEP, N_x_sep);
            obj.components.Separator.N_x = N_x_sep;

            % Update Electrolyte grid
            boundsNeg = obj.components.NegativeElectrode.gridSolidPotential.bounds;
            boundsSep = obj.components.Separator.gridSeparator.bounds;
            boundsPos = obj.components.PositiveElectrode.gridSolidPotential.bounds;
            boundsJoint = [boundsNeg(1:end-1), boundsNeg(end)+boundsSep(1:end-1), boundsNeg(end)+boundsSep(end)+boundsPos];
            obj.components.Electrolyte.gridElectrolyte = Grid1D.fromBounds(boundsJoint);

            % Update grid properties in P2DBatteryModel
            obj.gridProperties.N_x_elyte = numel(obj.components.Electrolyte.gridElectrolyte.centers);
            obj.gridProperties.N_x_neg = N_x_neg;
            obj.gridProperties.N_r_neg = N_r_neg;
            obj.gridProperties.N_x_pos = N_x_pos;
            obj.gridProperties.N_r_pos = N_r_pos;
            obj.gridProperties.N_x_sep = N_x_sep;

            % Reinitialize state map
            obj.nextStateIdx = 1;
            obj.stateMap = struct();
            obj = obj.addStateToMap('c_e', [obj.gridProperties.N_x_elyte, 1]);
            obj = obj.addStateToMap('c_s_neg', [obj.gridProperties.N_r_neg, obj.gridProperties.N_x_neg]);
            obj = obj.addStateToMap('c_s_pos', [obj.gridProperties.N_r_pos, obj.gridProperties.N_x_pos]);
            obj = obj.addStateToMap('DeltaPhi_neg', [obj.gridProperties.N_x_neg, 1]);
            obj = obj.addStateToMap('DeltaPhi_pos', [obj.gridProperties.N_x_pos, 1]);

            % Update Negative Electrode state map
            obj.components.NegativeElectrode.nextStateIdx = 1;
            obj.components.NegativeElectrode.stateMap = struct();
            obj.components.NegativeElectrode = obj.components.NegativeElectrode.addStateToMap('c_s', [obj.components.NegativeElectrode.gridProperties.N_r, obj.components.NegativeElectrode.gridProperties.N_x]);
            obj.components.NegativeElectrode = obj.components.NegativeElectrode.addStateToMap('DeltaPhi', [obj.components.NegativeElectrode.gridProperties.N_x, 1]);

            % Update Positive Electrode state map
            obj.components.PositiveElectrode.nextStateIdx = 1;
            obj.components.PositiveElectrode.stateMap = struct();
            obj.components.PositiveElectrode = obj.components.PositiveElectrode.addStateToMap('c_s', [obj.components.PositiveElectrode.gridProperties.N_r, obj.components.PositiveElectrode.gridProperties.N_x]);
            obj.components.PositiveElectrode = obj.components.PositiveElectrode.addStateToMap('DeltaPhi', [obj.components.PositiveElectrode.gridProperties.N_x, 1]);

            % Update Separator state map
            obj.components.Separator.nextStateIdx = 1;
            obj.components.Separator.stateMap = struct();

            % Update Electrolyte state map
            obj.components.Electrolyte.nextStateIdx = 1;
            obj.components.Electrolyte.stateMap = struct();
            obj.components.Electrolyte = obj.components.Electrolyte.addStateToMap('c_e', [obj.gridProperties.N_x_elyte, 1]);

            % Update Negative Electrode input map
            obj.components.NegativeElectrode.nextInputIdx = 1;
            obj.components.NegativeElectrode.inputMap = struct();
            obj.components.NegativeElectrode = obj.components.NegativeElectrode.addInputToMap('j', [obj.components.NegativeElectrode.gridProperties.N_x, 1]);
            obj.components.NegativeElectrode = obj.components.NegativeElectrode.addInputToMap('x_e', [obj.components.NegativeElectrode.gridProperties.N_x, 1]);
            obj.components.NegativeElectrode = obj.components.NegativeElectrode.addInputToMap('T', [1, 1]);

            % Update Positive Electrode input map
            obj.components.PositiveElectrode.nextInputIdx = 1;
            obj.components.PositiveElectrode.inputMap = struct();
            obj.components.PositiveElectrode = obj.components.PositiveElectrode.addInputToMap('j', [obj.components.PositiveElectrode.gridProperties.N_x, 1]);
            obj.components.PositiveElectrode = obj.components.PositiveElectrode.addInputToMap('x_e', [obj.components.PositiveElectrode.gridProperties.N_x, 1]);
            obj.components.PositiveElectrode = obj.components.PositiveElectrode.addInputToMap('T', [1, 1]);


            % Update Electrolyte input map
            obj.components.Electrolyte.nextInputIdx = 1;
            obj.components.Electrolyte.inputMap = struct();
            obj.components.Electrolyte = obj.components.Electrolyte.addInputToMap('T', [1, 1]);
            obj.components.Electrolyte = obj.components.Electrolyte.addInputToMap('eps_e', [obj.gridProperties.N_x_elyte, 1]);
            obj.components.Electrolyte = obj.components.Electrolyte.addInputToMap('beta', [obj.gridProperties.N_x_elyte, 1]);
            obj.components.Electrolyte = obj.components.Electrolyte.addInputToMap('j_Li', [obj.gridProperties.N_x_elyte, 1]);
            obj.components.Electrolyte = obj.components.Electrolyte.addInputToMap('phi_e', [obj.gridProperties.N_x_elyte, 1]);
        end

    end
        methods (Access = private)
        function obj = addStateToMap(obj, name, shape)
            % if ~isfield(obj, 'nextStateIdx') || isempty(obj.nextStateIdx)
            %     obj.nextStateIdx = 1;
            % end
            sz = prod(shape);
            idx = reshape(obj.nextStateIdx:(obj.nextStateIdx+sz-1), shape);
            obj.stateMap.(name) = idx;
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

classdef DiscretizedResistorComponent < StationaryPDEModelBase
    % DiscretizedResistorComponent: Stationary resistor component using finite volume discretization
    properties
        grid    % Grid1D object
        parameters   % backing property for Parameters
        variables    % backing property for Variables
        physicalConstants % backing property for PhysicalConstants
        PDEs % struct of PDEWithAssembler objects
    end
    properties (Dependent)
        Parameters
        Variables
        PhysicalConstants
    end
    methods
        function obj = DiscretizedResistorComponent(params, grid)
            if nargin > 0
                obj.parameters = params;
                obj.grid = grid;
                eq1 = EquationLibrary.solidPhasePotentialPotentiastatic();
                eq2 = EquationLibrary.solidPhasePotentialGalvanostatic();
                obj.PDEs.SolidPhasePotentialPotentiostatic = PDEWithAssembler(eq1);
                obj.PDEs.solidPhasePotentialGalvanostatic = PDEWithAssembler(eq2);
            end
        end
        function val = get.Parameters(obj)
            val = obj.parameters;
        end
        function val = get.Variables(obj)
            if isempty(obj.variables)
                val = struct();
            else
                val = obj.variables;
            end
        end
        function val = get.PhysicalConstants(obj)
            if isempty(obj.physicalConstants_)
                val = struct();
            else
                val = obj.physicalConstants;
            end
        end

        function y = measure(obj, x, u)
            % Measure voltage and current based on the input
            [I, deltaV] = obj.solveForCurrentGivenVoltage(u);
            y.Voltage = deltaV;
            y.Current = I;
        end
        function U = measureVoltage(obj, I)
            % Returns the voltage for the given current
            input.I = I;
            pde = obj.PDEs.solidPhasePotentialGalvanostatic;
            [phi, U, ~, Iout, ~] = obj.solveStationarySystem(obj.Parameters, input, pde, obj.grid);
        end
        function I = measureCurrent(obj, U)
            % Returns the current for the given voltage
            input.U = U;
            pde = obj.PDEs.SolidPhasePotentialPotentiostatic;
            [phi, ~, ~, I, ~] = obj.solveStationarySystem(obj.Parameters, input, pde, obj.grid);
        end
        function [x, xl, xr, ql, qr] = solveStationarySystem(obj, params, input, pdeWithAssembler, grid)
            % Assemble and solve the stationary system, then evaluate BCs/fluxes
            [A, b] = pdeWithAssembler.Assembler.assembleLinearSystem(params, input, pdeWithAssembler.Equation, grid);
            x = -A \ b;
            [xl, xr, ql, qr] = pdeWithAssembler.Assembler.evaluateBoundaryStatesAndFluxes(x, params, input, pdeWithAssembler.Equation, grid);
        end
    end
end

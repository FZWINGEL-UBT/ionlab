classdef SphericalDiffusionComponent < DynamicPDEModelBase
    % SphericalDiffusionComponent: Dynamic 1D spherical diffusion using finite volume discretization
    properties
        grid    % Grid1D object
        Parameters   % Struct or object containing model parameters
        Variables    % Struct or object containing model variables (states, algebraic, etc.)
        Equations
        PhysicalConstants % Struct or object containing physical constants (e.g., F, R, T)
        PDEs % struct of PDEWithAssembler objects
    end
    methods
        function obj = SphericalDiffusionComponent(params, grid)
            obj.Parameters = params;
            obj.grid = grid;
            Equations.diffusion = EquationLibrary.diffusionSpherical1D_Dirichlet();
            obj.PDEs.diffusion = PDEWithAssembler( Equations.diffusion );
        end
        function x0 = getInitialState(obj)
            % Initial concentration profile (e.g., all zeros)
            x0 = zeros(numel(obj.grid.centers), 1);
        end
        function dx = dxdt(obj, t, x, u)
            % Accept input u as a struct (even if unused)
            if nargin < 4 || isempty(u)
                u = struct();
            end
            % Use the assembler from the PDEWithAssembler object
            pde = obj.PDEs.diffusion;
            input.u=u;
            [M, A, b] = pde.Assembler.assembleODESystem(x, obj.Parameters,obj.PhysicalConstants,obj.Variables, input, pde.Equation, obj.grid);
            dx = M \ (A * x + b);
        end
        function y = measure(obj, x, u)
            % Return the current concentration profile
            y = x;
        end
    end
end

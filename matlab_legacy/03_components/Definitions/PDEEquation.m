classdef PDEEquation
    % PDEEquation: Represents a PDE problem with separate expressions for coefficients, source, BCs, and (optionally) mass and state
    properties
        CoefficientExpr   % Function handle for the coefficient (e.g., sigma(x, ...))
        SourceExpr        % Function handle for the source term (e.g., f(x, ...))
        MassExpr          % (Optional) Function handle for the mass term (e.g., m(x, ...)), empty for stationary PDEs
        BC_left           % Function handle for the left boundary condition
        BC_right          % Function handle for the right boundary condition
        Variables         % Cell array of variable names involved
        Parameters        % Cell array of parameter names involved (model parameters)
        PhysicalConstants % Cell array of physical constant names involved
        State             % (Optional) Cell array of state variable names (for dynamic PDEs)
        Description       % String or LaTeX description
        Type              % 'PDE', 'stationary', etc.
        Metadata          % Struct with grid, domain, discretization info, etc.
    end
    methods
        function obj = PDEEquation(coeff, source, bc_left, bc_right, vars, params, desc, type, metadata, mass, state, PC)
            % Constructor for PDEEquation
            obj.CoefficientExpr = coeff;
            obj.SourceExpr = source;
            obj.BC_left = bc_left;
            obj.BC_right = bc_right;
            obj.Variables = vars;
            obj.Parameters = params;
            if nargin > 11 && ~isempty(PC)
                obj.PhysicalConstants = PC;
            elseif nargin > 8 && isfield(metadata, 'PhysicalConstants')
                obj.PhysicalConstants = metadata.PhysicalConstants;
            else
                obj.PhysicalConstants = {};
            end
            if nargin > 9 && ~isempty(mass)
                obj.MassExpr = mass;
            else
                obj.MassExpr = [];
            end
            if nargin > 10 && ~isempty(state)
                obj.State = state;
            else
                obj.State = {};
            end
            if nargin > 6, obj.Description = desc; else, obj.Description = ''; end
            if nargin > 7, obj.Type = type; else, obj.Type = 'PDE'; end
            if nargin > 8, obj.Metadata = metadata; else, obj.Metadata = struct(); end
        end
    end
end

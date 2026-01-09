classdef Equation
    % Equation: Represents a mathematical equation in the model
    properties
        Expression      % Function handle, symbolic, or string representing the equation
        Variables       % Cell array of variable names involved
        Parameters      % Cell array of parameter names involved (model parameters)
        PhysicalConstants % Cell array of physical constant names involved
        Description     % String or LaTeX description of the equation
        Type            % Type of equation: 'algebraic', 'ODE', 'constraint', 'PDE', etc.
        Metadata        % Struct or object with additional info (e.g., domain, BCs, discretization)
    end
    methods
        function obj = Equation(expr, vars, params, desc, type, metadata, PC)
            % Constructor for Equation
            % expr: function handle, symbolic, or string
            % vars: cell array of variable names
            % params: cell array of parameter names (model parameters)
            % desc: string or LaTeX description
            % type: 'algebraic', 'ODE', 'constraint', 'PDE', etc.
            % metadata: struct or object with PDE/discretization info (optional)
            % PC: cell array of physical constant names (optional)
            if nargin > 0
                obj.Expression = expr;
                obj.Variables = vars;
                obj.Parameters = params;
                if nargin > 6 && ~isempty(PC)
                    obj.PhysicalConstants = PC;
                elseif nargin > 5 && isfield(metadata, 'PhysicalConstants')
                    obj.PhysicalConstants = metadata.PhysicalConstants;
                else
                    obj.PhysicalConstants = {};
                end
                obj.Description = desc;
                obj.Type = type;
                if nargin > 5
                    obj.Metadata = metadata;
                else
                    obj.Metadata = struct();
                end
            end
        end
    end
end

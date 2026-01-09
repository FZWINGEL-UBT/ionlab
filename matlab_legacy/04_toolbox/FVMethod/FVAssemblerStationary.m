classdef (Abstract) FVAssemblerStationary
    % FVAssemblerStationary: Abstract base class for stationary FV system assembly
    methods (Abstract)
        [A, b] = assembleLinearSystem(obj, params, input, eq, grid)
        [xl, xr, ql, qr] = evaluateBoundaryStatesAndFluxes(obj, x, params, input, eq, grid)
    end
end

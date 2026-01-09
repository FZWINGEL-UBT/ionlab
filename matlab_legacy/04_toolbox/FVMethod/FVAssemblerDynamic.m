classdef (Abstract) FVAssemblerDynamic
    % FVAssemblerDynamic: Abstract base class for dynamic FV system assembly
    methods (Abstract)
        [M, A, b] = assembleODESystem(obj, x, params, input, eq, grid)
        [xl, xr, ql, qr] = evaluateBoundaryStatesAndFluxes(obj, x, params, input, eq, grid)
    end
end

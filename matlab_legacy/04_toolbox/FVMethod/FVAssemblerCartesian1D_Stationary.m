classdef FVAssemblerCartesian1D_Stationary < FVAssemblerStationary
    % FVAssemblerCartesian1D_Stationary: FV assembly for stationary (algebraic) 1D Cartesian systems
    methods
        function [A, b] = assembleLinearSystem(obj,params, PC, variables, input, eq, grid)
            % FV logic for stationary system (from StationaryPDEModelBase)
            N = numel(grid.centers);
            dx = grid.dx;
            deltax=grid.deltax;
            CoefFun = eq.CoefficientExpr;
            SourceFun = eq.SourceExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            sigma = arrayfun(@(i) CoefFun([],params, PC, variables, input, i), 1:N);
            source = arrayfun(@(i) SourceFun([],params, PC, variables, input, i), 1:N);
            beta = (grid.bounds(2:end-1)-grid.centers(1:end-1))./dx(2:end-1);
            sigma_interface = [sigma(1),sigma(1:end-1).*beta+sigma(2:end).*(1-beta),sigma(end)];
            aw  = sigma_interface(1:end-1) ./ (dx(1:end-1).*deltax);
            ae  = sigma_interface(2:end) ./ (dx(2:end).*deltax);
            ap = aw + ae;
            A = spdiags([[aw(2:end),0]' -ap' [0,ae(1:end-1)]'], -1:1, N, N);
            b = source(:);
            leftValue = BC_left(params, PC, variables, input);
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                b(1) = b(1) + (sigma_interface(1)/(deltax(1)*dx(1)))*leftValue;
                A(1,1) = -ae(1) - (sigma_interface(1)/(deltax(1)*dx(1)));
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                b(1) = b(1) + leftValue/grid.deltax(1);
                A(1,1) = -A(1,2);
            else
                error('Unknown left BC type');
            end
            rightValue = BC_right(params,PC, variables, input);
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                b(N) = b(N) + (sigma_interface(N)/(deltax(N)*dx(N+1)))*rightValue;
                A(N,N) = -aw(end) - (sigma_interface(N)/(deltax(N)*dx(N+1)));
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                b(N) = b(N) + rightValue/grid.deltax(end);
                A(N,N) = -A(N,N-1);
            else
                error('Unknown right BC type');
            end
        end
        function [xl, xr, ql, qr] = evaluateBoundaryStatesAndFluxes(obj, x, params,PC,variables, input, eq, grid)
            % Same as in FVAssemblerCartesian1D
            CoefFun = eq.CoefficientExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                xl = BC_left(params,PC,variables, input);
                ql = CoefFun([],params,PC,variables, input, 1) * (xl - x(1)) / (grid.dx(1));
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                ql = BC_left(params,PC,variables, input);
                xl = ql * grid.dx(1) / CoefFun([],params,PC,variables, input, 1) + x(1);
            else
                xl = NaN; ql = NaN;
            end
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                xr = BC_right(params,PC,variables, input);
                qr = CoefFun([],params,PC,variables, input, numel(x)) * (x(end) - xr) / grid.dx(end);
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                qr = BC_right(params,PC,variables, input);
                xr = qr * grid.dx(end) / CoefFun([],params,PC,variables, input,numel(x)) + x(end);
            else
                xr = NaN; qr = NaN;
            end
        end
    end
end

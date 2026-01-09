classdef FVAssemblerCartesian1D < FVAssembler
    % FVAssemblerCartesian1D: FV assembly for 1D Cartesian grids
    methods
        function [A, b] = assembleLinearSystem(obj, params, input, eq, grid)
            % Direct port of your current FV logic for Cartesian 1D
            N = numel(grid.centers);
            dx = grid.dx;
            CoefFun = eq.CoefficientExpr;
            SourceFun = eq.SourceExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            sigma = arrayfun(@(i) CoefFun(params, input, i), 1:N);
            source = arrayfun(@(i) SourceFun(params, input, i), 1:N);
            beta = (grid.bounds(2:end-1)-grid.centers(1:end-1))./dx(2:end-1);
            sigma_interface = [sigma(1),sigma(1:end-1).*beta+sigma(2:end).*(1-beta),sigma(end)];
            aw  = sigma_interface(1:end-1) ./ dx(1:end-1);
            ae  = sigma_interface(2:end) ./ dx(2:end);
            ap = aw + ae;
            A = spdiags([[aw(2:end),0]' -ap' [0,ae(1:end-1)]'], -1:1, N, N);
            b = source(:);
            leftValue = BC_left(params, input);
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                b(1) = b(1) + (sigma_interface(1)/dx(1))*leftValue;
                A(1,1) = -ae(1) - (sigma_interface(1)/dx(1));
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                b(1) = b(1) + leftValue;
                A(1,1) = -A(1,2);
            else
                error('Unknown left BC type');
            end
            rightValue = BC_right(params, input);
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                b(N) = b(N) + (sigma_interface(N)/dx(N+1))*rightValue;
                A(N,N) = -aw(end) - (sigma_interface(N)/dx(N+1));
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                b(N) = b(N) + rightValue;
                A(N,N) = -A(N,N-1);
            else
                error('Unknown right BC type');
            end
        end
        
        function [xl, xr, ql, qr] = evaluateBoundaryStatesAndFluxes(obj, x, params, input, eq, grid)
            % Evaluate boundary values and fluxes for FV 1D Cartesian
            CoefFun = eq.CoefficientExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                xl = BC_left(params, input);
                ql = CoefFun(x, params, input, 1) * (xl - x(1)) / grid.dx(1);
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                ql = BC_left(params, input);
                xl = ql * grid.dx(1) / CoefFun(x, params, input, 1) + x(1);
            else
                xl = NaN; ql = NaN;
            end
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                xr = BC_right(params, input);
                qr = CoefFun(x, params, input, numel(x)) * (x(end) - xr) / grid.dx(end);
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                qr = BC_right(params, input);
                xr = qr * grid.dx(end) / CoefFun(x, params, input, numel(x)) + x(end);
            else
                xr = NaN; qr = NaN;
            end
        end
    end
end

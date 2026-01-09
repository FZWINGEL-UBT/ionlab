classdef FVAssemblerCartesian1D_Dynamic < FVAssemblerDynamic
    % FVAssemblerCartesian1D_Dynamic: FV assembly for dynamic (time-dependent) 1D Cartesian systems
    methods
        function [M, A, b] = assembleODESystem(obj, x, params,PC,variables,input, eq, grid)
            % FV logic for dynamic system (from DynamicPDEModelBase)
            N = numel(grid.centers);
            dx_grid = grid.dx;
            deltax_grid = grid.deltax;
            CoefFun = eq.CoefficientExpr;
            MassFun = eq.MassExpr;
            SourceFun = eq.SourceExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            sigma = arrayfun(@(i) CoefFun(x, params,PC,variables, input, i), 1:N);
            if isempty(MassFun)
                m = ones(1,N);
            else
                m = arrayfun(@(i) MassFun(x, params,PC,variables, input, i), 1:N);
            end
            source = arrayfun(@(i) SourceFun(x, params,PC,variables, input, i), 1:N);
            beta = (grid.bounds(2:end-1)-grid.centers(1:end-1))./dx_grid(2:end-1);
            sigma_interface = [sigma(1),sigma(1:end-1).*beta+sigma(2:end).*(1-beta),sigma(end)];
            aw  = sigma_interface(1:end-1) ./ (dx_grid(1:end-1).*deltax_grid);
            ae  = sigma_interface(2:end) ./ (dx_grid(2:end).*deltax_grid);
            ap = aw + ae;
            A = spdiags([[aw(2:end),0]' -ap' [0,ae(1:end-1)]'], -1:1, N, N);
            b = source(:);
            M = spdiags(m(:), 0, N, N);
            leftValue = BC_left(params,PC,variables, input);
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                b(1) = b(1) + (sigma_interface(1)/(deltax_grid(1)*dx_grid(1)))*leftValue;
                A(1,1) = -ae(1) - (sigma_interface(1)/(deltax_grid(1)*dx_grid(1)));
                M(1,1) = 1; M(1,2:end) = 0;
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                b(1) = b(1) + leftValue;
                A(1,1) = -A(1,2);
            else
                error('Unknown left BC type');
            end
            rightValue = BC_right(params,PC,variables, input);
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                b(N) = b(N) + (sigma_interface(N)/(deltax_grid(N)*dx_grid(N+1)))*rightValue;
                A(N,N) = -aw(end) - (sigma_interface(N)/(deltax_grid(N)*dx_grid(N+1)));
                M(N,N) = 1; M(N,1:N-1) = 0;
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                b(N) = b(N) + rightValue;
                A(N,N) = -A(N,N-1);
            else
                error('Unknown right BC type');
            end
        end
        function [xl, xr, ql, qr] = evaluateBoundaryStatesAndFluxes(obj, x, params,PC,variables, input, eq, grid)
            % Same as in FVAssemblerCartesian1D, but with state-dependent coefficients
            CoefFun = eq.CoefficientExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                xl = BC_left(params,PC,variables, input);
                ql = CoefFun(x, params,PC,variables, input, 1) * (xl - x(1)) / grid.dx(1);
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                ql = BC_left(params,PC,variables, input);
                xl = ql * grid.dx(1) / CoefFun(x, params,PC,variables, input, 1) + x(1);
            else
                xl = NaN; ql = NaN;
            end
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                xr = BC_right(params,PC,variables, input);
                qr = CoefFun(x, params,PC,variables, input, numel(x)) * (x(end) - xr) / grid.dx(end);
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                qr = BC_right(params,PC,variables, input);
                xr = qr * grid.dx(end) / CoefFun(x, params,PC,variables, input, numel(x)) + x(end);
            else
                xr = NaN; qr = NaN;
            end
        end
    end
end

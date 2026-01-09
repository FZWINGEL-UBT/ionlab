classdef FVAssemblerSpherical1D_Dynamic < FVAssemblerDynamic
    % FVAssemblerSpherical1D_Dynamic: FV assembly for dynamic (time-dependent) 1D spherical systems
    methods
        function [M, A, b] = assembleODESystem(obj, x, params,PC,variables, input, eq, grid)
            % FV logic for dynamic system in spherical coordinates
            N = numel(grid.centers);
            dx = grid.dx;
            r = grid.centers; % radial positions
            r_bounds = grid.bounds;
            CoefFun = eq.CoefficientExpr;
            MassFun = eq.MassExpr;
            SourceFun = eq.SourceExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            % Evaluate coefficients at cell centers (state-dependent)
            D = arrayfun(@(i) CoefFun(x, params,PC,variables, input, i), 1:N);
            if isempty(MassFun)
                m = ones(1,N);
            else
                m = arrayfun(@(i) MassFun(x, params,PC,variables, input, i), 1:N);
            end
            source = arrayfun(@(i) SourceFun(x, params,PC,variables, input, i), 1:N);
            % Spherical FV assembly
            r_w = r_bounds(1:end-1); % left faces
            r_e = r_bounds(2:end);   % right faces
            V = (4/3)*pi*(r_e.^3 - r_w.^3); % cell volumes
            A_w = 4*pi*r_w.^2; % left face areas
            A_e = 4*pi*r_e.^2; % right face areas
            delta_left=r-r_w;
            delta_right=r_e-r;
            beta_left=delta_left(2:end)./(delta_left(2:end)+delta_right(1:end-1));
            beta_right=delta_right(2:end)./(delta_left(2:end)+delta_right(1:end-1));
            D_bound = [D(1),D(1:end-1).*beta_left+D(2:end).*beta_right,D(end)];
            aw=D_bound(1:end-1).*A_w./[r-[0,r(1:end-1)]];
            ae=D_bound(2:end).*A_e./[[r(2:end),r_e(end)]-r];
            %D_w = [D(1), D(1:end-1)];
            %D_e = [D(2:end), D(end)];
            %aw = D_w .* A_w ./ (r(1:N) - r_w);
            %ae = D_e .* A_e ./ (r_e - r(1:N));
            ap = aw + ae;
            A = spdiags([[aw(2:end),0]' -ap' [0,ae(1:end-1)]'], -1:1, N, N);%'
            b = source(:) .* V(:);
            M = spdiags(m(:) .* V(:), 0, N, N);
            % Boundary conditions
            leftValue = BC_left(params,PC,variables, input);
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                r_w_bound=r(1)/2;
                A_w_bound=4*pi*r_w_bound.^2;
                aw_bound=D_w(1)*A_w_bound/(r(1));
                b(1) = b(1) + aw_bound*leftValue;
                A(1,1) = -ae(1) - aw_bound;
               % M(1,1) = 1; M(1,2:end) = 0;
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                b(1) = b(1) + leftValue * A_w(1);
                A(1,1) = -A(1,2);
            else
                error('Unknown left BC type');
            end
            rightValue = BC_right(params,PC,variables, input);
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                r_e_bound = (r(end)+r_e(end))/2;
                A_e_bound=4*pi*r_e_bound.^2;
                ae_bound=D_e(end)*A_e_bound/(r_e(end)-r(end));
                b(N) = b(N) + ae_bound*rightValue;
                A(N,N) = -aw(end) - ae_bound;
                %M(N,N) = 1; M(N,1:N-1) = 0;
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                b(N) = b(N) + rightValue * A_e(end);
                A(N,N) = -A(N,N-1);
            else
                error('Unknown right BC type');
            end
        end
        function [xl, xr, ql, qr] = evaluateBoundaryStatesAndFluxes(obj, x, params,PC, input, eq, grid)
            % Evaluate boundary values and fluxes for FV 1D Spherical
            CoefFun = eq.CoefficientExpr;
            BC_left = eq.BC_left;
            BC_right = eq.BC_right;
            r = grid.centers;
            dx = grid.dx;
            if strcmpi(eq.Metadata.BC_left, 'Dirichlet')
                xl = BC_left(params,PC, input);
                ql = CoefFun(x, params,PC, input, 1) * (xl - x(1)) / dx(1);
            elseif strcmpi(eq.Metadata.BC_left, 'Neumann')
                ql = BC_left(params,PC, input);
                xl = ql * dx(1) / CoefFun(x, params,PC, input, 1) + x(1);
            else
                xl = NaN; ql = NaN;
            end
            if strcmpi(eq.Metadata.BC_right, 'Dirichlet')
                xr = BC_right(params,PC, input);
                qr = CoefFun(x, params,PC, input, numel(x)) * (x(end) - xr) / dx(end);
            elseif strcmpi(eq.Metadata.BC_right, 'Neumann')
                qr = BC_right(params,PC, input);
                xr = qr * dx(end) / CoefFun(x, params,PC, input, numel(x)) + x(end);
            else
                xr = NaN; qr = NaN;
            end
        end
    end
end

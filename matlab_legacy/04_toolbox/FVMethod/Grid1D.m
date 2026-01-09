classdef Grid1D
    % Grid1D: Utility class for 1D grid generation (equidistant, nonuniform, radial, etc.)
    properties
        bounds      % Node positions (1 x N+1)
        centers     % Cell centers (1 x N)
        deltax      % Cell widths (1 x N)
        dx          % Distance array for FV (1 x N)
        type        % String describing grid type
        params      % Struct with grid parameters (e.g., L, N, etc.)
    end
    methods (Static)
        function grid = equidistant(L, N)
            % Equidistant grid on [0, L] with N cells
            bounds = linspace(0, L, N+1);
            centers = (bounds(1:end-1) + bounds(2:end))/2;
            deltax = bounds(2:end) - bounds(1:end-1);
            dx = [centers, L] - [0, centers];
            grid = Grid1D;
            grid.bounds = bounds;
            grid.centers = centers;
            grid.deltax = deltax;
            grid.dx = dx;
            grid.type = 'equidistant';
            grid.params = struct('L', L, 'N', N);
        end
        function grid = radial(r_min, r_max, N)
            % Radial grid from r_min to r_max with N cells (log spacing)
            bounds = logspace(log10(r_min), log10(r_max), N+1);
            centers = (bounds(1:end-1) + bounds(2:end))/2;
            deltax = bounds(2:end) - bounds(1:end-1);
            dx = [centers, r_max] - [r_min, centers];
            grid = Grid1D;
            grid.bounds = bounds;
            grid.centers = centers;
            grid.deltax = deltax;
            grid.dx = dx;
            grid.type = 'radial-log';
            grid.params = struct('r_min', r_min, 'r_max', r_max, 'N', N);
        end
        function grid = custom(bounds)
            % Custom grid from user-supplied node positions
            N = numel(bounds) - 1;
            centers = (bounds(1:end-1) + bounds(2:end))/2;
            deltax = bounds(2:end) - bounds(1:end-1);
            dx = [centers, bounds(end)] - [bounds(1), centers];
            grid = Grid1D;
            grid.bounds = bounds;
            grid.centers = centers;
            grid.deltax = deltax;
            grid.dx = dx;
            grid.type = 'custom';
            grid.params = struct('bounds', bounds);
        end
        function grid = fromBounds(bounds)
            % Create a Grid1D object from a vector of cell edge positions (bounds)
            N = numel(bounds) - 1;
            centers = (bounds(1:end-1) + bounds(2:end))/2;
            deltax = bounds(2:end) - bounds(1:end-1);
            dx = [centers, bounds(end)] - [bounds(1), centers];
            grid = Grid1D;
            grid.bounds = bounds;
            grid.centers = centers;
            grid.deltax = deltax;
            grid.dx = dx;
            grid.type = 'fromBounds';
            grid.params = struct('bounds', bounds);
        end
        function grid = geometric(L, N, r)
            % Geometric grid on [0, L] with N cells
            % The length of each cell decreases geometrically
            
            if r <= 0 || r >= 1
                error('Ratio r must be between 0 and 1 (exclusive).');
            end
            
            % Generate a geometric series
            lengths = r.^(0:N-1); % Geometric progression
            lengths = lengths / sum(lengths) * L; % Normalize to sum up to L
            
            % Compute bounds and centers
            bounds = [0, cumsum(lengths)];
            centers = (bounds(1:end-1) + bounds(2:end)) / 2;
            deltax = bounds(2:end) - bounds(1:end-1);
            dx = [centers, L] - [0, centers];
            
            % Create the grid object
            grid = Grid1D;
            grid.bounds = bounds;
            grid.centers = centers;
            grid.deltax = deltax;
            grid.dx = dx;
            grid.type = 'geometric';
            grid.params = struct('L', L, 'N', N, 'ratio', r);
        end
        function grid = equalVolumeSphere(R, N)
            % Equal-volume radial grid for a sphere
            % The spacing decreases outward to maintain equal shell volumes

            % Calculate radial positions for equal-volume shells
            bounds = ((0:N) * R^3 / N).^(1/3);
            centers = (bounds(1:end-1) + bounds(2:end)) / 2;
            deltax = bounds(2:end) - bounds(1:end-1);
            dx = [centers, R] - [0, centers];

            % Create the grid object
            grid = Grid1D;
            grid.bounds = bounds;
            grid.centers = centers;
            grid.deltax = deltax;
            grid.dx = dx;
            grid.type = 'equalVolumeSphere';
            grid.params = struct('R', R, 'N', N);
        end
    end
end

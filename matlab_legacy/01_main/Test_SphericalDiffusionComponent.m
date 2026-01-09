% Test_SphericalDiffusionComponent.m
% Example usage and validation of SphericalDiffusionComponent with ode15s
clear all 
close all
% Set up grid (radial, from r=0 to r=R)
N = 40;
R = 1;
grid = Grid1D.equidistant(R, N); % Assumes Grid1D supports radial grids

% Set up parameters (Dirichlet BCs)
params.D = 50;      % Diffusion coefficient
params.c1 = 2;     % Dirichlet BC at r=0 (center)
params.c2 = 1;    % Dirichlet BC at r=R (surface)

% Create component
comp = SphericalDiffusionComponent(params, grid);

% Initial state
x0 = comp.getInitialState();

% Time span (long time for steady-state)
tspan = [0 200];

% Solve using ode15s
[t, X] = ode15s(@(t, x) comp.dxdt(t, x, []), tspan, x0);

% Analytical steady-state solution: c(r) = c2 + (c0 - c2) * (1 - r^3 / R^3)
steady_state = ((params.c1-params.c2)/R)*(1-grid.centers/R)+params.c2;

% Plot results: concentration profiles at selected times
figure;
plot(grid.centers, X(1,:), '-k', 'DisplayName', sprintf('t = %.2f', t(1)));
hold on;
for k = round(linspace(2, length(t), 6))
    plot(grid.centers, X(k,:), 'DisplayName', sprintf('t = %.2f', t(k)));
end
plot(grid.centers, steady_state, 'r--', 'LineWidth', 2, 'DisplayName', 'Analytical steady-state');
hold off;
xlabel('r'); ylabel('Concentration');
title('1D Spherical Diffusion: Numerical vs Analytical Steady-State');
legend show;
grid on;

% Compute and display relative L2 error at final time
num_final = X(end,:);
err = norm(num_final - steady_state, 2) / norm(steady_state, 2);
fprintf('Relative L2 error at final time: %.2e\n', err);

% Diagnostic: print grid centers and value at r=0 at final time
fprintf('Grid centers (first 5): %s\n', mat2str(grid.centers(1:min(5,end)), 4));
fprintf('Value at r=0 (center node) at final time: %.4f (should be %.4f)\n', num_final(1), params.c1);

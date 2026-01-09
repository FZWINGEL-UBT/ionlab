% Test_DiffusionComponent.m
% Example usage of DiffusionComponent with ode15s

% Set up grid
N = 40;
L = 1;
grid = Grid1D.equidistant(L, N);

% Set up parameters
params.D = 2;      % Diffusion coefficient
params.c1 = 1;     % Left Dirichlet BC
params.c2 = 0;     % Right Dirichlet BC

% Create component
comp = DiffusionComponent(params, grid);

% Initial state
x0 = comp.getInitialState();

% Time span
tspan = [0 100];

% Solve using ode15s
[t, X] = ode15s(@(t, x) comp.dxdt(t, x, []), tspan, x0);

% Plot results
figure;
plot(grid.centers, X(1,:), '-k', 'DisplayName', sprintf('t = %.2f', t(1)));
hold on;
for k = round(linspace(2, length(t), 6))
    plot(grid.centers, X(k,:), 'DisplayName', sprintf('t = %.2f', t(k)));
end
hold off;
xlabel('x'); ylabel('Concentration');
title('1D Spherical Diffusion: Numerical vs Analytical Steady-State');
legend show;
grid on;

% Usage example for the Equation class with evaluateWithModel

% Import classes (assume they are on the MATLAB path)
% Number, Equation

% Define model parameters and variables as struct of Number objects
model.Parameters.R = Number(10, 'parameter', 'Ohm', 'R', 'double');
model.Variables.I = Number(2, 'variable', 'A', 'I', 'double');

% Define the equation U = R * I
eqn = Equation(@(R, I) R * I, {'I'}, {'R'}, 'U = R \cdot I', 'algebraic');

% Evaluate the equation using the model
U = eqn.evaluateWithModel(model);

disp(['Calculated voltage U: ', num2str(U), ' V']);

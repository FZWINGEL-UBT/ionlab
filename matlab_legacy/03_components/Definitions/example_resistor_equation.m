% Example: Algebraic equation for a resistor (Ohm's Law)
% U = R * I
% or alternatively I = U / R

% Equation for U = R * I
resistor_eqn_U = Equation(@(R, I) R * I, {'R', 'I'}, {'R'}, 'U = R \cdot I', 'algebraic');

% Equation for I = U / R
resistor_eqn_I = Equation(@(U, R) U / R, {'U', 'R'}, {'R'}, 'I = \frac{U}{R}', 'algebraic');

classdef PhysicalConstants
    % PhysicalConstants: Collection of common physical constants as Number objects
    properties (Constant)
        F = Number(96485.33212, 'constant', 'C/mol', 'F', 'double');      % Faraday constant
        R = Number(8.314462618, 'constant', 'J/(mol*K)', 'R', 'double'); % Gas constant
        T0 = Number(298.15, 'constant', 'K', 'T_0', 'double');           % Standard temperature
        NA = Number(6.02214076e23, 'constant', '1/mol', 'N_A', 'double');% Avogadro constant
        e = Number(1.602176634e-19, 'constant', 'C', 'e', 'double');     % Elementary charge
    end
end

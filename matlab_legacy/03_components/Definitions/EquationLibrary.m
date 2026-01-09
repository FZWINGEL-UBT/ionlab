classdef EquationLibrary
    % EquationLibrary: Provides reusable static Equation objects for common relationships
    methods (Static)
        function eq = ohmsLawU()
            % U = R * I
            eq = Equation(@(R, I) R * I, {'I'}, {'R'}, 'U = R \cdot I', 'algebraic');
        end
        function eq = ohmsLawI()
            % I = U / R
            eq = Equation(@(U, R) U / R, {'U'}, {'R'}, 'I = \frac{U}{R}', 'algebraic');
        end
        function eq = rcCircuitODE()
            % dU_C/dt = (1/(R*C)) * (I - U_C)
            eq = Equation(@(R, C, UC, I) (1/(R*C))*(R*I - UC), ...
                {'UC', 'I'}, {'R', 'C'}, ...
                '\dot{U}_C = \frac{1}{RC}\left(I - \frac{U_C}{R}\right)', 'ODE');
        end
        function eq = socODE()
            % dSOC/dt = I / (3600*Qref)
            eq = Equation(@(I, Qref) I ./ (3600 * Qref), ...
                {'I'}, {'Qref'}, ...
                '\dot{SOC} = \frac{I}{3600\,Q_{\mathrm{ref}}}', 'ODE');
        end
        function eq = rrcTerminalVoltage()
            % V = OCV + I*R0 + V_RC
            eq = Equation(@(OCV, R0, I, V_RC) OCV + I*R0 + V_RC, ...
                {'OCV', 'I', 'V_RC'}, {'R0'}, ...
                'V = OCV + I R_0 + V_{RC}', 'algebraic');
        end
        function eq = currentFromDeltaU()
            % I = (U - Vterm) / R0
            eq = Equation(@(U, Vterm, R0) (U - Vterm) / R0, ...
                {'U', 'Vterm'}, {'R0'}, ...
                'I = \frac{U - V_{term}}{R_0}', 'algebraic');
        end
        function eq = solidPhasePotentialPotentiastatic()
            % FV for stationary resistor with constant sigma, zero source, Dirichlet BCs 
            coeff_fun = @(params, input, i) params.sigma;
            source_fun = @(params, input, i) 0;
            bc_left_fun = @(params, input) input.U;
            bc_right_fun = @(params, input) 0;
            % Metadata
            metadata = struct( ...
                'Discretization', 'finite-volume', ...
                'CoordinateSystem', 'Cartesian1D', ...
                'SystemType', 'Stationary', ...
                'BC_left', 'Dirichlet', ...
                'BC_right', 'Dirichlet');
            desc = 'Solid-phase potential (FV, stationary, resistor)';
            eq = PDEEquation(coeff_fun, source_fun, bc_left_fun, bc_right_fun, {'i'}, {'sigma'}, desc, 'Stationary PDE', metadata);
        end
        function eq = solidPhasePotentialGalvanostatic()
            % FV for stationary resistor with constant sigma, zero source, Neumann/Dirichlet BCs 
            coeff_fun = @(params, input, i) params.sigma;
            source_fun = @(params, input, i) 0;
            bc_left_fun = @(params, input) input.I;
            bc_right_fun = @(params, input) 0;
            % Metadata
            metadata = struct( ...
                'Discretization', 'finite-volume', ...
                'CoordinateSystem', 'Cartesian1D', ...
                'SystemType', 'Stationary', ...
                'BC_left', 'Neumann', ...
                'BC_right', 'Dirichlet');
            desc = 'Solid-phase potential (FV, stationary, resistor)';
            eq = PDEEquation(coeff_fun, source_fun, bc_left_fun, bc_right_fun, {'i'}, {'sigma'}, desc, 'Stationary PDE', metadata);
        end
        function eq = diffusion1D_Dirichlet()
            % 1D diffusion equation: dc/dt = D * d2c/dx2 (FV form, Dirichlet BCs)
            % D can be state-dependent: D = D(x, params, input, i)
            coeff_fun  = @(x, params,PC,variables, input, i) params.D;
            mass_fun   = @(x, params,PC,variables,  input, i) 1;
            source_fun = @(x, params,PC,variables,  input, i) 0;
            bc_left_fun  = @(params,PC,variables,  input) params.c1;
            bc_right_fun = @(params,PC,variables,  input) params.c2;
            metadata = struct( ...
                'Discretization', 'finite-volume', ...
                'CoordinateSystem', 'Cartesian1D', ...
                'SystemType', 'Dynamic', ...
                'BC_left', 'Dirichlet', ...
                'BC_right', 'Dirichlet');
            desc = '1D diffusion (FV, dynamic, Dirichlet BCs)';
            eq = PDEEquation(coeff_fun, source_fun, bc_left_fun, bc_right_fun, ...
                {'i'}, {'D', 'c1', 'c2'}, desc, 'Dynamic PDE', metadata, mass_fun, {'c'});
        end
        function eq = diffusionSpherical1D_Dirichlet()
            % 1D spherical diffusion equation: dc/dt = (1/r^2) * d/dr(D r^2 dc/dr) (FV form, Dirichlet BCs)
            % D can be state-dependent: D = D(x, params, input, i)
            coeff_fun  = @(x, params,PC,variables,  input, i) params.D; % or D(x, params, input, i) for state-dependence
            mass_fun   = @(x, params,PC,variables,  input, i) 1;
            source_fun = @(x, params,PC,variables,  input, i) 0;
            bc_left_fun  = @(params,PC,variables,  input) params.c1; % Dirichlet at r=0 (center)
            bc_right_fun = @(params,PC,variables,  input) params.c2; % Dirichlet at r=R (surface)
            metadata = struct( ...
                'Discretization', 'finite-volume', ...
                'CoordinateSystem', 'Spherical1D', ...
                'SystemType', 'Dynamic', ...
                'BC_left', 'Dirichlet', ...
                'BC_right', 'Dirichlet');
            desc = '1D spherical diffusion (FV, dynamic, Dirichlet BCs)';
            eq = PDEEquation(coeff_fun, source_fun, bc_left_fun, bc_right_fun, ...
                {'i'}, {'D', 'c1', 'c2'}, desc, 'Dynamic PDE', metadata, mass_fun, {'c'});
        end
        function eq = TLMQImpedance()
            % Implements Z_EI for TLM-Q model:
            % Z_EI = sqrt(R_ion * Z_S) * coth(sqrt(R_ion / Z_S))
            % or Z_EI = R0+sqrt(R_ion / (Q_S * (i*omega)^gamma)) * coth(sqrt(Q_S * (i*omega)^gamma * R_ion))
            eq = Equation(@(R0, R_ion, Q_S, omega, gamma) ...
                R0 + sqrt(R_ion ./ (Q_S .* (1i .* omega).^gamma)) .* coth(sqrt(Q_S .* (1i .* omega).^gamma .* R_ion)), ...
                {'R0','R_ion', 'Q_S', 'omega', 'gamma'}, {}, ...
                ['Z_{EI} = \sqrt{\frac{R_{ion}}{Q_S (i\omega)^\gamma}} \coth\left(\sqrt{Q_S (i\omega)^\gamma R_{ion}}\right)'], ...
                'impedance');
        end
        % Add more static methods for other common equations as needed
    end
end

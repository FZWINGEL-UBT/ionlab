classdef P2DEquationLibrary
    % P2DEquationLibrary: Parameterized algebraic/OCV functions for P2D models
    methods (Static)

        function eq = solidDiffusivity()
            % D_s(x, T) = D_{s,0}(x) * exp( E_{a,D_s}/R * (1/T_{D_s,ref} - 1/T) )
            expr = @(x, param, PC, variables, input, i) variables.Ds0(x, param, PC, variables, input, i) .* exp(param.Ea_Ds./PC.R .* (1./param.T_Ds_ref - 1./input.T));
            desc = 'Solid diffusivity: D_s = D_{s,0}(x) * exp(E_{a,D_s}/R * (1/T_{D_s,ref} - 1/T))';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'Ds0', 'Ea_Ds', 'T_Ds_ref', 'T'}, desc, 'algebraic', struct('PhysicalConstants', {'R'}));
        end
        function eq = solidDiffusivityD0()
            % D_{s,0}(x) = exp(S(x * c_max)), S is a spline with parameters
            expr = @(x, param, PC, variables, input, i) exp(ppval(variables.DsSplineParams(x, param, PC, variables, input, i), real(x(i))));
            desc = 'D_{s,0}(x) = exp(S(x * c_{max})), S is a spline with parameters';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'splineParams', 'c_max'}, desc, 'algebraic');
        end
        function eq = effectiveDiffusivityElectrolyte()
            % D_e,eff(x_e,T) = D_e(x_e,T) * eps_e / tau_e
            expr = @(x, param, PC, variables, input, i) variables.D_e(x, param, PC, variables, input, i) .* input.eps_e(i) ./ variables.tau_e(x, param, PC, variables, input, i) ;
            desc = 'Effective electrolyte diffusivity: D_{e,eff} = D_e * eps_e / tau_e';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'D_e', 'eps_e', 'tau_e'}, desc, 'algebraic');
        end
        function eq = tortuosityElectrolyte()
            % tau_e = eps_e^{1-beta}
            expr = @(x, param, PC, variables, input, i) input.eps_e(i).^(1-(input.beta(i)));
            desc = 'Tortuosity in electrolyte: tau_e = eps_e^{1-beta}';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'eps_e', 'beta'}, desc, 'algebraic');
        end
        function eq = porosityElectrolyte()
            % eps_e = 1 - eps_AM - eps_PM
            expr = @(x, param, PC, variables, input, i) 1 - param.eps_AM - param.eps_PM;
            desc = 'Porosity: eps_e = 1 - eps_{AM} - eps_{PM}';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'eps_AM', 'eps_PM'}, desc, 'algebraic');
        end
        function eq = diffusivitySolid()
            % D_s(x_s, T) = D_{s,0}(x_s) * exp( E_{a,D_s}/R * (1/T_{D_s,ref} - 1/T) )
            expr = @(x, param, PC, variables, input, i) param.Ds0(x, param, PC, variables, input, i) .* exp(param.Ea_Ds/PC.R .* (1./param.T_Ds_ref - 1./param.T(x, param, PC, variables, input, i)));
            desc = 'Solid diffusivity: D_s = D_{s,0} * exp(E_{a,D_s}/R * (1/T_{D_s,ref} - 1/T))';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'Ds0', 'Ea_Ds', 'T_Ds_ref', 'T'}, desc, 'algebraic', struct('PhysicalConstants', {'R'}));
        end
        function eq = specificSurfaceArea()
            % a_s = 3 * eps_s / R_AM
            expr = @(x, param, PC, variables, input, i) 3 * param.eps_AM ./ param.R_AM;
            desc = 'Specific surface area: a_s = 3 * eps_s / R_{AM}';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'eps_s', 'R_AM'}, desc, 'algebraic');
        end
        function eq = intercalationCurrentDensity()
            % j^Li = a_s * f_r * i0^Li(x_s,x_e,T) * [exp(alpha_a*F*eta/(R*T)) - exp(-(1-alpha_a)*F*eta/(R*T))]
            expr = @(x, param, PC, variables, input, i) variables.a_s(x, param, PC, variables, input, i) .* param.f_r .* variables.i0_Li(x, param, PC, variables, input, i) ...
                .* (exp(param.alpha_a*PC.F.*variables.eta(x, param, PC, variables, input, i)./(PC.R.*input.T)) - exp(-(1-param.alpha_a)*PC.F.*variables.eta(x, param, PC, variables, input, i)./(PC.R.*input.T)));
            desc = 'Intercalation current density: j^{Li} = a_s f_r i_0^{Li} [exp(alpha_a F eta/(R T)) - exp(-(1-alpha_a) F eta/(R T))]';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'a_s', 'f_r', 'i0_Li', 'alpha_a', 'F', 'eta', 'R', 'T'}, desc, 'algebraic');
        end
        function eq = exchangeCurrentDensity()
            % i0^Li(x_s,x_e,T) = i0_ref^Li * x_e^{alpha_a} * (1-x_s)^{alpha_a} * x_s^{1-alpha_a} * exp(Ea_int/R * (1/T_int_ref - 1/T))
            expr = @(x, param, PC, variables, input, i) param.i0_ref .* input.x_e.^param.alpha_a .* (1-input.x_s_surf).^param.alpha_a .* input.x_s_surf.^(1-param.alpha_a) .* exp(param.Ea_int./PC.R .* (1./param.T_int_ref - 1./input.T));
            desc = 'Exchange current density: i_0^{Li} = i_{0,ref}^{Li} x_e^{alpha_a} (1-x_s)^{alpha_a} x_s^{1-alpha_a} exp(Ea_int/R (1/T_int_ref - 1/T))';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'i0_ref', 'x_e', 'x_s', 'alpha_a', 'Ea_int', 'R', 'T_int_ref', 'T'}, desc, 'algebraic');
        end
        function eq = overpotential()
            % eta = DeltaPhi - E_eq(x_s, x_e, T)
            expr = @(x, param, PC, variables, input, i) input.DeltaPhi - variables.E_eq(x, param, PC, variables, input, i);
            desc = 'Overpotential: eta = DeltaPhi - E_{eq}(x_s, x_e, T)';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'DeltaPhi', 'E_eq'}, desc, 'algebraic');
        end
        function eq = effectiveConductivitySolid()
            % sigma_s,eff = sigma_s * eps_s
            expr = @(x, param, PC, variables, input, i) param.sigma_s .* param.eps_AM;
            desc = 'Effective solid conductivity: sigma_{s,eff} = sigma_s * eps_s';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'sigma_s', 'eps_s'}, desc, 'algebraic');
        end
        function eq = doubleLayerCurrentDensity()
            % j^{DL} = j - j^{Li}
            expr = @(x, param, PC, variables, input, i) input.j - variables.j_Li(x, param, PC, variables, input, i);
            desc = 'Double layer current density: j^{DL} = j - j^{Li}';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'j', 'j_Li'}, desc, 'algebraic');
        end
        function eq = solidPhasePotential()
            % Phi_s - Phi_e = DeltaPhi
            expr = @(x, param, PC, variables, input, i) input.DeltaPhi + input.Phi_e;
            desc = 'Potential difference: Phi_s - Phi_e = DeltaPhi';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'Phi_s', 'Phi_e'}, desc, 'algebraic');
        end
        function eq = effectiveConductivityElectrolyte()
            % sigma_{e,eff}(x_e, T) = sigma_e(x_e, T) * eps_e / tau_e
            expr = @(x, param, PC, variables, input, i) variables.sigma_e(x, param, PC, variables, input, i) .* input.eps_e(i) ./ variables.tau_e(x, param, PC, variables, input, i);
            desc = 'Effective ionic conductivity: sigma_{e,eff} = sigma_e * eps_e / tau_e';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'sigma_e', 'eps_e', 'tau_e'}, desc, 'algebraic');
        end
        function eq = electrodeEquilibriumPotential()
            % E_eq(T,x_s,x_e)=E_0(x_s,x_e)+S_0(x_s)/F*(T-T_E_ref)
            expr = @(x, param, PC, variables, input, i) variables.E0(x, param, PC, variables, input, i) + variables.S0(x, param, PC, variables, input, i)./PC.F.*(input.T-param.T_E_ref);
            desc = 'Electrode potential: E_{eq} = E_0 + S_0/F*(T-T_E_ref)';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'E0', 'S0', 'F', 'T', 'T_E_ref'}, desc, 'algebraic');
        end
        function eq = cellVoltage()
            % U = Phi_s(sum L_i) - Phi_s(0)
            expr = @(x, param, PC, variables, input, i) param.Phi_s_right - param.Phi_s_left;
            desc = 'Cell voltage: U = Phi_s(right) - Phi_s(left)';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'Phi_s_right', 'Phi_s_left'}, desc, 'algebraic');
        end
        function eq = degreeOfLithiation()
            % x_s(c_s) = c_s / c_{s,max}
            expr = @(x, param, PC, variables, input, i) input.c_s ./ param.c_max;
            desc = 'Degree of lithiation: x_s = c_s / c_{s,max}';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'c_s', 'c_max'}, desc, 'algebraic');
        end
        function eq = relativeConcentrationElectrolyte()
            % x_e(c_e) = c_e / c_{e,0}
            expr = @(x, param, PC, variables, input, i) input.c_e(i) ./ param.c_e0;
            desc = 'Relative concentration in electrolyte: x_e = c_e / c_{e,0}';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'c_e', 'c_e0'}, desc, 'algebraic');
        end
        function eq = doubleLayerODE()
            % Double-layer ODE:
            %   d(DeltaPhi)/dt = j_DL / (C_DL * a_s * f_r)
            % where:
            %   DeltaPhi: double-layer potential difference
            %   j_DL: double-layer current density (A/m^3)
            %   C_DL: double-layer capacitance (F/m^2)
            %   a_s: specific surface area (1/m)
            %   f_r: reaction area fraction (dimensionless)
            % This is an ODE for DeltaPhi.
            ode_fun = @(x, param, PC, variables, input, i) variables.j_DL(x, param, PC, variables, input, i) / (param.C_DL * variables.a_s(x, param, PC, variables, input, i) * param.f_r);
            desc = 'Double-layer ODE: d(DeltaPhi)/dt = j_{DL} / (C_{DL} a_s f_r)';
            metadata = struct('Type', 'ODE', 'Variables', {'DeltaPhi'}, 'Parameters', {'C_DL', 'a_s', 'f_r'}, 'Input', {'j_DL'});
            eq = Equation(ode_fun, {'DeltaPhi'}, {'C_DL', 'a_s', 'f_r'}, desc, 'ODE', metadata);
        end
        function eq = calcSolidDiffusivitySplineParamters()
            % calcSolidDiffusivitySpline: Returns a function handle for log Ds0(x) using a spline
            %   param.splineParams: piecewise polynomial struct (from MATLAB spline)
            %   x: vector of normalized lithium fraction (or other variable)
            % Returns: log Ds0(x) evaluated at x
            expr = @(x, param, PC, variables, input, i) spline(param.p_cs, log(param.p_Ds));
            desc = 'Solid diffusivity log D_{s,0}(x) via spline: log D_{s,0}(x) = ppval(splineParams, x)';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'p_cs', 'p_Ds'}, desc, 'algebraic');
        end
        function eq = entropyPolynomial()
            % S_0(x_s) = sum_k [p^S_k * x_s^k]
            expr = @(x, param, PC, variables, input, i) polyval(param.pS(:)',input.x_s_surf);
            desc = 'Entropy polynomial: S_0(x_s) = sum_k [p^S_k * x_s^k]';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'pS'}, desc, 'algebraic');
        end
        function eq = redlichKisterOCV()
            % Redlich-Kister OCV equation for scalar x_s_surf
            % E_0(x_s, x_e) = -mu_0/F + (R*T_E_ref/F) * ln((1-x_s)*x_e/x_s)
            %   + sum_k [A_k * ((2*x_s-1)^(k+1) - 2*k*x_s^(1-k))/(2*x_s-1)^(1-k)]
            expr = @(x, param, PC, variables, input, i) -param.mu0./PC.F + ...
               (PC.R.*param.T_E_ref./PC.F).*log((1-input.x_s_surf).*input.x_e./input.x_s_surf) + ...
               (1/PC.F).*sum(param.coef_RK(:).*((2*input.x_s_surf-1).^(1+(0:numel(param.coef_RK)-1)') - (2*(0:numel(param.coef_RK)-1)'.*input.x_s_surf.*(1-input.x_s_surf)) ./ ((2*input.x_s_surf-1).^(1-(0:numel(param.coef_RK)-1)'))));
            desc = ['Redlich-Kister OCV: E_0(x_s,x_e) = -mu_0/F + (R*T_E_ref/F) * ln((1-x_s)*x_e/x_s) + ' ...
                'sum_k [A_k * ((2*x_s-1)^(k+1) - 2*k*x_s^(1-k))/(2*x_s-1)^(1-k)]'];
            eq = Equation(expr, ...
                {'x', 'param', 'PC', 'variables', 'input', 'i'}, ...
                {'mu0', 'T_E_ref', 'coef_RK', 'x_e'}, ...
                desc, 'algebraic', struct('PhysicalConstants', {'F', 'R'}));
        end
        function eq = D_Landesfeind()
            % D_e(x_e,T) = p1 * exp(p2 * x_e) * exp(p3/T) * exp(p4/T * x_e) * 1e-10
            expr = @(x, param, PC, variables, input, i) param.p_De(1) .* exp(param.p_De(2) .* variables.x_e(x, param, PC, variables, input, i)) ...
                .* exp(param.p_De(3) ./ input.T) ...
                .* exp(param.p_De(4) ./ input.T .* variables.x_e(x, param, PC, variables, input, i)) ...
                .* 1e-10;
            desc = 'Electrolyte diffusivity: D_e(x_e,T) = p1 * exp(p2 * x_e) * exp(p3/T) * exp(p4/T * x_e) * 1e-10';
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'p_De', 'x_e', 'T'}, desc, 'algebraic');
        end
        function eq = sigma_e_Landesfeind()
            % sigma_e(x_e,T) = (0.1 * p1 * (1 + (T - p2)) * x_e * (1 + p3*sqrt(x_e) + p4*(1 + p5*exp(1000/T))*x_e)) / (1 + x_e^4 * (p6*exp(1000/T)))
            expr = @(x, param, PC, variables, input, i) ...
                (0.1 * param.p_sigma_e(1) .* (1 + (input.T - param.p_sigma_e(2))) .* variables.x_e(x, param, PC, variables, input, i) .* ...
                (1 + param.p_sigma_e(3) .* sqrt(variables.x_e(x, param, PC, variables, input, i)) + param.p_sigma_e(4) .* (1 + param.p_sigma_e(5) .* exp(1000 ./ input.T)) .* variables.x_e(x, param, PC, variables, input, i))) ...
                ./ (1 + variables.x_e(x, param, PC, variables, input, i).^4 .* (param.p_sigma_e(6) .* exp(1000 ./ input.T)));
            desc = ['Electrolyte conductivity: sigma_e(x_e,T) = (0.1*p1*(1+(T-p2))*x_e*(1+p3*sqrt(x_e)+p4*(1+p5*exp(1000/T))*x_e)) / (1+x_e^4*(p6*exp(1000/T)))'];
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'p_sigma_e', 'x_e', 'T'}, desc, 'algebraic');
        end
        function eq = TDF_Landesfeind()
            % 1 + dlnf/dlnc_e(x_e,T) = p1 + p2*x_e + p3*T + p4*x_e^2 + p5*x_e*T + p6*T^2 + p7*x_e^3 + p8*x_e^2*T + p9*x_e*T^2
            expr = @(x, param, PC, variables, input, i) ...
                param.p_TDF(1) + param.p_TDF(2)*variables.x_e(x, param, PC, variables, input, i) + param.p_TDF(3)*input.T + ...
                param.p_TDF(4)*variables.x_e(x, param, PC, variables, input, i).^2 + param.p_TDF(5)*variables.x_e(x, param, PC, variables, input, i).*input.T + param.p_TDF(6)*input.T.^2 + ...
                param.p_TDF(7)*variables.x_e(x, param, PC, variables, input, i).^3 + param.p_TDF(8)*variables.x_e(x, param, PC, variables, input, i).^2.*input.T + param.p_TDF(9)*variables.x_e(x, param, PC, variables, input, i).*input.T.^2;
            desc = ['Thermodynamic factor: 1 + dlnf/dlnc_e(x_e,T) = p1 + p2*x_e + p3*T + p4*x_e^2 + p5*x_e*T + p6*T^2 + p7*x_e^3 + p8*x_e^2*T + p9*x_e*T^2'];
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'p_TDF', 'x_e', 'T'}, desc, 'algebraic');
        end
        function eq = tp_Landesfeind()
            % t_p(x_e,T) = p1 + p2*x_e + p3*T + p4*x_e^2 + p5*x_e*T + p6*T^2 + p7*x_e^3 + p8*x_e^2*T + p9*x_e*T^2
            expr = @(x, param, PC, variables, input, i) ...
                param.p_tp(1) + param.p_tp(2)*variables.x_e(x, param, PC, variables, input, i) + param.p_tp(3)*input.T + ...
                param.p_tp(4)*variables.x_e(x, param, PC, variables, input, i).^2 + param.p_tp(5)*variables.x_e(x, param, PC, variables, input, i).*input.T + param.p_tp(6)*input.T.^2 + ...
                param.p_tp(7)*variables.x_e(x, param, PC, variables, input, i).^3 + param.p_tp(8)*variables.x_e(x, param, PC, variables, input, i).^2.*input.T + param.p_tp(9)*variables.x_e(x, param, PC, variables, input, i).*input.T.^2;
            desc = ['Thermodynamic factor: t_p(x_e,T) = p1 + p2*x_e + p3*T + p4*x_e^2 + p5*x_e*T + p6*T^2 + p7*x_e^3 + p8*x_e^2*T + p9*x_e*T^2'];
            eq = Equation(expr, {'x', 'param', 'PC', 'variables', 'input', 'i'}, {'p_tp', 'x_e', 'T'}, desc, 'algebraic');
        end
    end
end

classdef DetermineDOLforSOC
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'TargetCapacity', 'Type', 'double'),...
                struct('Name', 'UpperVoltage', 'Type', 'double'),...
                struct('Name', 'LowerVoltage', 'Type', 'double')
            };
        end

        % Define feasible file types
        function fileTypes = getFeasibleFileTypes()
            fileTypes = {};
        end

        % Define execution logic
        function execute(step, project)
            fprintf('Executing PreProcessOCV step: %s\n', step.Name);
            fprintf('Using project: %s\n', project.Name);
            fprintf('Cooler name');

            pp_specs = step.Properties; 
            projectpath = project.FileBase; % Assuming FileBase is the path to the project
            inputfiles = step.InputFiles; % Define the path to raw data
            outputfiles = step.OutputFiles; % Define the path to raw data

            step.Result = {};
            step.Result.Figures = {};
            close all
            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
                p2dmodel = project.Resources{ires}.Instance;
            end
            end
            Q_spec = pp_specs.TargetCapacity;
            U_max = pp_specs.UpperVoltage;
            U_min = pp_specs.LowerVoltage;

            A_PAT=p2dmodel.Parameters.A_cell.Value;
            cmax_neg = p2dmodel.NegativeElectrode.Parameters.c_max;
            LAM_neg = p2dmodel.NegativeElectrode.Parameters.L_AM;
            eps_neg =  p2dmodel.NegativeElectrode.Parameters.eps_AM;
            Q_Neg = PhysicalConstants.F.Value*cmax_neg*A_PAT*LAM_neg*eps_neg;

            cmax_pos = p2dmodel.PositiveElectrode.Parameters.c_max;
            LAM_pos = p2dmodel.PositiveElectrode.Parameters.L_AM;
            eps_pos =  p2dmodel.PositiveElectrode.Parameters.eps_AM;
            Q_Pos = PhysicalConstants.F.Value*cmax_pos*A_PAT*LAM_pos*eps_pos;

           % Q_shift
           x0 = 0.5 * Q_spec;
           ub = 1 * Q_spec;
           lb = 0.0;
           
            Q_shift = lsqnonlin(...
                @(x)DetermineDOLforSOC.fit_Q_balance(x, Q_spec, U_max, U_min,Q_Neg,Q_Pos,p2dmodel),...
                x0, lb, ub);

            [Q_max, Q_min] = DetermineDOLforSOC.get_Q_balance(Q_shift, U_max, U_min,Q_Neg,Q_Pos,p2dmodel);
           
            x_neg_1 = (Q_max-Q_shift) / Q_Neg;
            x_pos_1 = (Q_Pos-(Q_max)) / Q_Pos;

            x_neg_0 = (Q_min-Q_shift) / Q_Neg;
            x_pos_0 = (Q_Pos-(Q_min)) / Q_Pos;

            p2dmodel.IntitialConditionsInfo.x_neg_1 = x_neg_1;
            p2dmodel.IntitialConditionsInfo.x_neg_0 = x_neg_0;
            p2dmodel.IntitialConditionsInfo.x_pos_1 = x_pos_1;
            p2dmodel.IntitialConditionsInfo.x_pos_0 = x_pos_0;


            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
                project.Resources{ires}.Instance.IntitialConditionsInfo.x_neg_1 = x_neg_1;
                project.Resources{ires}.Instance.IntitialConditionsInfo.x_neg_0 = x_neg_0;
                project.Resources{ires}.Instance.IntitialConditionsInfo.x_pos_1 = x_pos_1;
                project.Resources{ires}.Instance.IntitialConditionsInfo.x_pos_0 = x_pos_0;
            end
            end


      
        end

        function [Q_max, Q_min] = get_Q_balance(Q_shift, U_max, U_min,Q_Neg,Q_Pos,p2dmodel)


            Q_max = min([Q_Pos, Q_Neg+Q_shift]);

            n = 10001;

            Q_fit = zeros(n,1);
            U_fit = zeros(n,1);
            Phi_Neg_fit = zeros(n,1);
            Phi_Pos_fit = zeros(n,1);
            T_ref = 298.15;

            for i=1:10001

                Q_fit(i)=(i-1)*Q_max/10000;
                
                if Q_fit(i) < Q_shift
                    Phi_Neg_fit(i)  = NaN;
                else
                    input.T=T_ref;
                    input.x_s_surf=(Q_fit(i)-Q_shift)/Q_Neg;
                    input.x_e=1;
                    Phi_Neg_fit(i)  = p2dmodel.NegativeElectrode.Variables.E_eq([],p2dmodel.NegativeElectrode.Parameters,p2dmodel.NegativeElectrode.PhysicalConstants,p2dmodel.NegativeElectrode.Variables,input,[]);
                end

                if Q_fit > Q_Pos
                    Phi_Pos_fit(i)  = NaN;
                else
                    input.x_s_surf= (Q_Pos-(Q_fit(i)))/Q_Pos;
                    input.T=T_ref;
                    input.x_e=1;
                    Phi_Pos_fit(i)  = p2dmodel.PositiveElectrode.Variables.E_eq([],p2dmodel.PositiveElectrode.Parameters,p2dmodel.PositiveElectrode.PhysicalConstants,p2dmodel.PositiveElectrode.Variables,input,[]);

                end

                if isnan(Phi_Pos_fit(i)) || isnan(Phi_Neg_fit(i))
                    U_fit(i) = NaN;
                else
                    U_fit(i) = Phi_Pos_fit(i) - Phi_Neg_fit(i);
                end
            end


            tf_nan = isnan(U_fit);

            U_cln = U_fit;
            Q_cln = Q_fit;
            Phi_Pos_cln = Phi_Pos_fit;
            Phi_Neg_cln = Phi_Neg_fit;

            U_cln(tf_nan) = [];
            Q_cln(tf_nan) = [];
            Phi_Pos_cln(tf_nan) = [];
            Phi_Neg_cln(tf_nan) = [];


            U_cln(end) = [];
            Q_cln(end) =[];
            Phi_Pos_cln(end) = [];
            Phi_Neg_cln(end) = [];

            figure(99)
            hold off
            plot(Q_cln,Phi_Pos_cln)
            hold on
            plot(Q_cln,Phi_Neg_cln)
            plot(Q_cln,U_cln)

            Q_max = interp1(U_cln(1:end), Q_cln(1:end), U_max);
            Q_min = interp1(U_cln(1:end), Q_cln(1:end), U_min);
            xline(Q_max)
            xline(Q_min)
        end

        function err = fit_Q_balance(Q_shift, Q_tgt, U_max, U_min,Q_Neg,Q_Pos,p2dmodel)

            [Q_max, Q_min] = DetermineDOLforSOC.get_Q_balance(Q_shift, U_max, U_min,Q_Neg,Q_Pos,p2dmodel);

            err = (Q_max-Q_min) - Q_tgt;
        end


    end
end

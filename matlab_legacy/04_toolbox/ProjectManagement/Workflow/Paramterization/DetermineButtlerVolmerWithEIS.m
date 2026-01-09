classdef DetermineButtlerVolmerWithEIS 
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'Number_RC_ELements', 'Type', 'double'),...
                struct('Name', 'RC_ELement_for_React', 'Type', 'double')
            };
        end

        % Define feasible file types
        function fileTypes = getFeasibleFileTypes()
            fileTypes = {'OCVFile_neg','OCVInfoFile_neg','OCVFile_pos','OCVInfoFile_pos'};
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

            for iData=1:numel(inputfiles)
                if strcmp(inputfiles(iData).Type,'OCVFile_neg')
                    OCVTableID_neg= iData;
                elseif strcmp(inputfiles(iData).Type,'OCVInfoFile_neg')
                    OCVInfoID_neg=iData;
                elseif strcmp(inputfiles(iData).Type,'OCVFile_pos')
                    OCVTableID_pos= iData;
                elseif strcmp(inputfiles(iData).Type,'OCVInfoFile_pos')
                    OCVInfoID_pos=iData;
                end
    
            end
            close all

            OCVtableFilePath= fullfile(projectpath,inputfiles(OCVTableID_pos).FolderPath, inputfiles(OCVTableID_pos).Filename);
            OCV_pos = readtable(OCVtableFilePath);

            OCVtableFilePath= fullfile(projectpath,inputfiles(OCVTableID_neg).FolderPath, inputfiles(OCVTableID_neg).Filename);
            OCV_neg = readtable(OCVtableFilePath);

            InfoFilePath= fullfile(projectpath,inputfiles(OCVInfoID_pos).FolderPath, inputfiles(OCVInfoID_pos).Filename);
            info_pos = readtable(InfoFilePath);

            InfoFilePath= fullfile(projectpath,inputfiles(OCVInfoID_neg).FolderPath, inputfiles(OCVInfoID_neg).Filename);
            info_neg = readtable(InfoFilePath);


            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
                p2dmodel = project.Resources{ires}.Instance;
            end
            end
            R_AM_pos = p2dmodel.PositiveElectrode.Parameters.R_AM;
            eps_AM_pos= p2dmodel.PositiveElectrode.Parameters.eps_AM;
            fr_pos =  p2dmodel.PositiveElectrode.Parameters.f_r;
            L_AM_pos = p2dmodel.PositiveElectrode.Parameters.L_AM;
            R_AM_neg = p2dmodel.NegativeElectrode.Parameters.R_AM;
            eps_AM_neg= p2dmodel.NegativeElectrode.Parameters.eps_AM;
            fr_neg =  p2dmodel.NegativeElectrode.Parameters.f_r;
            L_AM_neg = p2dmodel.NegativeElectrode.Parameters.L_AM;
            

                        step.Result = {};
            step.Result.Figures = {};
            close all


            
    
            EISSTeps={};
            nRessources = numel(project.Resources)
            for i=1:nRessources
                if strcmp(project.Resources{i}.Type,'EISData')
                    if isempty(EISSTeps)
                        EISSTeps=project.Resources{i}.Instance;
                    else
                        EISSTeps = {EISSTeps,project.Resources{i}.Instance};
                    end
                end
            end


          %  Define a function for the RRC model impedance calculation
    
    
            % Create a function handle for the RRC model
            rrcModel = @(params, freq) calculateRRCImpedance(params, freq);
  
            % Fit an RRC model with a flexible number of RC elements to every impedance in EISSteps
            for iEIS = 1:numel(EISSTeps)
                eisStep = EISSTeps{iEIS};

                 if contains(eisStep.TestStep.TickLabel,'TTwoFive')
                     T_EIS(iEIS)=25;
                 elseif contains(eisStep.TestStep.TickLabel,'TZero')
                     T_EIS(iEIS)=0;
                 elseif contains(eisStep.TestStep.TickLabel,'TOneZero')
                     T_EIS(iEIS)=10;
                 elseif contains(eisStep.TestStep.TickLabel,'TFourZero')
                     T_EIS(iEIS)=40;
                 elseif contains(eisStep.TestStep.TickLabel,'TFiveZero')
                     T_EIS(iEIS)=50;
                 end
                    
                 x_ref_pos = interp1(OCV_pos.U_dch,OCV_pos.DOL,eisStep.Metadata.Uref_pos);
                 A_PAT = pi*(0.009^2);
                 CapacityPat_pos = info_pos.Electrode_Capacity*((0.009)^2)/((0.006)^2);
                 delta_x_pos = (eisStep.Metadata.Qmeas-eisStep.Metadata.Qref)/CapacityPat_pos;
                 x_pos(iEIS) = x_ref_pos-delta_x_pos;

                 x_ref_neg = interp1(OCV_neg.U_dch,OCV_neg.DOL,eisStep.Metadata.Uref_neg,'linear','extrap');
                 CapacityPat_neg = info_neg.Electrode_Capacity*((0.009)^2)/((0.006)^2);
                 delta_x_neg = (eisStep.Metadata.Qmeas-eisStep.Metadata.Qref)/CapacityPat_neg;
                 x_neg(iEIS) = x_ref_neg+delta_x_neg;



                % Extract impedance data
                if isfield(eisStep.Data, 'Impedance_R_Ohm') && isfield(eisStep.Data, 'Impedance_I_Ohm')
                    Z_real_pos = eisStep.Data.Impedance_R_PositiveElectrode;
                    Z_imag_pos = eisStep.Data.Impedance_I_PositiveElectrode;
                    Z_real_neg = eisStep.Data.Impedance_R_NegativeElectrode;
                    Z_imag_neg = eisStep.Data.Impedance_I_NegativeElectrode;
                    frequencies = eisStep.Data.Frequency_Hz;
                else
                    warning('EIS step %d does not contain impedance data.', iEIS);
                    continue;
                end

                % Define initial parameters for RRC model fitting
                numRC = pp_specs.Number_RC_ELements;
                initialParams = zeros(1, 2 * numRC + 4); % R_inf + RC elements (R, C pairs)
                initialParams(1) = 0.001; % Initial guess for R_inf
                initialParams(2) = 2.2; % Initial guess for Aw
                initialParams(3) = 0.6; % Initial guess for Aw
                initialParams(4) = 0; % Initial guess for L
                initialParams(5:2:end) = 4; % Initial guess for R values
                initialParams(6:2:end) = 0.001; % Initial guess for C values


                % Update the RRC model function to return real and imaginary parts separately
                rrcModel = @(params, freq) [real(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(params, freq)); imag(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(params, freq))];

                options = optimset('Display', 'iter');
                lb=zeros(numel(initialParams),1)'
                ub=100.*ones(numel(initialParams),1)'
                lb(3)=0.4;
                ub(3)=1;
                lb(5)=0.5;
                %'
                % Define the objective function for global optimization
                objectiveFunction = @(params) sum(abs(rrcModel(params, frequencies) - [Z_real_neg; Z_imag_neg]));

                % Set up the optimization problem
                problem = createOptimProblem('fmincon', 'objective', objectiveFunction, 'x0', initialParams, 'lb', lb, 'ub', ub, 'options', optimoptions('fmincon', 'Display', 'iter'));

                % Use GlobalSearch to find the global optimum for the negative electrode
                gs = GlobalSearch;
                negFittedParams = run(gs, problem);

                % Update the objective function for the positive electrode
                objectiveFunction = @(params) sum(abs(rrcModel(params, frequencies) - [Z_real_pos; Z_imag_pos]));
                problem.objective = objectiveFunction;

                % Use GlobalSearch to find the global optimum for the positive electrode
                posFittedParams = run(gs, problem);

                % Combine the fits for the full cell

                % Create a single ResultStep containing full cell, negative, and positive electrode data
                resultStep = struct();
                resultStep.Data = struct();

                % Full cell data
                resultStep.Data.Impedance_R_Ohm = real(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(negFittedParams, frequencies))+real(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(posFittedParams, frequencies));
                resultStep.Data.Impedance_I_Ohm = imag(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(negFittedParams, frequencies))+imag(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(posFittedParams, frequencies));

                % Negative electrode data
                resultStep.Data.Impedance_R_NegativeElectrode = real(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(negFittedParams, frequencies));
                resultStep.Data.Impedance_I_NegativeElectrode = imag(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(negFittedParams, frequencies));

                % Positive electrode data
                resultStep.Data.Impedance_R_PositiveElectrode = real(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(posFittedParams, frequencies));
                resultStep.Data.Impedance_I_PositiveElectrode = imag(DetermineButtlerVolmerWithEIS.calculateRRCImpedance(posFittedParams, frequencies));

                % Use CompareThreeElectrodeImpedance to compare the results
                R_RC_pos = posFittedParams(5:2:end);
                C_RC_pos = posFittedParams(6:2:end);
                tau_RC_pos = R_RC_pos.*C_RC_pos;
                [tau_max_pos,index_taumax_pos]= max(tau_RC_pos);
                R_react_pos(iEIS) =R_RC_pos(index_taumax_pos);
                C_react_pos(iEIS) =C_RC_pos(index_taumax_pos);
                
                i0_pos(iEIS) = (R_AM_pos*PhysicalConstants.R.Value*(273.15+T_EIS(iEIS)))/(3*R_react_pos(iEIS)*eps_AM_pos*fr_pos*A_PAT*L_AM_pos*PhysicalConstants.F.Value);

                R_RC_neg = negFittedParams(5:2:end);
                C_RC_neg = negFittedParams(6:2:end);
                tau_RC_neg = R_RC_neg.*C_RC_neg;
                [tau_max_neg,index_taumax_neg]= max(tau_RC_neg);
                R_react_neg(iEIS) =R_RC_neg(index_taumax_neg);
                C_react_neg(iEIS) =C_RC_neg(index_taumax_neg);

                i0_neg(iEIS) = (R_AM_neg*PhysicalConstants.R.Value*(273.15+T_EIS(iEIS)))/(3*R_react_neg(iEIS)*eps_AM_neg*fr_neg*A_PAT*L_AM_neg*PhysicalConstants.F.Value);
                % 
                % figure(99)
                % hold on
                % if T_EIS(iEIS)==25
                %     plot(x_pos(iEIS),i0_pos(iEIS),'ok')
                % elseif T_EIS(iEIS)>25
                %     plot(x_pos(iEIS),i0_pos(iEIS),'or')
                % else
                %     plot(x_pos(iEIS),i0_pos(iEIS),'ob')
                % end
                % 
                % figure(98)
                % hold on
                % if T_EIS(iEIS)==25
                %     plot(x_neg(iEIS),i0_neg(iEIS),'ok')
                % elseif T_EIS(iEIS)>25
                %     plot(x_neg(iEIS),i0_neg(iEIS),'or')
                % else
                %     plot(x_neg(iEIS),i0_neg(iEIS),'ob')
                % end
                
                
               

                close gcf
                ResultStepPlot.CompareThreeElectrodeImpedance({eisStep,resultStep}, {'Exp.','Fit'});
                 hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);
                step.Result.Figures{end+1} = figFilePath;
                drawnow
            end


            % Fit Buttler volmer 


            index40_Ch=[];
            for iSOC=1:numel(EISSTeps)
                if  contains(EISSTeps{iSOC}.TestStep.TickLabel,'SOCFourZero') && contains(EISSTeps{iSOC}.TestStep.TickLabel,'Charge')
                    if i0_neg(iSOC)>0
                        index40_Ch(end+1) = iSOC;
                        
                    end
                end
            end
            index40_Dch=[];
            for iSOC=1:numel(EISSTeps)
                if  contains(EISSTeps{iSOC}.TestStep.TickLabel,'SOCFourZero') && contains(EISSTeps{iSOC}.TestStep.TickLabel,'Discharge')
                    if i0_neg(iSOC)>0
                        index40_Dch(end+1) = iSOC;
                        
                    end
                end
            end
            index60_Ch=[];
            for iSOC=1:numel(EISSTeps)
                if  contains(EISSTeps{iSOC}.TestStep.TickLabel,'SOCSixZero') && contains(EISSTeps{iSOC}.TestStep.TickLabel,'Charge')
                    if i0_neg(iSOC)>0
                        index60_Ch(end+1) = iSOC;
                        
                    end
                end
            end
            index60_Dch=[];
            for iSOC=1:numel(EISSTeps)
                if  contains(EISSTeps{iSOC}.TestStep.TickLabel,'SOCSixZero') && contains(EISSTeps{iSOC}.TestStep.TickLabel,'Discharge')
                    if i0_neg(iSOC)>0
                        index60_Dch(end+1) = iSOC;
                        
                    end
                end
            end
            %input.T=T_EIS(index40);


            param = polyfit(1./(273.15+T_EIS(index40_Ch)),log(i0_neg(index40_Ch)),1);
            Ea_neg(1)=-param(1).*PhysicalConstants.R.Value;
            param = polyfit(1./(273.15+T_EIS(index40_Dch)),log(i0_neg(index40_Dch)),1);
            Ea_neg(2)=-param(1).*PhysicalConstants.R.Value;
            param = polyfit(1./(273.15+T_EIS(index60_Ch)),log(i0_neg(index60_Ch)),1);
            Ea_neg(3)=-param(1).*PhysicalConstants.R.Value;
            param = polyfit(1./(273.15+T_EIS(index60_Dch)),log(i0_neg(index60_Dch)),1);
            Ea_neg(4)=-param(1).*PhysicalConstants.R.Value;
            Ea_neg_mean = mean(Ea_neg);

            %OnebyT=1./(273.15+[0:0.1:50])
            %figure
            plot(1./(273.15+T_EIS(index40_Ch)),log(i0_pos(index40_Ch)),'')
            param = polyfit(1./(273.15+T_EIS(index40_Ch)),log(i0_pos(index40_Ch)),1);
            Ea_pos(1)=-param(1).*PhysicalConstants.R.Value;
            param = polyfit(1./(273.15+T_EIS(index40_Dch)),log(i0_pos(index40_Dch)),1);
            Ea_pos(2)=-param(1).*PhysicalConstants.R.Value;
            param = polyfit(1./(273.15+T_EIS(index60_Ch)),log(i0_pos(index60_Ch)),1);
            Ea_pos(3)=-param(1).*PhysicalConstants.R.Value;
            param = polyfit(1./(273.15+T_EIS(index60_Dch)),log(i0_pos(index60_Dch)),1);
            Ea_pos(4)=-param(1).*PhysicalConstants.R.Value;
            Ea_pos_mean = mean(Ea_pos);

            %             figure
            % plot(1./(273.15+T_EIS(index40_Ch)),log(i0_neg(index40_Ch)),'*')
            % T_vec=[0:1:50]+273.15;
            %             hold on
            % plot(1./(T_vec),param(1)*1./(T_vec)+param(2),'-')
            % 
     
            % Retrieve the function handle for the equation
            fitEquation = p2dmodel.NegativeElectrode.Equations.i0_Li.Expression;

            % Define the objective function for fitting
            %x_s_surf_data = x_neg; % Assuming x_neg_ref is the surface concentration data
            %T_data = T_EIS; % Temperature data
            %i0_data = i0_neg; % Assuming i0_neg is the current density data
            index25 = find(T_EIS==25);
            index50 = find(T_EIS==50);
            index40 = find(T_EIS==40);
            index10 = find(T_EIS==10);
            index0 = find(T_EIS==0);


            input.T=T_EIS(index25)+273.15;
            input.x_e=1;
            input.x_s_surf = x_neg(index25);
            input.i0=i0_neg(index25);
            PC.F=PhysicalConstants.F.Value;
            PC.R=PhysicalConstants.R.Value;
            objectiveFunction = @(param,input) sum(real((fitEquation([], param, PC, [], input, 0) - input.i0).^2));

            % Initial guesses for parameters
            initialParams = struct('alpha_a', 0.5, 'i0_ref', 1,'Ea_int',Ea_neg_mean,'T_int_ref',298.15);

            % Set bounds for parameters
            lb = struct('alpha_a', 0.3, 'i0_ref', 0,'Ea_int',Ea_neg_mean,'T_int_ref',298.15);
            ub = struct('alpha_a', 0.7, 'i0_ref', 100,'Ea_int',Ea_neg_mean,'T_int_ref',298.15);

            % Rearrange parameters into numeric arrays
            paramNames = fieldnames(initialParams);
            initialParamsArray = cell2mat(struct2cell(initialParams));
            lbArray = cell2mat(struct2cell(lb));
            ubArray = cell2mat(struct2cell(ub));

            % Update the objective function to work with numeric arrays
            objectiveFunction = @(paramArray) sum(real((fitEquation([], cell2struct(num2cell(paramArray), paramNames), PC, [], input, 0) - input.i0).^2));

            % Perform the fit using fmincon
            problem = createOptimProblem('fmincon', 'objective', objectiveFunction, 'x0', initialParamsArray, 'lb', lbArray, 'ub', ubArray, 'options', optimoptions('fmincon', 'Display', 'iter'));
            gs = GlobalSearch;
            fittedParamsArray = run(gs, problem);
            fittedParams_neg = cell2struct(num2cell(fittedParamsArray), paramNames);


            input.T=T_EIS(index25)+273.15;
            input.x_e=1;
            input.x_s_surf = x_pos(index25);
            input.i0=i0_pos(index25);
            PC.F=PhysicalConstants.F.Value;
            PC.R=PhysicalConstants.R.Value;
            objectiveFunction = @(param,input) sum(real((fitEquation([], param, PC, [], input, 0) - input.i0).^2));

            % Initial guesses for parameters
            initialParams = struct('alpha_a', 0.5, 'i0_ref', 1,'Ea_int',Ea_pos_mean,'T_int_ref',298.15);

            % Set bounds for parameters
            lb = struct('alpha_a', 0.3, 'i0_ref', 0,'Ea_int',Ea_pos_mean,'T_int_ref',298.15);
            ub = struct('alpha_a', 0.7, 'i0_ref', 100,'Ea_int',Ea_pos_mean,'T_int_ref',298.15);

            % Rearrange parameters into numeric arrays
            paramNames = fieldnames(initialParams);
            initialParamsArray = cell2mat(struct2cell(initialParams));
            lbArray = cell2mat(struct2cell(lb));
            ubArray = cell2mat(struct2cell(ub));

            % Update the objective function to work with numeric arrays
            objectiveFunction = @(paramArray) sum(real((fitEquation([], cell2struct(num2cell(paramArray), paramNames), PC, [], input, 0) - input.i0).^2));

            % Perform the fit using fmincon
            problem = createOptimProblem('fmincon', 'objective', objectiveFunction, 'x0', initialParamsArray, 'lb', lbArray, 'ub', ubArray, 'options', optimoptions('fmincon', 'Display', 'iter'));
            gs = GlobalSearch;
            fittedParamsArray = run(gs, problem);
            fittedParams_pos = cell2struct(num2cell(fittedParamsArray), paramNames);

            x_neg_eval = [0:0.01:1];
            input.x_s_surf=x_neg_eval;
            input.x_e=1;
            input.T=[];
            input.T=25+273.15;
            i0_eval_neg = fitEquation([], fittedParams_neg, PC, [], input, 0);
            input.T=50+273.15;
            i0_eval_50_neg = fitEquation([], fittedParams_neg, PC, [], input, 0);
            input.T=0+273.15;
            i0_eval_0_neg = fitEquation([], fittedParams_neg, PC, [], input, 0);
            input.T=10+273.15;
            i0_eval_10_neg = fitEquation([], fittedParams_neg, PC, [], input, 0);
            input.T=40+273.15;
            i0_eval_40_neg = fitEquation([], fittedParams_neg, PC, [], input, 0);

            x_pos_eval = [0:0.01:1];
            input.x_s_surf=x_pos_eval;
            input.T=25+273.15;
            i0_eval_pos = fitEquation([], fittedParams_pos, PC, [], input, 0);
            input.T=50+273.15;
            i0_eval_50_pos = fitEquation([], fittedParams_pos, PC, [], input, 0);
            input.T=0+273.15;
            i0_eval_0_pos = fitEquation([], fittedParams_pos, PC, [], input, 0);
            input.T=10+273.15;
            i0_eval_10_pos = fitEquation([], fittedParams_pos, PC, [], input, 0);
            input.T=40+273.15;
            i0_eval_40_pos = fitEquation([], fittedParams_pos, PC, [], input, 0);

            % figure
            % input.x_s_surf=0.281;
            % input.T=[0:0.1:50]+273.15;
            % i0_eval_neg_T = fitEquation([], fittedParams_neg, PC, [], input, 0);
            % plot(1./input.T,log(i0_eval_neg_T),'-')
            % hold on
            % plot(1./(273.15+T_EIS(index40_Ch)),log(i0_neg(index40_Ch)),'*')
            % plot(1./(273.15+T_EIS(index40_Dch)),log(i0_neg(index40_Dch)),'*')
            %  param = polyfit(1./(273.15+T_EIS(index40_Ch)),log(i0_neg(index40_Ch)),1);
            %  plot(1./input.T,(-Ea_neg(1)/PhysicalConstants.R.Value).*(1./input.T)+param(2),'--r')
            %  plot(1./input.T,(-fittedParams_neg.Ea_int/PhysicalConstants.R.Value).*(1./input.T)+param(2),':k')


            figure(98)
           hold off
            plot(x_neg(index25),i0_neg(index25),'ok')
             hold on
            plot(x_neg(index0),i0_neg(index0),'ob')
            plot(x_neg(index50),i0_neg(index50),'or')
            plot(x_neg(index10),i0_neg(index10),'og')
            plot(x_neg(index40),i0_neg(index40),'og')
            plot(x_neg_eval,i0_eval_neg,'-k')
            plot(x_neg_eval,i0_eval_50_neg,'-r')
            plot(x_neg_eval,i0_eval_0_neg,'-b')
            plot(x_neg_eval,i0_eval_10_neg,'-g')
            plot(x_neg_eval,i0_eval_40_neg,'-g')
    
                hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);
step.Result.Figures{end+1} = figFilePath;

            figure(99)
           hold off
            plot(x_pos(index25),i0_pos(index25),'ok')
             hold on
            plot(x_pos(index0),i0_pos(index0),'ob')
            plot(x_pos(index50),i0_pos(index50),'or')
            plot(x_pos(index10),i0_pos(index10),'og')
            plot(x_pos(index40),i0_pos(index40),'og')
            plot(x_pos_eval,i0_eval_pos,'-k')
            plot(x_pos_eval,i0_eval_50_pos,'-r')
            plot(x_pos_eval,i0_eval_0_pos,'-b')
            plot(x_pos_eval,i0_eval_10_pos,'-g')
            plot(x_pos_eval,i0_eval_40_pos,'-g')
            % Convert fitted parameters back to struct

                hFig2 = gcf;
                % Save the figure to a .fig file
                figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
                savefig(hFig2, figFilePath);

step.Result.Figures{end+1} = figFilePath;


            for ires=1:numel(project.Resources)
                if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
                    project.Resources{ires}.Instance.NegativeElectrode.Parameters.i0_ref=fittedParams_neg.i0_ref;
                    project.Resources{ires}.Instance.NegativeElectrode.Parameters.Ea_int=fittedParams_neg.Ea_int;
                    project.Resources{ires}.Instance.NegativeElectrode.Parameters.T_int_ref=fittedParams_neg.T_int_ref;
                    project.Resources{ires}.Instance.NegativeElectrode.Parameters.alpha_a=fittedParams_neg.alpha_a;
                    project.Resources{ires}.Instance.PositiveElectrode.Parameters.i0_ref=fittedParams_pos.i0_ref;
                    project.Resources{ires}.Instance.PositiveElectrode.Parameters.Ea_int=fittedParams_pos.Ea_int;
                    project.Resources{ires}.Instance.PositiveElectrode.Parameters.T_int_ref=fittedParams_pos.T_int_ref;
                    project.Resources{ires}.Instance.PositiveElectrode.Parameters.alpha_a=fittedParams_pos.alpha_a;
                end
            end

        end
        function Z = calculateRRCImpedance(params, freq)
                    R_inf = params(1);
                    omega = 2 * pi * freq;
                   % ZW = params(2)./(sqrt(omega))+params(2)./(1i.*(omega));
                    ZCPE= 1./(params(2).*((1i.*omega).^params(3)));
                    ZL = 1i*(omega)*params(4);
                    Z = R_inf+ZCPE+ZL;
                    for i = 1:(numel(params) - 4) / 2
                        R = params(3+2 * i);
                        C = params(2 * i + 4);
                        omega = 2 * pi * freq;
                        Z = Z + R ./ (1 + 1i * omega * R * C);
                    end
            end


    end
end


classdef RedlichKisterAndEntropyFitStepType
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'Order_Polynom_Entropy', 'Type', 'double'),
                struct('Name', 'Order_Redlic_Kister', 'Type', 'double'),
                struct('Name', 'Electrode', 'Type', 'string'),
            };
        end

        % Define feasible file types
        function fileTypes = getFeasibleFileTypes()
            fileTypes = {'OCVTable','OCVInfoFile'};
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

            for iData=1:numel(inputfiles)
                if strcmp(inputfiles(iData).Type,'OCVTable')
                    OCVTableID= iData;
                elseif strcmp(inputfiles(iData).Type,'OCVInfoFile')
                    OCVInfoID=iData;
                end
    
            end

            order_poly=pp_specs.Order_Polynom_Entropy;
            order_RK=pp_specs.Order_Redlic_Kister;

            % filePath_prtocol = fullfile(projectpath,inputfiles(PtocolD).FolderPath, inputfiles(PtocolD).Filename);
            % TestPlan = BaSyTecPLNTestPlan.importFromPLN(filePath_prtocol);

            OCVtableFilePath= fullfile(projectpath,inputfiles(OCVTableID).FolderPath, inputfiles(OCVTableID).Filename);
            OCV = readtable(OCVtableFilePath);

            InfoFilePath= fullfile(projectpath,inputfiles(OCVInfoID).FolderPath, inputfiles(OCVInfoID).Filename);
            info = readtable(InfoFilePath);

            currentFolder=pwd;

            T_ref = info{1,1};

            x=OCV{:,1};
            x_save = x;
            OCV_insert = OCV{:,2};
            OCV_deinsert = OCV{:,3};
            entropy_insert = OCV{:,4};
            entropy_deinsert = OCV{:,5};

            p = polyfit(x,mean([entropy_insert,entropy_deinsert],2),order_poly);

            %Werten Sie das Polynom auf einem feineren Raster aus und plotten Sie die Ergebnisse.
            x_neu= [0.001:0.001:0.999];
            enropyfit = polyval(p,x_neu);
            
            x0=zeros(order_RK+1,1);
            lb=-ones(order_RK+1,1)*1e6;
            ub=ones(order_RK+1,1)*1e6;


            options = optimoptions(@lsqnonlin,'Display','iter','DiffMinChange',.000000000000000001,'FunctionTolerance',1e-12,'OptimalityTolerance',1e-12);
            x_in = x;
            popt = lsqnonlin(@(p)objective(p, x_in,mean([OCV_insert,OCV_deinsert],2),T_ref),x0,lb,ub,options);
            
            OCV_redlichkister = redlichKister(popt,x_neu,T_ref);


            Colors1(1,:)=[0    0.2000    0.9000];
            Colors1(2,:)=[0    0.4000    0.8000];
            Colors1(3,:)=[0    0.6000    0.7000];
            Colors1(4,:)=[0    0.8000    0.6000];
            Colors1(5,:)=[1.0000    0.2000         0];
            Colors1(6,:)=[1.0000    0.4000         0];
            Colors1(7,:)=[1.0000    0.6000         0];
            Colors1(8,:)=[1.0000    0.8000         0];

figure('Renderer', 'painters', 'Position', [10 10 800 600])
plot(x_save,OCV_insert,'o','Color',Colors1(1,:),'MarkerSize',6,'LineWidth',1.5)
hold on
plot(x_save,OCV_deinsert,'o','Color',Colors1(5,:),'MarkerSize',6,'LineWidth',1.5)
plot(x_neu,OCV_redlichkister,'k-','LineWidth',1.5)
%grid on
fontsize(24,"points")
ylim([min(OCV_insert),max(OCV_insert)])
box on
legend('Lithation','Delithation','Fit')
xlabel('$x_{Li}$ / -','Interpreter','latex')
ylabel('Electrode potential $E_0$ / V','Interpreter','latex')

hFig2 = gcf;
% Save the figure to a .fig file
figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
savefig(hFig2, figFilePath);


% Store the file path in the Result.Figures cell array
step.Result.Figures{end+1} = figFilePath;


figure('Renderer', 'painters', 'Position', [10 10 800 600])
plot(x_save,entropy_insert,'o','Color',Colors1(1,:),'MarkerSize',6,'LineWidth',1.5)
hold on
plot(x_save,entropy_deinsert,'o','Color',Colors1(5,:),'MarkerSize',6,'LineWidth',1.5)
plot(x_neu,enropyfit,'k-','LineWidth',1.5)
%grid on
fontsize(24,"points")
if min(entropy_insert)==max(entropy_insert)
else
ylim([min(entropy_insert),max(entropy_insert)])
end
box on
legend('Lithiation','Delithiation','Fit')
xlabel('$x_{Li}$ / -','Interpreter','latex')
ylabel('Entropy $S_0$ / J mol$^{-1}$ K$^{-1}$','Interpreter','latex')

hFig2 = gcf;
% Save the figure to a .fig file
figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
savefig(hFig2, figFilePath);


% Store the file path in the Result.Figures cell array
step.Result.Figures{end+1} = figFilePath;


            for ires=1:numel(project.Resources)
            if strcmp(project.Resources{ires}.Type,'P2DBatteryModel')
project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.mu0 = popt(1);
project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.coef_RK = popt(2:end);
project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.T_E_ref = T_ref;
project.Resources{ires}.Instance.(pp_specs.Electrode).Parameters.pS  = p';
            end
            end




%close all


% parmaterset.hOCV.Info=append('Parameterized at:',string(datetime('now','TimeZone','local','Format','d-MMM-y HH:mm:ss')));
% parmaterset.hOCV.Value.Args.mu0=popt(1);
% parmaterset.hOCV.Value.Args.T_ref=T_ref;
% parmaterset.hOCV.Value.Args.coef_RK=popt(2:end);
% parmaterset.hOCV.Value.Args.coef_E=p';
% 
% 
% jsonStr = jsonencode(parmaterset);
% 
% % Pretty print the JSON (optional)
% jsonStr = strrep(jsonStr, ',', sprintf(',\n'));  % Add newlines for readability
% 
% % Write the updated JSON string to a new file
% filename = json_filename;  % specify the new filename
% fid = fopen(filename, 'w');          % open file for writing
% fwrite(fid, jsonStr, 'char');        % write the JSON string to file
% fclose(fid);                         % close the file



            function error = objective(p,x,OCV_insert,T_ref)
            
               OCV = redlichKister(p,x',T_ref);
               gradfac= 0.000001;%R0.0001;
               gradOCV = ((OCV(2:end)-OCV(1:end-1)+gradfac)>0).*(OCV(2:end)-OCV(1:end-1)+gradfac);
               error = [abs((OCV'-OCV_insert));10000*gradOCV'];
               % figure(3)
               % plot(x,OCV')
               % hold on
               % plot(x,OCV_insert)
               % hold off
               % drawnow
            end
            
            function OCV=redlichKister(p,xLi,T_ref)
            mu0= p(1);
            coef = p(2:end);
            
            xLi(xLi==0.5) = 0.5 + 1e-9;
            
            iii= (0:length(coef)-1)';
            %T_ref=293+50;
            F= 96485.332123;
            R=8.314;
            
                        for i = 1:length(xLi)
                            x =xLi(i);
                            OCV(i) = -mu0 / F + ((R * T_ref) / F) .* log((1-x)./x) + (1/F) .* sum(coef .* ((2.*x-1).^(iii+1)- ((2.*iii.*x.*(1-x)) ./ ((2.*x-1).^(1-iii)))));
                        end
            
            
            end

      
        end

    end
end

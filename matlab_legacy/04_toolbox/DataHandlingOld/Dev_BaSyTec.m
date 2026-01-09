%% Universität Bayreuth - Methoden des Batteriemanagements
% Description: 
%
% Created by: Felix Schomburg - 28.04.2023
% Revised by: 

classdef Dev_BaSyTec < handle 
    %UNTITLED8 Summary of this class goes here
    %   Detailed explanation goes here
    properties (Constant)
        % Declare the variables that shall be copied
        ORG_Name_HC = ["x_Time_h_","t_Step_h_","U_V_","I_A_","Ah_Ah_","Ah_Step","Urp_V_","Urn_V_","Climate_T", "DateTime"];
        ORG_Unit_HC = ["s","s","V","I","As","As","V","V","°C",""];

        MBM_Name_HC = ["t","t_step","U","I","Q","Q_step","Phi_Pos","Phi_Neg","T", "DateTime"];
        MBM_Unit_HC = ["s","s","V","I","As","As","V","V","°C",""];

        ORG_Name_HC2 = ["x_Time_h_","t_Step_h_","U_V_","I_A_","Ah_Ah_","Ah_Step","Urp_V_","Urn_V_","Climate_T"];
        ORG_Unit_HC2 = ["s","s","V","I","As","As","V","V","°C"];

        MBM_Name_HC2 = ["t","t_step","U","I","Q","Q_step","Phi_Pos","Phi_Neg","T"];
        MBM_Unit_HC2 = ["s","s","V","I","As","As","V","V","°C"];

        ORG_Name_FC = ["x_Time_h_","t_Step_h_","U_V_","I_A_","Ah_Ah_","Ah_Step","Climate_T","Line"]; % ,"Climate_T"
        ORG_Unit_FC = ["s",        "s",        "V",   "I",   "As",    "As", "°C","-"];

        MBM_Name_FC = ["t","t_step","U","I","Q","Q_step","T","Line"]; % ,"T"
        MBM_Unit_FC = ["s","s","V","I","As","As","°C","-"]; %,"°C"

    end

    methods (Static)
        function [retDS,retTS] = LoadFile_TimeDomain(path, info, opts, optsread)

            arguments
                path      
                info.Type = "Full" % Cell type
                info.Src  = "Exp"  % Source
                opts.Unique = false
                optsread.NumHeaderLines = 12
                optsread.Delimiter = ','
            end

            %
            switch info.Type
                case "Full"
                    org_name = Dev_BaSyTec.ORG_Name_FC;
                    mbm_name = Dev_BaSyTec.MBM_Name_FC;
        
                    mbm_unit = Dev_BaSyTec.MBM_Unit_FC;
                case "Half2"
                    org_name = Dev_BaSyTec.ORG_Name_HC2;
                    mbm_name = Dev_BaSyTec.MBM_Name_HC2;
        
                    mbm_unit = Dev_BaSyTec.MBM_Unit_HC2;

                case "Half"
                    org_name = Dev_BaSyTec.ORG_Name_HC;
                    mbm_name = Dev_BaSyTec.MBM_Name_HC;
        
                    mbm_unit = Dev_BaSyTec.MBM_Unit_HC;
            end

            % Read in the table
            argsread = namedargs2cell(optsread);
            tbl = readtable(path, argsread{:});

            % Determine the number of data points
            n = height(tbl);

            % Detect a new step
            fnCmp = @(i) tbl.Line(i) ~= tbl.Line(i+1);
            tf = arrayfun(@(i) fnCmp(i),1:n-1);

            % Find the indices
            id.change = find(tf);
            % Split indices into 2 column vector
            id.sort = sort([id.change, id.change+1]);

            % Add additional entry if first id is ~= 1
            id_beg = id.sort(1);
            if id_beg ~= 1
                id.sort = [1, id.sort];
            end

            % Add additional entry if las id is ~= to the number of the
            % table entries
            id_end = id.sort(end);
            if id_end ~= n
                id.sort = [id.sort, n];
            end
            
            % Delete duplicates if requested
            if opts.Unique
                id.sort = unique(id.sort);
            end

            % Rearange the sorted ids
            id.step = reshape(id.sort,2,[]);

            % Get the number of steps
            nStep = size(id.step,2);

            for ii = 1:nStep

                range = id.step(1,ii):id.step(2,ii);

                %% Retrieve infos about the test plan
                switch tbl.Command{range(1)}
                    case 'Pause'
                        policy = CtrlPol.OC;
                        chdir  = ChDir.UnDef;

                    case 'Charge'
                        policy = CtrlPol.CC;
                        chdir  = ChDir.Ch;

                    case 'Discharge'
                        policy = CtrlPol.CC;
                        chdir  = ChDir.Dch;

                    otherwise
                        policy = CtrlPol.UnDef;
                        chdir  = ChDir.UnDef;
                end

                %% Copy the measured data and rename the entries to MBM standart
                data = [];
                data = tbl(range,org_name);
                data.Properties.VariableNames = mbm_name;

                %% Conversion to SI units, adjustment of the current direction and creation of the datastep obj
                % Units
                data.Q = data.Q * 3600; % Conversion from Ah to As
                data.Q_step = data.Q_step * 3600; % Conversion from Ah to As

                data.t = data.t * 3600; % Conversion from h to s
                data.t_step = data.t_step * 3600; % Conversion from h to s

                data.Properties.VariableUnits = mbm_unit; % Updating the table units

                % Current direction
                data.I = data.I;
                data.Q = data.Q;
                data.Q_step = data.Q_step;

                % Conver the time stamps to a Matlab datetime class
                if info.Type =="Half"
                infmt = "dd.MM.yyyy HH:mm:ss";
                data.DateTime = datetime(data.DateTime, "InputFormat",infmt, "Format", "dd-MM-yyyy HH:mm:ss");
                end
                
                % Create TStep and store the data
                %retTS(1,ii) = TStep_Cycler();
                retTS(1,ii).CtrlPolicy = policy;
                retTS(1,ii).CtrlChDir  = chdir;
                % 
                % args_info = namedargs2cell(info);
                % 
                % retDS(1,ii) = DStep_Cycler(retTS(1,ii),args_info{:});
                % retDS(1,ii).SetData_t(data);
                retDS(1,ii).Data_t=data;
            end
        end
    end
end
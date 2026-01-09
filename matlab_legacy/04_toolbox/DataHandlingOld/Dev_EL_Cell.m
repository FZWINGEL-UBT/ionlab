%% Universität Bayreuth - Methoden des Batteriemanagements
% Description:
%
% Created by: Felix Schomburg - 28.04.2023
% Revised by:

classdef Dev_EL_Cell < handle
    %UNTITLED8 Summary of this class goes here
    %   Detailed explanation goes here
    properties (Constant)
        % Declare the variables that shall be copied
        ORG_Name_Cont = ["t","t_step","V12","V1R","V2R","I12","Q1","Qcd","T"];
        ORG_Unit_Cont = ["s","s","V","V","V","mA","mAh","mAh","degC"];

        MBM_Name_Cont = ["t","t_step","U","Phi_Pos","Phi_Neg","I","Q","Q_step","T"];
        MBM_Unit_Cont = ["s","s","V","I","As","As","V","V","°C"];

        % Declare the variables that shall be copied
        ORG_Name_EIS = ["freq","Re_Z12_","Im_Z12_","Re_Z1_","Im_Z1_","Re_Z2_","Im_Z2_","t"];
        ORG_Unit_EIS = ["Hz","Ohm","Ohm","Ohm","Ohm","Ohm","Ohm","s"];

        MBM_NAME_EIS = ["f","Re","Im","Re_Pos","Im_Pos","Re_Neg","Im_Neg","t"];
        MBM_UNIT_EIS = ["Hz","Ohm","Ohm","Ohm","Ohm","Ohm","Ohm","s"];

    end

    methods (Static)
        function ret = LoadFile(path)


        end

        function [retDS,retTS] = LoadFile_TimeDomain(path, info)

            arguments
                path      
                info.Type = "Full" % Cell type
                info.Src  = "Exp"  % Source
            end

            %% Read in the table
            tbl = readtable(path);

            % Delete 1. line as it NaN values
            tbl(1,:) = [];

            % Determine the number of data points
            n = height(tbl);

            % Detect a new step
            fnCmp = @(i) tbl.step(i) ~= tbl.step(i+1);
            tf = arrayfun(@(i) fnCmp(i),1:n-1);

            % Find the indices
            id.change = find(tf);
            % Split indices into 2 column vector with 1. start and 2. end indices
            id.step = reshape(unique([1, id.change, id.change+1, n]),2,[]);

            nstep = size(id.step,2);
 
            for ii = 1:nstep

                range = id.step(1,ii):id.step(2,ii);

                %% Retrieve infos about the test plan
                switch tbl.c_d{range(1)}
                    case 'auto'
                        chdir  = ChDir.UnDef;
                    case 'c'
                        chdir  = ChDir.Ch;
                    case 'd'
                        chdir  = ChDir.Dch;
                end
                switch tbl.type{range(1)}
                    case 'OCV'
                        policy = CtrlPol.OC;
                    case 'CV'
                        policy = CtrlPol.CV;
                    case 'CC'
                        policy = CtrlPol.CC;
                    case 'GEIS'
                        policy = CtrlPol.EIS;
                end

                %% Copy the measured data and rename the entries to MBM standart
                data = tbl(range, Dev_EL_Cell.ORG_Name_Cont);
                data.Properties.VariableNames = Dev_EL_Cell.MBM_Name_Cont;

                %% Conversion to SI units, adjustment of the current direction and creation of the datastep obj
                % Units
                data.Q = data.Q * 3.6; % Conversion from mAh to As
                data.Q_step = data.Q_step * 3.6; % Conversion from mAh to As

                data.Properties.VariableUnits = Dev_EL_Cell.MBM_Unit_Cont; % Updating the table units

                % Create TStep and store the data
                retTS(1,ii) = TStep_Cycler();
                retTS(1,ii).CtrlPolicy = policy;
                retTS(1,ii).CtrlChDir  = chdir;

                args_info = namedargs2cell(info);

                retDS(1,ii) = DStep_Cycler(retTS(1,ii),args_info{:});
                retDS(1,ii).SetData_t(data);
            end
        end

        function [dstep, tstep] = LoadFile_FreqDomain(path)

            %% Read in the table
            tbl = readtable(path);

            % Delete 1. line as it NaN values
            tbl(1,:) = [];

            % Determine the number of data points
            n = height(tbl);

            %% Obtain the number of EIS measurements and detect the start indices
            fnCmp = @(i) tbl.freq(i+1) > tbl.freq(i);
            tf = arrayfun(@(i) fnCmp(i), 1:n-1);
            % Find the indices
            id.change = find(tf);
            % Split indices into 2 column vector with 1. start and 2. end indices
            id.step = reshape(unique([1, id.change, id.change+1, n]),2,[]);

            nEIS = size(id.step,2);

            %% Copy the measurement data and obtain infos

            for ii = 1:nEIS

                range = id.step(1,ii):id.step(2,ii);

                % Copy the measured data and rename the entries to MBM standart
                data = tbl(range, Dev_EL_Cell.ORG_Name_EIS);
                data.Properties.VariableNames = Dev_EL_Cell.MBM_NAME_EIS;
                data.Properties.VariableUnits = Dev_EL_Cell.MBM_UNIT_EIS;

                % Create the TStep object
                tstep(ii) = TStep(...
                    "CtrlPolicy", CtrlPol.GEIS,... % Ctrl_Policy
                    "CtrlChDir", ChDir.UnDef,...  % Ctrl_ChDir
                    "SetPhyProp", "I",...         % SetPhyProp
                    "SetFreq", data.f);           % SetFreq

                % Create DStep obj
                dstep(ii) = DStep(tstep, [], data);

            end
        end
    end
end
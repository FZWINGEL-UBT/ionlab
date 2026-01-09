%% Universität Bayreuth - Methoden des Batteriemanagements
% Description: 
%
% Created by: Felix Schomburg - 28.04.2023
% Revised by: 

classdef Dev_Thales < handle 
    %UNTITLED8 Summary of this class goes here
    %   Detailed explanation goes here

    properties (Constant)
        % Declarations
        ORG_NAME   = ["frequency_Hz_", "impedance____", "impedance_____", "significance", "time_s_"];
        ORG_UNIT   = ["Hz","Ohm","Ohm","-","s"];
        NUM_HEADER = 0;

        MBM_NAME   = ["f","Re","Im","Significance","t"];
        MBM_UNIT   = ["Hz","Ohm","Ohm","-","s"];
    end

    methods (Static)
        function [dstep, tstep] = LoadFile_FreqDomain(path, info)

            arguments
                path
                info.Dom  = "Time" % Time/Frequence Domain       
                info.Type = "Full" % Cell type
                info.Src  = "Exp"  % Source
            end

            % Read in the table
            tbl = readtable(path, 'NumHeaderLines', Dev_Thales.NUM_HEADER);

            % Copy the data and name the columns in the mbm EIS standart
            data = tbl(:, Dev_Thales.ORG_NAME);
            data.Properties.VariableNames = Dev_Thales.MBM_NAME;
            data.Properties.VariableUnits = Dev_Thales.MBM_UNIT;
            
            % Create the TStep object
            tstep = TStep(...
                "CtrlPolicy", CtrlPol.GEIS,... % Ctrl_Policy
                "CtrlChDir", ChDir.UnDef,...  % Ctrl_ChDir
                "SetPhyProp", "I",...         % SetPhyProp
                "SetFreq", data.f);           % SetFreq
                
            % Create DStep obj
            args_info = namedargs2cell(info);

            dstep = DStep(args_info{:});
            dstep.SetData(data);
        end

        function [dstep, tstep] = LoadFile_FreqDomain_3Elec(path, info)

            arguments
                path
                info.Dom  = "Time" % Time/Frequence Domain       
                info.Type = "Half" % Cell type
                info.Src  = "Exp"  % Source
            end

            % Read in the table
            tbl.Full = readtable(path.Full, 'NumHeaderLines', Dev_Thales.NUM_HEADER);
            tbl.Neg = readtable(path.Neg, 'NumHeaderLines', Dev_Thales.NUM_HEADER);
            tbl.Pos = readtable(path.Pos, 'NumHeaderLines', Dev_Thales.NUM_HEADER);

            % Copy the data and name the columns in the mbm EIS standart
            data = tbl.Full(:, Dev_Thales.ORG_NAME);
            data.Properties.VariableNames = Dev_Thales.MBM_NAME;
            data.Properties.VariableUnits = Dev_Thales.MBM_UNIT;

            data = addvars(data,...
                tbl.Neg.impedance____,tbl.Neg.impedance_____,...
                tbl.Pos.impedance____,tbl.Pos.impedance_____,...
                'NewVariableNames',{'Re_Neg','Im_Neg','Re_Pos','Im_Pos'});
            
            % Create the TStep object
            tstep = TStep(...
                "CtrlPolicy", CtrlPol.GEIS,... % Ctrl_Policy
                "CtrlChDir", ChDir.UnDef,...  % Ctrl_ChDir
                "SetPhyProp", "I",...         % SetPhyProp
                "SetFreq", data.f);           % SetFreq
                
            % Create DStep obj
            args_info = namedargs2cell(info);

            dstep = DStep(args_info{:});
            dstep.SetData(data);
        end
    end
end
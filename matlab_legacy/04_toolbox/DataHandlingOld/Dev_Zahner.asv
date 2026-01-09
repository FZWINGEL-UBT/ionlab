%% Universität Bayreuth - Methoden des Batteriemanagements
% Description: 
%
% Created by: Felix Schomburg - 28.04.2023
% Revised by: 

classdef Dev_Zahner < handle 
    %UNTITLED8 Summary of this class goes here
    %   Detailed explanation goes here

    properties (Constant)
        % Declarations
        ORG_NAME = ["Frequency_Hz", "impedance", "impedance_R_Ohm", "impedance_I_Ohm", "Impedance_Ohm", "Phase_deg"];
        ORG_UNIT = ["Hz","Ohm","Ohm","Ohm","-","Ohm","°"];
        NUM_HEADER = 18;

        MBM_NAME   = ["f","Z","Re","Im", "Impedance_Ohm","Phase_deg"];
        MBM_UNIT   = ["Hz","Ohm","Ohm","Ohm","Ohm","°"];
    end

    methods (Static)
        function [dstep, tstep] = LoadFile(path, opts)

            arguments
                path
                opts.type = "rect"
            end

            % Read in the header
            fid = fopen(path,'r');
            txt = cell(Dev_Zahner.NUM_HEADER,1);
            for ii = 1:Dev_Zahner.NUM_HEADER
                txt(ii) = {fgetl(fid)};
            end
            fclose(fid);

            % Read in the table
            tbl = readtable(path, 'NumHeaderLines', Dev_Zahner.NUM_HEADER);

            switch opts.type
                case "polar"

                    tbl.impedance_R_Ohm = tbl.Impedance_Ohm .* cos(deg2rad(tbl.Phase_deg));
                    tbl.impedance_I_Ohm = tbl.Impedance_Ohm .* sin(deg2rad(tbl.Phase_deg));

                case "rect"
                    
                    tbl.impedance = tbl.impedance_R_Ohm + 1i .* tbl.impedance_I_Ohm;

                    tbl.Impedance_Ohm = sqrt(tbl.impedance_R_Ohm.^2 + tbl.impedance_I_Ohm.^2);
                    tbl.Phase_deg = atan(-tbl.impedance_I_Ohm ./ tbl.impedance_R_Ohm);
            end

            if sum(tbl.impedance_R_Ohm < 0) > 0.5 * height(tbl)
                tbl.impedance_R_Ohm = -1 * tbl.impedance_R_Ohm;
            end

            if sum(tbl.impedance_I_Ohm > 0) > 0.5 * height(tbl)
                tbl.impedance_I_Ohm = -1 * tbl.impedance_I_Ohm;
            end
            
            tbl.impedance = tbl.impedance_R_Ohm + 1i .* tbl.impedance_I_Ohm;

            % Copy the data and name the columns in the mbm EIS standart
            data = tbl(:, Dev_Zahner.ORG_NAME);
            data.Properties.VariableNames = Dev_Zahner.MBM_NAME;
            data.Properties.VariableUnits = Dev_Zahner.MBM_UNIT;

            % Extract test data from header
            ampl.str  = extractAfter(txt{5},'Ampl: ');
            ampl.unit = ampl.str(isstrprop(ampl.str,'alpha'));

            % Get the unit to scale the set value
            switch extractBefore(ampl.unit,'A')
                case 'u'
                    mag = 1e-6;
                case 'm'
                    mag = 1e-3;
                case 'k'
                    mag = 1e3;
                case 'M'
                    mag = 1e6;
            end
            % Adjust the value of the amplitude
            ampl.val = str2double(ampl.str(isstrprop(ampl.str,'digit'))) * mag;
            
            % Create the TStep object
            tstep = TStep_EIS(...
                "CtrlPolicy", CtrlPol.EIS,... % Ctrl_Policy
                "CtrlChDir", ChDir.UnDef,...  % Ctrl_ChDir
                "SetConPhyProp", "I",...         % SetPhyProp
                "SetConAmpl", ampl.val,...      % SetValue
                "SetConFreq", data.f);           % SetFreq
                
            % Create DStep obj
            dstep = DStep_EIS(tstep, data);
        end

        function [dstep, tstep] = LoadFile_FreqDomain_3Elec(path)

            [dstep, tstep] = Dev_Zahner.LoadFile(path.Full);

            [dstep_neg, ~] = Dev_Zahner.LoadFile(path.Neg);
            dstep.Data_f.Re_Neg = dstep_neg.Re;
            dstep.Data_f.Im_Neg = dstep_neg.Im;

            [dstep_pos, ~] = Dev_Zahner.LoadFile(path.Pos);
            dstep.Data_f.Re_Pos = dstep_pos.Re;
            dstep.Data_f.Im_Pos = dstep_pos.Im;
        end
        function [dstep, tstep] = LoadFile_FreqDomain_3Elec_polar(path)

            [dstep, tstep] = Dev_Zahner.LoadFile(path.Full,'type','polar');

            [dstep_neg, ~] = Dev_Zahner.LoadFile(path.Neg,'type','polar');
            dstep.Data_f.Re_Neg = dstep_neg.Re;
            dstep.Data_f.Im_Neg = dstep_neg.Im;

            [dstep_pos, ~] = Dev_Zahner.LoadFile(path.Pos,'type','polar');
            dstep.Data_f.Re_Pos = dstep_pos.Re;
            dstep.Data_f.Im_Pos = dstep_pos.Im;
        end
    end
end
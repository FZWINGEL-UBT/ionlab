%% Universität Bayreuth - Methoden des Batteriemanagements
% Description:
%
% Created by: Felix Schomburg - 28.04.2023
% Revised by:

classdef DStep < handle & TStep

    properties
        % Time/Frequence Domain
        Dom
        % Cell type
        Type
        % Source
        Src

        %% Time Domain - Full Cell
        t            % time / s
        t_step       % time of step / s
        U            % cell voltage / V
        I            % cell current / A
        Q            % charge troughput since protocol start / As
        Q_step       % charge troughput of the current step / As
        T            % Temperature / K

        %% Time Domain - Half cell
        Phi_Neg      % half cell potential of the neg. electrode / V
        Phi_Pos      % half cell potential of the pos. electrode / V

        %% Time Domain - P2D Model
        %Q_Red        % charge reduced due to reduction reactions since protocol start / As
        L0_SEI        % charge bound in the SEI since protocol start / As
        L_SEI        % effective SEI thickness / m
        n_Li_Plating   %
        n_Li_Dead   %
        eps_loss_SEI
        eps_loss_plating
        eps_loss_plating_dead
        phi_eq_Neg   % Equivalent potential at the particle surface / V
        phi_eq_Pos   % Equivalent potential at the particle surface / V
        phi_AM_Neg   % Potential in the solid/liquid phase / V
        phi_AM_Pos   % Potential in the solid/liquid phase / V
        phi_Elyte    % Potential in the solid/liquid phase / V
        DeltaPhi_Neg % Potential at the solid|liquid interface in the respective electrode / V
        DeltaPhi_Pos % Potential at the solid|liquid interface in the respective electrode / V
        eta_Neg      % Overpotential at the solid|liquid interface in the respective electrode / V
        eta_Pos      % Overpotential at the solid|liquid interface in the respective electrode / V
        cLi_Neg      % Li concentration in the neg. electrode / m^-3
        cLi_Pos      % Li concentration in the pos. electrode / m^-3
        cLi_Elyte    % Li concentration in the electrolyte / m^-3
        xLi_Surf_Neg % Stochomateric coefficient at particle surface / -
        xLi_Surf_Pos % Stochomateric coefficient at particle surface / -
        cLi_Surf_Neg % Lithium concentration at particle surface / m^-3
        cLi_Surf_Pos % Lithium concentration at particle surface / m^-3

        %% Frequence domain
        f            % frequence / Hz
        Re           % real part of full cell impedance / Ohm
        Im           % imaginary part of full cell impedance / Ohm
        Re_Neg       % real part of half cell (neg. electrode) impedance / Ohm
        Im_Neg       % imaginary part of half cell (neg. electrode) impedance / Ohm
        Re_Pos       % real part of half cell (pos. electrode) impedance / Ohm
        Im_Pos       % imaginary part of half cell (pos. electrode) impedance / Ohm
    end

    properties (Dependent)
        ndp % number of data points in time domain

        CtrlPol
        CtrlDir
    end

    methods
        %% Constructor
        function obj = DStep(inTStep, inData, inMeta)
            arguments
                inTStep = TStep()
                inData = struct()
                inMeta.Dom = "Time"
                inMeta.Type = "Full"
                inMeta.Src = "Exp"
            end

            %% Copy the meta infos
            for fn = fieldnames(inMeta)'
                obj.(fn{1}) = inMeta.(fn{1});
            end

            %% Copy the given data
            obj.SetData(inData);

            %% Copy the infos of the TStep
            TStep.CopyPropValues(obj, inTStep);
        end

        %% Get/Set Methods
        function ret = get.CtrlPol(obj)

            switch obj.Dom
                case 'Time'
                    n = numel(obj.t);
                case 'Freq'
                    n = 1;
                otherwise
                    % Should not be here
            end

            ret = repmat(obj.CtrlPolicy, n, 1);
        end

        function ret = get.CtrlDir(obj)
        
            switch obj.Dom
                case 'Time'
                    n = numel(obj.t);
                case 'Freq'
                    n = 1;
                otherwise
                    % Should not be here
            end
            
            ret = repmat(obj.CtrlChDir, n, 1);
        end

        function SetData(obj, in)

            switch class(in)
                case 'DStep'
                    DStep.CopyPropValues(obj, in);

                case 'struct'
                    for fn = fieldnames(in)'

                        if ~isprop(obj, fn{1})
                            continue;
                        end
                        obj.(fn{1}) = in.(fn{1});
                    end

                case 'table'
                    for fn = in.Properties.VariableNames
                        if isprop(obj, fn{1})
                            obj.(fn{1}) = in.(fn{1});
                        end
                    end

                case 'cell'
                    obj.SetData(in{1});

                otherwise

            end
        end

        function ret = get.ndp(obj)
            ret = numel(obj.t);
        end

        %% Utility
        function hL = Plot(obj,xVar,yVar,opts,lopts)
            arguments
                obj
                xVar %TODO: input check mustBe a column name of obj
                yVar %TODO: input check mustBe a column name of obj
                opts.MarkRegionX (1,1) = false
                opts.MarkRegionY (1,1) = false
                opts.MarkFaceColor = "#e0e0e0"
                lopts.?matlab.graphics.chart.primitive.Line
            end

            largs = namedargs2cell(lopts);

            xdata = obj.(xVar);
            ydata = obj.(yVar);

            hL = plot(xdata, ydata,largs{:});

            if opts.MarkRegionX
                xregion(min(xdata),max(xdata), "FaceColor",opts.MarkFaceColor);
            end
            if opts.MarkRegionY
                yregion(min(ydata),max(ydata), "FaceColor",opts.MarkFaceColor);
            end
        end

        function h = Plot_t(obj, lopts)
            arguments
                obj
                lopts.?matlab.graphics.chart.primitive.Line
            end

            h = CreateAxes_TimeDomain_Overview();

            isHC = obj.Type == "Half";

            %% Create default overview lines
            largs = namedargs2cell(lopts);
            h.Line = AddLines_TimeDomain_OverviewSeq(h, isHC, largs{:});

            %% Plot the data
            % Full clel voltage
            h.Line.U.XData = obj.t;
            h.Line.U.YData = obj.U;

            % Potential neg. electrode
            h.Line.Phi_Neg.XData = obj.t;
            h.Line.Phi_Neg.YData = obj.Phi_Neg;

            % Potential pos. electrode
            h.Line.Phi_Pos.XData = obj.t;
            h.Line.Phi_Pos.YData = obj.Phi_Pos;

            % Current
            h.Line.I.XData = obj.t;
            h.Line.I.YData = obj.I;

            % Capacity
            h.Line.Q.XData = obj.t;
            h.Line.Q.YData = obj.Q;

            % Ctrl_Pol
            h.Line.CtrlPol.XData = obj.t;
            h.Line.CtrlPol.YData = obj.CtrlPol;

            %% Create legend
            leg = h.Line.U;
            str = {'cel voltage / V'};
            if isHC
                leg = [leg, h.Line.Phi_Neg, h.Line.Phi_Pos];
                str = [str, 'neg. potential vs Li / V','pos. potential vs Li / V'];
            end
            h.Lgd = legend(h.Ax.U,...
                leg, str,...
                'Location','northoutside',...
                'NumColumns',3,...
                'AutoUpdate','off');
        end

        function h = Plot_f(obj, copts, lopts)
            arguments
                obj
                copts.Full =  [0.13   0.13   0.13]
                copts.Neg  =  [0      0.4470 0.7410]
                copts.Pos  =  [0.6350 0.0780 0.1840]
                lopts.?matlab.graphics.chart.primitive.Line
            end

            isHC = obj.Type == "Half";

            %% Create default overview lines
            largs = namedargs2cell(lopts);

            h.Axes = CreateAxes_FreqDomain_Impedanz();
            hold(h.Axes,'on');
            axis(h.Axes,'equal');

            %% Plot the data
            h.Line.Full = plot(h.Axes, obj.Tbl_f.Re, obj.Tbl_f.Im, largs{:}, 'Color', copts.Full);
            leg = h.Line.Full;
            str = {'full cell'};

            if isHC
                h.Line.Neg = plot(h.Axes, obj.Tbl_f.Re_Neg, obj.Tbl_f.Im_Neg, largs{:}, 'Color', copts.Neg);
                h.Line.Pos = plot(h.Axes, obj.Tbl_f.Re_Pos, obj.Tbl_f.Im_Pos, largs{:}, 'Color', copts.Pos);

                leg = [leg, h.Line.Neg, h.Line.Pos];
                str = [str, 'neg. elec.','pos. elec.'];
            end

            %% Create legend
            h.Lgd = legend(h.Axes,...
                leg, str,...
                'Location','northwest',...
                'NumColumns',1,...
                'AutoUpdate','off');
        end
    end

    methods (Static)
        %% Copy
        function CopyPropValues(cp, src)

            c = metaclass(src);
            p = c.Properties;

            for k = 1:length(p)

                % Do not copy the property if it is noncopyable or of this
                % object type
                if p{k}.NonCopyable || ~strcmp(p{k}.DefiningClass.Name,'DStep')
                    %TODO: warning
                    continue;
                end

                cp.(p{k}.Name) = src.(p{k}.Name);
            end
        end
    end
end
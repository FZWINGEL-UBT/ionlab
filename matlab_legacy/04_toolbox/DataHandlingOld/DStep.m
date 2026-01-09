%% Universität Bayreuth - Methoden des Batteriemanagements
% Description:
%
% Created by: Felix Schomburg - 28.04.2023
% Revised by:

classdef DStep < handle & matlab.mixin.indexing.RedefinesDot

    properties
        Parent

        % Cell type
        Type
        % Source
        Src
        
        %% TStep
        hTStep

        %% Data
        % Time Domain
        Data_t
        % Freq Domain
        Data_f

    end

    properties (Dependent)
        ndp_t % number of data points in time domain
        ndp_f % number of data points in freq domain

        VarNames
        VarNames_t
        VarNames_f
    end

    methods
        %% Constructor
        function obj = DStep(hTStep, args_data, args_meta)
            arguments
                hTStep
                args_data.Data_t = struct()
                args_data.Data_f = struct()
                args_meta.Type = "Full"
                args_meta.Src = "Exp"
                args_meta.Parent = []
            end


            %% Assign TStep object handle
            args_meta.hTStep = hTStep;

            %% Copy the meta infos
            for fn = fieldnames(args_meta)'
                obj.(fn{1}) = args_meta.(fn{1});
            end

            %% Copy the given data
            obj.SetData_t(args_data.Data_t);
            obj.SetData_f(args_data.Data_f);
        end

        %% Get/Set Methods
        function ret = get.VarNames(obj)
            ret = [obj.VarNames_t, obj.VarNames_f];
        end

        function ret = get.VarNames_t(obj)
            ret = string(obj.Data_t.Properties.VariableNames);
        end
        
        function ret = get.VarNames_f(obj)
            ret = string(obj.Data_f.Properties.VariableNames);
        end

        function SetData_t(obj, in)

            if isempty(in)
                % Init empty table
                vartypes = ["double","double","CtrlPol","ChDir","double","double","double","double"]; 
                varnames = ["t","t_step","CtrlPol","ChDir","U","I","Q","Q_step"];
    
                if strcmp(obj.Type, "Half")
                    vartypes = [vartypes, "double","double"];
                    varnames = [varnames, "Phi_Neg","Phi_Pos"];
                end
                
                sz = [0 numel(vartypes)];
                obj.Data_t = table('Size',sz, 'VariableTypes',vartypes, 'VariableNames',varnames);

                return;
            end

            switch class(in)
                case 'DStep'
                    DStep.CopyPropValues(obj, in);

                case 'struct'
                    % Convert the struct to a table and update the obj
                    % table by calling the function again
                    tbl = struct2table(in);
                    obj.SetData_t(tbl);
                
                case 'cell'
                    % Init empty table
                    obj.SetData_t(in{1});

                case 'table'
                    % Copy the passed table
                    obj.Data_t = in;

                    % Add or overwrite the CtrlPolicy
                    ctrlpol = repmat(obj.CtrlPolicy, height(obj.Data_t), 1);
                    if strcmp(obj.VarNames_t, 'CtrlPol')
                        obj.Data_t.CtrlPolicy = ctrlpol;
                    else
                        obj.Data_t = addvars(obj.Data_t, ctrlpol,'After','t_step','NewVariableNames','CtrlPol');
                    end

                    % Add or overwrite the ChDir
                    ctrlchdir = repmat(obj.CtrlChDir, height(obj.Data_t), 1);
                    if strcmp(obj.VarNames_t, 'ChDir')
                        obj.Data_t.ChDir = ctrlchdir;
                    else
                        obj.Data_t = addvars(obj.Data_t, ctrlchdir,'After','CtrlPol','NewVariableNames','ChDir');
                    end

                otherwise
                    %TODO: Error
            end
        end

        function SetData_f(obj, in)

            if isempty(in)
                % Init empty table
                vartypes = ["double","double","double"];
                varnames = ["f","Re","Im"];

                if strcmp(obj.Type, "Half")
                    vartypes = [vartypes, "double","double","double","double"];
                    varnames = [varnames, "Re_Neg","Im_Neg","Re_Pos", "Im_Pos"];
                end

                sz = [0 numel(vartypes)];
                obj.Data_f = table('Size',sz, 'VariableTypes',vartypes, 'VariableNames',varnames);

                return;
            end

            switch class(in)
                case 'DStep'
                    DStep.CopyPropValues(obj, in);

                case 'struct'
                    % Convert the struct to a table and update the obj
                    % table by calling the function again
                    tbl = struct2table(in);
                    obj.SetData_f(tbl);
                
                case 'cell'
                    % Init empty table
                    obj.Data_f = in{1};

                case 'table'
                    % Copy the passed table
                    obj.Data_f = in;

                otherwise
                    %TODO: Error

            end
        end

        function ret = get.ndp_t(obj)
            ret = size(obj.Data_t,1);
        end

        function ret = get.ndp_f(obj)
            ret = size(obj.Data_t,1);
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
    
    %% Overwrite dot reference
    methods (Access=protected)
        function varargout = dotReference(obj,indexOp)
            
            if any(strcmp(obj.VarNames_t, indexOp(1).Name))
                [varargout{1:nargout}] = obj.Data_t.(indexOp);
                return;
            end
            if any(strcmp(obj.VarNames_f, indexOp(1).Name))
                [varargout{1:nargout}] = obj.Data_f.(indexOp);
                return;
            end
            [varargout{1:nargout}] = obj.(indexOp);
        end
    
        function obj = dotAssign(obj,indexOp,varargin)

            if any(strcmp(obj.VarNames_t, indexOp(1).Name))
                [obj.Data_f.(indexOp)] = varargin{:};
                return;
            elseif any(strcmp(obj.VarNames_f, indexOp(1).Name))
                [obj.Data_t.(indexOp)] = varargin{:};
                return;
            end
            [obj.(indexOp)] = varargin{:};            
        end
        
        function n = dotListLength(obj,indexOp,indexContext)
            if any(strcmp(obj.VarNames, indexOp(1).Name))
                n = listLength(obj.Data_f,indexOp,indexContext);
                return;
            end
            n = listLength(obj,indexOp,indexContext);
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
                if p{k}.NonCopyable || ~strcmp(p{k}.DefiningClass.Name, class(cp))
                    %TODO: warning
                    continue;
                end

                cp.(p{k}.Name) = src.(p{k}.Name);
            end
        end
    end
end
%% Universität Bayreuth - Methoden des Batteriemanagements
% Description:
%
% Created by: Felix Schomburg - 28.04.2023
% Revised by:

classdef DStep_CYCV < handle & matlab.mixin.indexing.RedefinesDot & TStep_CYCV

    properties
        % Cell type
        Type
        % Source
        Src

        %% Data - Time Domain
        Data_t 

        Data_Cyc % seperated data for each cycle
    end

    properties (Dependent)
        ndp_t % number of data points in time domain

        VarNames
        VarNames_t
    end

    methods
        %% Constructor
        function obj = DStep_CYCV(inTStep, inData, inMeta)
            arguments
                inTStep = TStep_CYCV()
                inData = []
                inMeta.Type = "Full"
                inMeta.Src = "Exp"
                inMeta.Parent = []
            end

            %% Copy the meta infos
            for fn = fieldnames(inMeta)'
                obj.(fn{1}) = inMeta.(fn{1});
            end

            %% Copy the given data
            obj.SetData_t(inData);

            %% Copy the infos of the TStep
            TStep_CYCV.CopyPropValues(obj, inTStep);
        end

        %% Get/Set Methods
        function ret = get.VarNames(obj)
            ret = [obj.VarNames_t];
        end
        
        function ret = get.VarNames_t(obj)
            ret = string(obj.Data_t.Properties.VariableNames);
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
                case 'DStep_CYCV'
                    DStep_CYCV.CopyPropValues(obj, in);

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
                    if strcmp(obj.VarNames_t, 'CtrlPolicy')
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

        function ret = get.ndp_t(obj)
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

            hL = plot(xdata,ydata, largs{:});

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
            
            tfHC = obj.Type == "Half";
            
            %% Create default overview lines
            largs = namedargs2cell(lopts);
            h.Line = AddLines_TimeDomain_OverviewSeq(h, tfHC, largs{:});
            
            %% Plot the data
            % Full clel voltage
            h.Line.U.XData = obj.t;
            h.Line.U.YData = obj.U;
            
            % Current
            h.Line.I.XData = obj.t;
            h.Line.I.YData = obj.I;
            
            % Capacity
            h.Line.Q.XData = obj.t;
            h.Line.Q.YData = obj.Q;
            
            % Ctrl_Pol
            h.Line.CtrlPol.XData = obj.t;
            h.Line.CtrlPol.YData = obj.CtrlPol;
            
            if tfHC
                % Potential neg. electrode
                h.Line.Phi_Neg.XData = obj.t;
                h.Line.Phi_Neg.YData = obj.Phi_Neg;
            
                % Potential pos. electrode
                h.Line.Phi_Pos.XData = obj.t;
                h.Line.Phi_Pos.YData = obj.Phi_Pos;
            end
            
            %% Create legend
            leg = h.Line.U;
            str = {'cel voltage / V'};
            
            if tfHC
                leg = [leg, h.Line.Phi_Neg, h.Line.Phi_Pos];
                str = [str, 'neg. potential vs Li / V','pos. potential vs Li / V'];
            end
            
            h.Lgd = legend(h.Ax.U,...
                leg, str,...
                'Location','northoutside',...
                'NumColumns',3,...
                'AutoUpdate','off');
        end

        function h = Plot_Overview(obj, opts, cmap, lopts)
            arguments
                obj
                opts.Elec = "Full"
                cmap.Full = []
                cmap.Neg = []
                cmap.Pos = []
                lopts.?matlab.graphics.primitive.Surface
                lopts.facecol = 'none'
                lopts.edgecol = 'interp'
            end
        
            %% Plot options
            largs = namedargs2cell(lopts);
        
            if isempty(cmap.Full)
                s = load('C:\dev\MBM-Toolbox\Plotting\ColourMaps\CustomColourMaps\Color_Gradient.mat','Green');
                cmap.Full = s.Green;
            end
            
            if isempty(cmap.Neg)
                s = load('C:\dev\MBM-Toolbox\Plotting\ColourMaps\CustomColourMaps\Color_Gradient.mat','Blue');
                cmap.Neg = s.Blue;
            end
            
            if isempty(cmap.Pos)
                s = load('C:\dev\MBM-Toolbox\Plotting\ColourMaps\CustomColourMaps\Color_Gradient.mat','Red');
                cmap.Pos = s.Red;
            end
        
            %% Overview figure
            str_title = "Cyclic voltametry - I = f(U)";
            h.Fig = figure("Name", str_title);
            
            h.Lay = tiledlayout(h.Fig,1,1, 'TileSpacing','compact', 'Padding','compact');
            title(h.Lay,str_title);
        
            %% Plot full cell data 
            if any(strcmp(opts.Elec, "Full"))
                ax = axes(h.Lay);
                ax.Layout.Tile = 1;
                ax.XAxisLocation = 'top';
                ax.Box = 'off';
                
                xlabel(ax, "full cell voltage / V");
                ylabel(ax, "current / A");
                
                hold(ax, 'on');
            
                x = obj.U;
                y = obj.I;
                z = zeros(size(x));
                
                col = obj.t;  % This is the color, vary with x in this case.
                 
                h.Line.("Full") = surface(ax,...
                    [x,x],[y,y],[z,z],[col,col],...
                    largs{:});
        
                colormap(ax,cmap.Full);
                cb = colorbar(ax);
                cb.Layout.Tile = 'east';
                cb.Label.String = 'time / s (full cell)';
                
                h.Ax.("Full") = ax;
            end
        
            %% Plot neg. elec data
            if any(strcmp(opts.Elec, "Neg"))
                ax = axes(h.Lay);
                ax.Layout.Tile = 1;
                ax.XAxisLocation = 'bottom';
                ax.Color = 'none';
                ax.Box = 'off';
                
                xlabel(ax, "neg. Potential vs. Li/Li+ / V");
                ylabel(ax, "current / A");
                
                hold(ax, 'on');
            
                x = obj.Phi_Neg;
                y = obj.I;
                z = zeros(size(x));
                
                col = obj.t;  % This is the color, vary with x in this case.
                 
                h.Line.("Neg") = surface(ax,...
                    [x,x],[y,y],[z,z],[col,col],...
                    largs{:});
        
                colormap(ax,cmap.Neg);
                cb = colorbar(ax);
                cb.Layout.Tile = 'east';
                cb.Label.String = 'time / s (neg. electrode)';
                
                h.Ax.("Neg") = ax;
            end
        
            %% Plot pos. elec data
            if any(strcmp(opts.Elec, "Pos"))
                ax = axes(h.Lay);
                ax.Layout.Tile = 1;
                ax.XAxisLocation = 'bottom';
                ax.Color = 'none';
                ax.Box = 'off';
                
                xlabel(ax, "pos. Potential vs. Li/Li+ / V");
                ylabel(ax, "current / A");
                
                hold(ax, 'on');
            
                x = obj.Phi_Pos;
                y = obj.I;
                z = zeros(size(x));
                
                col = obj.t;  % This is the color, vary with x in this case.
                 
                h.Line.("Pos") = surface(ax,...
                    [x,x],[y,y],[z,z],[col,col],...
                    largs{:});
        
                colormap(ax,cmap.Pos);
                cb = colorbar(ax);
                cb.Layout.Tile = 'east';
                cb.Label.String = 'time / s (pos. electrode)';
                
                h.Ax.("Pos") = ax;
            end
        
            % link the limits of axes
            linkaxes(h.Lay.Children)            
        
        end
        
    end

    %% Overwrite dot reference
    methods (Access=protected)
        function varargout = dotReference(obj,indexOp)

            if any(strcmp(obj.VarNames_t, indexOp(1).Name))
                [varargout{1:nargout}] = obj.Data_t.(indexOp);
                return;
            end
            [varargout{1:nargout}] = obj.(indexOp);
        end
    
        function obj = dotAssign(obj,indexOp,varargin)

            if any(strcmp(obj.VarNames, indexOp(1).Name))
                [obj.Data_t.(indexOp)] = varargin{:};
                return;
            end
            [obj.(indexOp)] = varargin{:};            
        end
        
        function n = dotListLength(obj,indexOp,indexContext)
            if any(strcmp(obj.VarNames, indexOp(1).Name))
                n = listLength(obj.Data_t,indexOp,indexContext);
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
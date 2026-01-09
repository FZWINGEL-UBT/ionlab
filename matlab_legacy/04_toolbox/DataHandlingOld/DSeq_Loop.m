%% Universität Bayreuth - Methoden des Batteriemanagements
% Description:
%
% Created by: Felix Schomburg - 04.05.2023
% Revised by:

classdef DSeq_Loop < handle & TSeq_Loop & matlab.mixin.indexing.RedefinesBrace & matlab.mixin.indexing.RedefinesDot

    properties
        % Info
        DInfo
        % Cell type
        Type        
        % Source
        Src
    end

    properties (Dependent)
        ndp_t % number of data points in time domain
        ndp_f % number of data points in freq domain

        VarNames
        VarNames_t
        VarNames_f

        Data_t
        Data_f
    end
    

    methods
        %% Contructor
        function obj = DSeq_Loop(tobjs, data, opts)

            arguments 
                tobjs = TSeq_Loop()
                data = {}
                opts.DInfo = ""
                opts.Type = "Full"
                opts.Src  = "Exp"
                opts.?DSeq_Loop
            end

            %% Recreate the TSeq_Loop structure with DSeq and DStep objects
            % Obtain the number of cell entries and nested DStep objects within
            [nEntry, nItr] = size(tobjs.Arr);

            obj.Rep = tobjs.Rep;

            % Initialize the cell array containing DSeq and DStep objects
            tmp = cell(nEntry, nItr);

            % Iterate trough all repititions
            for itr = 1:nItr

                % Iterate trough the TSeq_Loop cell entries
                for ientry = 1:nEntry
    
                    % Create a DStep or DSeq, depending cell arrays entry. Pass
                    % the respective TStep or TSeq_Loop obj to copy its infos.
                    entry = tobjs.Arr{ientry,itr};
                    switch class(entry)
                        case 'TStep_Cycler'
                            tmp{ientry,itr} = DStep_Cycler(entry, "Parent", obj);
                        
                        case 'TStep_EIS'
                            tmp{ientry,itr} = DStep_EIS(entry, "Parent", obj);
                        
                        case 'TStep_CYCV'
                            tmp{ientry,itr} = DStep_CYCV(entry, "Parent", obj);
    
                        case 'TSeq'
                            tmp{ientry,itr} = DSeq(entry, "Name", entry.Name, "TInfo",entry.TInfo, "Parent", obj);
    
                        case 'TSeq_Loop'
                            tmp{ientry,itr} = DSeq_Loop(entry, "Name", entry.Name, "TInfo",entry.TInfo, "Rep", entry.Rep, "Parent", obj);
                    end
                end
            end
            % Assign the cell array with the objs
            obj.Arr = tmp;

            %% Assign the data if passed
            if ~isempty(data)

                if numel(tobjs) ~= numel(data)
                    %TODO: warning
                end

                for idata = 1:numel(data)
                    obj{idata}.SetData_t(data(idata));
                end
            end

            %% Set optional arguments
            for fn = fieldnames(opts)'
                obj.(fn{1}) = opts.(fn{1});
            end
           
        end

        %% Get/Set Methods
        function AssignTSeq_Loop(obj, value)
            TSeq_Loop.CopyPropValues(obj, value);
        end
        
        function ret = get.VarNames(obj)
            ret = [obj.VarNames_t, obj.VarNames_f];
        end

        function ret = get.VarNames_t(obj)

            ret = [];
            for istep = 1:obj.GetNumStepTotal

                ds =  obj{istep};
                if ~isprop(ds,'VarNames_t')
                    continue;
                end

                fn = ds.VarNames_t;
                
                for ifn = 1:numel(fn)
                    if ~strcmp(ret, fn(ifn))
                        ret = [ret fn(ifn)];
                    end
                end
            end
        end

        function ret = get.VarNames_f(obj)

            ret = [];
            for istep = 1:obj.GetNumStepTotal

                ds =  obj{istep};
                if ~isprop(ds,'VarNames_f')
                    continue;
                end

                fn = ds.VarNames_f;
                
                for ifn = 1:numel(fn)
                    if ~strcmp(ret, fn(ifn))
                        ret = [ret fn(ifn)];
                    end
                end
            end
        end


        %% Time Domain
        function ret = get.Data_t(obj)

            ret = obj{1,1}.Data_t;
            for itr = 1:obj.Rep
                for istep = 1:obj.GetNumStepTotal

                    if itr == 1 && istep ==1
                        continue;
                    end
    
                    ret = outerjoin(ret, obj{istep,itr}.Data_t,'MergeKeys',true);
                end
            end
        end
        
        %% Freq Domain
        function ret = get.Data_f(obj)

            ret = obj{1}.Data_f;
            for itr = 1:obj.Rep
                for istep = 1:obj.GetNumStepTotal

                    if itr == 1 && istep ==1
                        continue;
                    end

                    ret = outerjoin(ret, obj{istep}.Data_f,'MergeKeys',true);
                end
            end
        end
        
        %% Visualization
        function hL = Plot(obj,xVar,yVar,opts,lopts)
            arguments
                obj
                xVar %TODO: input check mustBe a column name of table
                yVar %TODO: input check mustBe a column name of table
                opts.MarkRegionX (1,1) logical = false
                opts.MarkRegionY (1,1) logical = false
                opts.MarkFaceColor = "#e0e0e0"
                lopts.?matlab.graphics.chart.primitive.Line
            end

            lineprops = namedargs2cell(lopts);

            hL = plot(obj.(xVar), obj.(yVar),lineprops{:});

            if opts.MarkRegionX
                xregion(min(obj.(xVar)),max(obj.(xVar)),"FaceColor", opts.MarkFaceColor);
            end
            if opts.MarkRegionX
                yregion(min(obj.(yVar)),max(obj.(yVar)),"FaceColor", opts.MarkFaceColor);
            end
        end

        function h = PlotOverview(obj,h,opts,lopts)
            arguments
                obj
                h = CreateAxes_TimeDomain_Overview("Title",append("Overview ",obj.Name))
                opts.MarkSeq (1,1) = false
                opts.MarkCol (:,3) = [0.88 0.88 0.88]
                opts.MarkIndex (1,:) = 2:2:size(obj.Arr,2)
                opts.LinkAxes(1,1) = false
                lopts.LineWidth = 1.2
                lopts.?matlab.graphics.chart.primitive.Line
            end

            %% Create deafult overview lines
            largs = namedargs2cell(lopts);
            h.Line = AddLines_TimeDomain_OverviewSeq(h, largs{:});

            lleg = [];
            sleg = [];

            %% Get and plot the data
            % Full clel voltage
            h.Line.U.XData = obj.t;
            h.Line.U.YData = obj.U;

            lleg = [lleg h.Line.U];
            sleg = [sleg "cel voltage / V"];
            
            % Potential neg. electrode
            if any(strcmp(obj.VarNames_t, "Phi_Neg"))
                h.Line.Phi_Neg.XData = obj.t;
                h.Line.Phi_Neg.YData = obj.Phi_Neg;

                lleg = [lleg h.Line.Phi_Neg];
                sleg = [sleg "neg. potential vs Li / V"];
            end

            % Potential pos. electrode
            if any(strcmp(obj.VarNames_t, "Phi_Pos"))
                h.Line.Phi_Pos.XData = obj.t;
                h.Line.Phi_Pos.YData = obj.Phi_Pos;

                lleg = [lleg h.Line.Phi_Pos];
                sleg = [sleg "pos. potential vs Li / V"];
            end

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
            h.Lgd = legend(h.Ax.U,...
                lleg,...
                sleg,...
                'Location','northoutside',...
                'NumColumns',3,...
                'AutoUpdate','off');

            %% MarkSeq
            if opts.MarkSeq

                nseq = size(obj.Arr,2);

                % Ensure that the matrix is sufficiently large for all sequences
                nCol = size(opts.MarkCol,1);
                cmap = repmat(opts.MarkCol, ceil(nseq/nCol), 1);

                % Iterate through the sequences and mark them
                for iseq = opts.MarkIndex

                    if isempty(obj.Arr{iseq}.t)
                        continue;
                    end

                    tmin = obj.Arr{iseq}.t(1);
                    tmax = obj.Arr{iseq}.t(end);

                    xregion(h.Ax.U, tmin,tmax, "FaceColor", cmap(iseq,:));
                    xregion(h.Ax.IQ, tmin,tmax, "FaceColor", cmap(iseq,:));
                    xregion(h.Ax.CtrlPol, tmin,tmax, "FaceColor", cmap(iseq,:));
                end
            end

            %% LinkAxes
            if opts.LinkAxes
                linkaxes([h.Ax.U h.Ax.IQ h.Ax.CtrlPol],'x');
            end
        end

        function h = PlotOverviewSeq(obj,pltseq,h,seqopts,lopts)
            arguments
                obj
                pltseq = 1:numel(obj.Arr)
                h = CreateAxes_TimeDomain_Overview("Title",append("Overview ",obj.Name))
                seqopts.MarkSeq (1,1) = false
                seqopts.MarkCol (:,3) = [0.88 0.88 0.88]
                seqopts.AutoLgd (1,1) = true
                seqopts.PltCol  (:,3) = lines(numel(obj))
                lopts.LineWidth = 1.2
                lopts.?matlab.graphics.chart.primitive.Line
            end


            %% Plot each sequence seperately
            nPltSeq = numel(pltseq);

            largs = namedargs2cell(lopts);

            % Ensure that the matrix is sufficiently large for all sequences
            nCol = size(seqopts.PltCol,1);
            cmap = repmat(seqopts.PltCol, ceil(nPltSeq/nCol), 1);

            for iplt = 1:nPltSeq

                iseq = pltseq(iplt);

                col = cmap(iseq,:);
                h.Line(iseq) = AddLines_TimeDomain_OverviewSeq(h,...
                    "Col_U", col,...
                    "Col_Phi_Neg", col,...
                    "Col_Phi_Pos", col,...
                    "Col_I", col,...
                    "Col_Q", col,...
                    "Col_Ctrl_Pol", col,...
                    largs{:});

                seq = obj.Arr{iseq};

                % Full cell voltage
                h.Line(iseq).U.XData = seq.t;
                h.Line(iseq).U.YData = seq.U;
                h.Line(iseq).U.LineStyle = '-';

                % Potential neg. electrode
                if any(strcmp(seq.VarNames_t, "Phi_Neg"))
                    h.Line(iseq).Phi_Neg.XData = seq.t;
                    h.Line(iseq).Phi_Neg.YData = seq.Phi_Neg;
                    h.Line(iseq).Phi_Neg.LineStyle = '--';
                end

                % Potential pos. electrode
                if any(strcmp(seq.VarNames_t, "Phi_Pos"))
                    h.Line(iseq).Phi_Pos.XData = seq.t;
                    h.Line(iseq).Phi_Pos.YData = seq.Phi_Pos;
                    h.Line(iseq).Phi_Pos.LineStyle = '-.';
                end

                % Current
                h.Line(iseq).I.XData = seq.t;
                h.Line(iseq).I.YData = seq.I;
                h.Line(iseq).I.LineStyle = '-';

                % Capacity
                h.Line(iseq).Q.XData = seq.t;
                h.Line(iseq).Q.YData = seq.Q;
                h.Line(iseq).Q.LineStyle = '--';

                % Ctrl_Pol
                h.Line(iseq).CtrlPol.XData = seq.t;
                h.Line(iseq).CtrlPol.YData = seq.CtrlPol;
                h.Line(iseq).CtrlPol.LineStyle = '--';

                if seqopts.AutoLgd
                    
                    if isprop(seq, 'Name') && ~isempty(seq.Name)
                        name = seq.Name;
                    else
                        name = append(class(seq), ' #', num2str(iseq));
                    end
                    hDummySeq(iseq) = plot(h.Ax.U,nan,nan, largs{:},"Color", col, "DisplayName", name);
                end
            end

            %% Legend
            if seqopts.AutoLgd

                % Legend for the voltage entries
                lleg = plot(h.Ax.U, nan,nan, largs{:},"LineStyle","-" , "Color", 'k');
                sleg = "";
                
                if strcmp(obj.VarNames_t, "Phi_Neg")
                    lleg = [lleg, plot(h.Ax.U, nan,nan, largs{:},"LineStyle","--", "Color", 'k')];
                    sleg = [sleg, "neg. potential vs Li / V"];
                end

                if strcmp(obj.VarNames_t, "Phi_Pos")
                    lleg = [lleg, plot(h.Ax.U, nan,nan, largs{:},"LineStyle","-.", "Color", 'k')];
                    sleg = [sleg, "pos. potential vs Li / V"];
                end

                h.Lgd.U = legend(h.Ax.U,...
                    lleg,...
                    sleg,...
                    "Location","northoutside",...
                    "Orientation","horizontal",...
                    'AutoUpdate','off');

                % Legend for the sequences
                h.Lgd.Seq = legend(h.Ax.I, hDummySeq,'AutoUpdate','off');
                h.Lgd.Seq.Layout.Tile = 'East';
            end

            %% MarkSeq
            if seqopts.MarkSeq
                % Ensure that the matrix is sufficiently large for all sequences
                nCol = size(seqopts.MarkCol,1);
                cmap = repmat(seqopts.MarkCol, ceil(nPltSeq/nCol), 1);

                % Iterate through the sequences and mark them
                for iplt = 1:nPltSeq

                    if mod(iplt,2) == 1
                        continue;
                    end

                    tmin = obj.Arr{iplt}.t(1);
                    tmax = obj.Arr{iplt}.t(end);

                    xregion(h.Ax.U, tmin,tmax, "FaceColor", cmap(iplt,:));
                    xregion(h.Ax.IQ, tmin,tmax, "FaceColor", cmap(iplt,:));
                    xregion(h.Ax.CtrlPol, tmin,tmax, "FaceColor", cmap(iplt,:));
                end
            end
        end
    end

    methods (Access = protected)
        %% Indexing helper functions
         % Converts IndexingOperation class to the TStep index and error checks it
        function idx = handleBraceIndex(obj, indexOp)

            % Check if the indexing operation is valid
            if ~isa(indexOp, 'matlab.indexing.IndexingOperation') || indexOp.Type ~= matlab.indexing.IndexingOperationType.Brace
                error("DSeq_Loop:InvalidIndex", "Invalid indexing operation.");
            end

            % Retrieve the requested TStep indices
            if ischar(indexOp.Indices{1}) && strcmp(indexOp.Indices{1}, ':')
                % Colon indexing, return all TStep objects
                idx = 1:obj.GetNumStepTotal();

            elseif all(isnumeric(indexOp.Indices{1}))
                % Numeric indexing, retrieve specific TStep objects
                idx = indexOp.Indices{1};
            
            elseif all(islogical(indexOp.Indices{1}))
                % Boolean indexing, retrieve specific TStep objects
                idx = find(indexOp.Indices{1});

            else
                error("DSeq_Loop:InvalidIndex", "Invalid indexing operation.");
            end

            % Check if the requested indices are within range
            if any(idx < 1 | idx > obj.GetNumStepTotal())
                error("DSeq_Loop:InvalidIndex", "Index out of range.");
            end
        end

        %% Overwrite indexing - dot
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

            if any(strcmp(obj.VarNames, indexOp(1).Name))
                %TODO: Error -> sollte nicht erlaubt sein, da unklar
                %welcher DStep veräbdert werden soll
                return;
            end
            [obj.(indexOp)] = varargin{:};            
        end
        
        function n = dotListLength(obj,indexOp,indexContext)
            if any(strcmp(obj.VarNames, indexOp(1).Name)) && indexContext == matlab.indexing.IndexingContext.Assignment
                n = 0;
                return;
            end
            
            if any(strcmp(obj.VarNames_t, indexOp(1).Name)) && indexContext == matlab.indexing.IndexingContext.Statement
                n = listLength(obj.Data_t,indexOp,indexContext);
                return;
            end
            
            if any(strcmp(obj.VarNames_f, indexOp(1).Name)) && indexContext == matlab.indexing.IndexingContext.Statement
                n = listLength(obj.Data_f,indexOp,indexContext);
                return;
            end

            n = listLength(obj,indexOp,indexContext);
        end


        %% Overwrting indexing - Brace
        % Custom indexing: Access TStep objects using parentheses indexing
        function varargout = braceReference(obj, indexOp)

            if ~isvector(indexOp(1).Indices)
                %TODO: Error
            end

            ndim = numel(indexOp(1).Indices);

            switch ndim
                case 1
                    % Accessing the continuous TObj objects of the test plan
                    cumStepCell  = cumsum(obj.GetNumStepCell());
        
                    % Get all requested tstep objects
                    ireq = obj.handleBraceIndex(indexOp(1));
                    nreq = numel(ireq);
        
                    tmp = cell(nreq,0);
        
                    for ii = 1:nreq
        
                        reqidx = ireq(ii);
                        idx = find(reqidx <= cumStepCell, 1);
        
                        if isa(obj.Arr{idx},'DSeq') || isa(obj.Arr{idx},'DSeq_Loop')
                            subidx = reqidx;
                            if idx > 1
                                subidx = subidx - cumStepCell(idx-1);
                            end
                            tmp{ii,1} = obj.Arr{idx}{subidx};
                        else
                            tmp{ii,1} = obj.Arr{idx};
                        end
                    end
        
                    if numel(indexOp) == 1
                        [varargout{1:nargout}] = tmp{:};
                        return;
                    end
        
                    if nargout == 0
                        cellfun(@(s) s.(indexOp(2:end)), tmp);
                        return;
                    end
        
                    val = cellfun(@(s) s.(indexOp(2:end)), tmp, 'UniformOutput',false);
                    [varargout{1:nargout}] = deal(val{:});

                case 2
                    % Direct access of the nested TObj of this object
                    [tmp{1:nargout}] = obj.Arr.(indexOp(1));
                    if isscalar(indexOp)
                        varargout = tmp;
                        return;
                    end

                    if nargout == 0
                        cellfun(@(s) s.(indexOp(2:end)), tmp);
                        return;
                    end

                    val = cellfun(@(s) s.(indexOp(2:end)), tmp, 'UniformOutput',false);                    
                    [varargout{1:nargout}] = val{:};

                otherwise
                    %TODO: Error
            end
        end

        % Custom indexing: Assign TStep objects using parentheses indexing
        function varargout = braceAssign(obj, indexOp, varargin)
            
            cumCellStep  = cumsum(obj.GetNumStepCell());

            % Get all requested tstep objects
            ireq = obj.handleBraceIndex(indexOp(1));
            nreq = numel(ireq);

            for ii = 1:nreq

                reqidx = ireq(ii);
                idx = find(reqidx <= cumCellStep, 1);

                if numel(varargin) == 1
                    arg = varargin{1};
                elseif numel(varargin) == nreq
                    arg = varargin{ii};
                else
                    error("DSeq_Loop", "Number of args does not match");
                end

                if isscalar(indexOp)
                    switch class(obj.Arr{idx})
                        case 'DStep'
                            obj.Arr{idx} = arg;

                        case {'DSeq','DSeq_Loop'}
                            subidx = reqidx - (idx > 1) * cumCellStep(idx-1);
                            obj.Arr{idx}{subidx} = arg;
                    end
                    continue;
                end

                tmp = obj{reqidx};
                tmp.(indexOp(2:end)) = arg;
            end

            if nargout == 1
                varargout{1} = obj;
            end
        end

        % Custom indexing: Return the number of TStep objects using brace indexing
        function n = braceListLength(obj, indexOp, indexContext)

            if ~isvector(indexOp(1).Indices)
                %TODO: Error
            end

            ndim = numel(indexOp(1).Indices);

            switch ndim
                case 1
                    % Accessing the continuous TObj objects of the test plan
                    ireq = obj.handleBraceIndex(indexOp(1));
                    n = numel(ireq);

                case 2
                    % Direct access of the nested TObj of this object
                    n = listLength(obj.Arr,indexOp,indexContext);

                otherwise
                    %TODO: Error
            end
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
                if p{k}.NonCopyable || ~strcmp(p{k}.DefiningClass.Name,'DSeq')
                    %TODO: warning
                    continue;
                end

                cp.(p{k}.Name) = src.(p{k}.Name);
            end
        end
    end
end
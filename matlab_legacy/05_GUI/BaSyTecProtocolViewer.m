function BaSyTecProtocolViewer
% BaSyTecProtocolViewer: GUI to load a BaSyTec protocol, select a battery model, run, and display results

hFig = figure('Name','BaSyTec Protocol Viewer','NumberTitle','off','MenuBar','none','ToolBar','none','Position',[100 100 900 500]);

% Define panel sizes
panelMargin = 10;
leftPanelWidth = 350;
rightPanelWidth = 520;
panelHeight = 480;

% Left panel for controls and table
hLeftPanel = uipanel('Parent',hFig,'Units','pixels','Position',[panelMargin panelMargin leftPanelWidth panelHeight]);

% Right panel for plots
hRightPanel = uipanel('Parent',hFig,'Units','pixels','Position',[leftPanelWidth+2*panelMargin panelMargin rightPanelWidth panelHeight]);

% UI controls in left panel
% Model selection dropdown at the top
uicontrol('Parent',hLeftPanel,'Style','text','String','Battery Model:','Position',[20 440 100 20],'HorizontalAlignment','left');
hModel = uicontrol('Parent',hLeftPanel,'Style','popupmenu','String',{'RRCModel','SeriesRRCModel','DiscretizedResistorModel','P2DBatteryModel'},'Position',[120 440 180 25]);

% Load protocol button below model selection
uicontrol('Parent',hLeftPanel,'Style','pushbutton','String','Load BaSyTec Protocol','Position',[20 410 180 30], ...
    'Callback',@onLoadProtocol);

% Run protocol button below load protocol
uicontrol('Parent',hLeftPanel,'Style','pushbutton','String','Run Protocol','Position',[220 410 110 30], ...
    'Callback',@onRunProtocol);

% Protocol table below buttons
uitable('Parent',hLeftPanel,'Tag','ProtocolTable','Position',[20 110 310 290]);

% Adaptor parameter fields at the bottom
adaptorPanelY = 20;
adaptorPanelHeight = 80;
hAdaptorPanel = uipanel('Parent',hLeftPanel,'Title','Adaptor Parameters', ...
    'Units','pixels','Position',[20 adaptorPanelY 310 adaptorPanelHeight]);

uicontrol('Parent',hAdaptorPanel,'Style','text','String','Qref (Ah):','Position',[10 45 80 20],'HorizontalAlignment','left');
hQref = uicontrol('Parent',hAdaptorPanel,'Style','edit','String','2.2','Position',[90 45 60 25]);

uicontrol('Parent',hAdaptorPanel,'Style','text','String','Upper V (V):','Position',[160 45 70 20],'HorizontalAlignment','left');
hUpperV = uicontrol('Parent',hAdaptorPanel,'Style','edit','String','4.2','Position',[230 45 50 25]);

uicontrol('Parent',hAdaptorPanel,'Style','text','String','Lower V (V):','Position',[10 15 80 20],'HorizontalAlignment','left');
hLowerV = uicontrol('Parent',hAdaptorPanel,'Style','edit','String','3.0','Position',[90 15 60 25]);

uicontrol('Parent',hAdaptorPanel,'Style','pushbutton','String','Update Adaptor','Position',[160 15 120 25], ...
    'Callback',@onUpdateAdaptor);

hAx1 = axes('Parent',hRightPanel,'Position',[0.13 0.58 0.8 0.37]); % Voltage
hAx2 = axes('Parent',hRightPanel,'Position',[0.13 0.13 0.8 0.37]); % Current

% Make axes handles available in nested functions
assignin('caller','hAx1',hAx1);
assignin('caller','hAx2',hAx2);

plan = [];
adaptor = [];

    function onLoadProtocol(~,~)
        [file, path] = uigetfile({'*.pro','BaSyTec Protocol (*.pro)'}, 'Select BaSyTec Protocol');
        if isequal(file,0)
            return;
        end
        protocolFile = fullfile(path, file);
        try
            plan = importBaSyTecProtocol(protocolFile);
        catch err
            errordlg(['Failed to import protocol: ' err.message],'Import Error');
            return;
        end
        % Extract step info for table (recursive for loops)
        data = extractSteps(plan.Steps, '', 0);
        colnames = {'#','Name','Type','Value','Direction'};
        hTable = findobj(hLeftPanel,'Tag','ProtocolTable');
        set(hTable,'Data',data,'ColumnName',colnames,'ColumnEditable',false(1,numel(colnames)));
    end

    function data = extractSteps(steps, prefix, depth)
        data = {};
        for idx = 1:numel(steps)
            step = steps{idx};
            if isempty(prefix)
                stepNum = num2str(idx);
            else
                stepNum = [prefix '.' num2str(idx)];
            end
            if isa(step, 'LoopStep')
                data{end+1,1} = stepNum;
                data{end,2} = step.Name;
                data{end,3} = 'Loop';
                data{end,4} = ['Cycles: ' num2str(step.NumCycles)];
                data{end,5} = '';
                subdata = extractSteps(step.Steps, stepNum, depth+1);
                data = [data; subdata];
            else
                if isprop(step,'Current')
                    val = step.Current;
                    type = 'CC';
                elseif isprop(step,'Voltage')
                    val = step.Voltage;
                    type = 'CV';
                else
                    val = '';
                    type = class(step);
                end
                data{end+1,1} = stepNum;
                data{end,2} = step.Name;
                data{end,3} = type;
                data{end,4} = val;
                if isprop(step,'Direction')
                    data{end,5} = step.Direction;
                else
                    data{end,5} = '';
                end
            end
        end
    end

    function onUpdateAdaptor(~,~)
        Qref = str2double(get(hQref,'String'));
        upperV = str2double(get(hUpperV,'String'));
        lowerV = str2double(get(hLowerV,'String'));
        if isempty(adaptor)
            warndlg('Adaptor not yet created. Please run the protocol first.','Warning');
            return;
        end
        adaptor.Qref = Qref;
        adaptor.UpperVoltageCutoff = upperV;
        adaptor.LowerVoltageCutoff = lowerV;
        msgbox('Adaptor values updated.','Info');
    end

    function onRunProtocol(~,~)
        if isempty(plan)
            errordlg('No protocol loaded.','Run Error');
            return;
        end
        modelIdx = get(hModel,'Value');
        modelList = get(hModel,'String');
        modelName = modelList{modelIdx};
        Qref = str2double(get(hQref,'String'));
        upperV = str2double(get(hUpperV,'String'));
        lowerV = str2double(get(hLowerV,'String'));
        if strcmp(modelName,'RRCModel')
            params = struct();
            params.R0 = 0.05;      % Ohm
            params.R1 = 0.01;      % Ohm
            params.C1 = 2000;      % Farad
            params.Qref = Qref;    % Ah
            params.OCV = @(soc) 3.0 + 1.2*soc;
            x0 = [0.1; 0];
            rrc = RRCModel(params, x0);
            adaptor = BatteryAdaptor(rrc, Qref, upperV, lowerV);
        elseif strcmp(modelName,'SeriesRRCModel')
            % Example: two cells in series, can be customized
            params1 = struct('R0',0.05,'R1',0.01,'C1',2000,'Qref',Qref/2,'OCV',@(soc) 3.0+1.2*soc);
            params2 = struct('R0',0.06,'R1',0.012,'C1',1800,'Qref',Qref/2,'OCV',@(soc) 3.1+1.1*soc);
            x01 = [0.1; 0];
            x02 = [0.2; 0];
            series = SeriesRRCModel(params1, x01, params2, x02);
            adaptor = BatteryAdaptor(series, Qref, upperV, lowerV);
        elseif strcmp(modelName,'DiscretizedResistorModel')
            % DiscretizedResistorModel parameters (can be exposed in GUI later)
            N = 10;           % Number of nodes
            L = 1.0;          % Length (arbitrary units)
            params = struct();
            params.sigma = 2.0;      % Conductivity (S/m)
            grid = Grid1D.equidistant(L, N);
            drModel = DiscretizedResistorModel(params,grid);
            adaptor = BatteryAdaptor(drModel, Qref, upperV, lowerV);
        elseif strcmp(modelName,'P2DBatteryModel')
            % Load system and component parameters from JSON files (like Test_P2DBatteryModel_Setup)
            sys_json = fileread(fullfile('06_parameters','system','P2DBatteryModel','PAT.json'));
            systemParams = jsondecode(sys_json);
            anode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','anode.json'));
            cathode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','cathode.json'));
            separator_json = fileread(fullfile('06_parameters','component','P2DSeparatorComponent','separator.json'));
            electrolyte_json = fileread(fullfile('06_parameters','component','P2DElectrolyteComponent','electrolyte.json'));
            anode = jsondecode(anode_json);
            cathode = jsondecode(cathode_json);
            separator = jsondecode(separator_json);
            electrolyte = jsondecode(electrolyte_json);
            config = struct();
            config.SystemParameters = systemParams;
            config.Components = struct();
            config.Components.NegativeElectrode = anode;
            config.Components.PositiveElectrode = cathode;
            config.Components.Separator = separator;
            config.Components.Electrolyte = electrolyte;
            p2d = P2DBatteryModel(config);
            adaptor = BatteryAdaptor(p2d, Qref, upperV, lowerV);
        else
            errordlg('Selected model not implemented.','Run Error');
            return;
        end
        tester = SimulatedTester(adaptor, plan);
        tester.run();
        % Clear axes
        cla(hAx1); cla(hAx2);
        % Plot voltage and current for all steps in two subplots
        title(hAx1,'Voltage');
        ylabel(hAx1,'Voltage (V)');
        xlabel(hAx1,'Time (s)');
        title(hAx2,'Current');
        ylabel(hAx2,'Current (A)');
        xlabel(hAx2,'Time (s)');
        hold(hAx1,'on');
        hold(hAx2,'on');
        fields = fieldnames(tester.Log);
        stepEnds = [];
        for i = 1:numel(fields)
            entry = tester.Log.(fields{i});
            if isfield(entry, 'LogTimes')
                T = entry.LogTimes;
            else
                T = entry.T;
            end
            plot(hAx1, T, entry.Voltage, '-');
            plot(hAx2, T, entry.Current, '-');
            stepEnds(end+1) = T(end); %#ok<AGROW>
        end
        % Draw horizontal lines at step ends (except last)
        yL1 = ylim(hAx1);
        yL2 = ylim(hAx2);
        for k = 1:numel(stepEnds)-1
            xline(hAx1, stepEnds(k), '--k');
            xline(hAx2, stepEnds(k), '--k');
        end
        ylim(hAx1, yL1);
        ylim(hAx2, yL2);
        hold(hAx1,'off');
        hold(hAx2,'off');
    end
end

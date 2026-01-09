classdef BatteryLoggerPlot
    % BatteryLoggerPlot: Standard and advanced plots for battery simulation/test results
    % Usage: BatteryLoggerPlot.plotVoltageVsTime(testResult)
    %        BatteryLoggerPlot.plotCurrentVsTime(testResult)
    %        BatteryLoggerPlot.plotSOCVsTime(testResult)
    %        BatteryLoggerPlot.plotAll(testResult)
    %
    % Extend with more static methods for additional plots as needed.
    properties(Constant)
        DefaultColor = [0.85 0.33 0.10]; % MATLAB orange
        DefaultColormap = 'autumn'; % Options: 'autumn', 'winter'
    end
    methods(Static)
        function plotVoltageAndCurrentVsTime(testResult, varargin)
            % Parse optional arguments
            p = inputParser;
            addParameter(p, 'Colormap', BatteryLoggerPlot.DefaultColormap, @ischar);
            addParameter(p, 'Highlight_StepType', '_', @ischar);
            addParameter(p, 'Highlight_StepLabel', '_', @ischar);
            addParameter(p, 'Highlight_Criteria', {}, @iscell);
            parse(p, varargin{:});

            cmap = p.Results.Colormap;
            highlightCriteria = p.Results.Highlight_Criteria;

            % Generate distinct colors for each highlight criterion
            numCriteria = numel(highlightCriteria);
            highlightColors = repmat([0.8, 0.8, 0.8], numCriteria, 1) + (lines(numCriteria) * 0.2); % Slightly colored gray

            % Use winter colormap for voltage, autumn for current
            winterMap = winter(3);
            autumnMap = autumn(3);
            colorVoltage = winterMap(2,:); % blueish
            colorCurrent = autumnMap(2,:); % orangeish
            highlightColor = [1, 0.8, 0.8]; % light red for highlighting

            stepResults = testResult.StepResults;
            numSteps = numel(stepResults);

            % Find yMax for annotation placement
            vMax = [];
            cMax = [];
            vMin = [];
            cMin = [];
            for i = 1:numSteps
                step = stepResults{i};
                if isfield(step.Data, 'Voltage')
                    vMax = max([vMax; step.Data.Voltage(:)]);
                    vMin = min([vMin; step.Data.Voltage(:)]);
                    vdif= vMax - vMin; % Calculate voltage range
                end
                if isfield(step.Data, 'Current')
                    cMax = max([cMax; step.Data.Current(:)]);
                    cMin = min([cMin; step.Data.Current(:)]);
                    cdif = cMax - cMin; % Calculate current range
                end
            end
            if cMin>0
                cMin=0;
            end
            if cMax<0
                cMax=0;
            end
            vText = vMax + 0.03*abs(vMax);
            cText = cMax + 0.03*abs(cMax);

            figure;
            % Voltage subplot
            subplot(2,1,1); hold on;
            for i = 1:numSteps
                step = stepResults{i};
                if isfield(step.Data, 'T') && isfield(step.Data, 'Voltage')
                    % Determine background color based on multiple criteria
                    bgColor = [0.9 0.9 0.9]; % Default light gray
                    for j = 1:numCriteria
                        criterion = highlightCriteria{j};
                        if isfield(criterion, 'Type') && isfield(criterion, 'Value')
                            if strcmp(criterion.Type, 'StepType') && isprop(step, 'TestStep') && isa(step.TestStep, criterion.Value)
                                bgColor = highlightColors(j, :); % Highlight by step type
                                break;
                            elseif strcmp(criterion.Type, 'StepLabel') && isprop(step, 'TestStep') && isprop(step.TestStep, 'TickLabel') && strcmp(step.TestStep.TickLabel, criterion.Value)
                                bgColor = highlightColors(j, :); % Highlight by step label
                                break;
                            end
                        end
                    end

                    % Fill background
                    fill([step.Data.T(1), step.Data.T(end), step.Data.T(end), step.Data.T(1)], ...
                         [vMin-0.1*vdif, vMin-0.1*vdif, vMax+0.1*vdif, vMax+0.1*vdif], ...
                         bgColor, 'EdgeColor', 'none');

                    % Plot voltage
                    plot(step.Data.T, step.Data.Voltage, 'LineWidth', 2, 'Color', colorVoltage);

                    % Add step number if total steps < 5
                    if numSteps < 5
                        tMid = mean(step.Data.T);
                        text(tMid, vText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                    end
                end
            end
            % Set y-limits for voltage
            ylim([vMin-0.1*vdif, vMax+0.1*vdif ]);
            ylabel('Voltage / V', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, "Layer", "top")
            hold off;

            % Current subplot
            subplot(2,1,2); hold on;
            for i = 1:numSteps
                step = stepResults{i};
                if isfield(step.Data, 'T') && isfield(step.Data, 'Current')
                    % Determine background color based on multiple criteria
                    bgColor = [0.9 0.9 0.9]; % Default light gray
                    for j = 1:numCriteria
                        criterion = highlightCriteria{j};
                        if isfield(criterion, 'Type') && isfield(criterion, 'Value')
                            if strcmp(criterion.Type, 'StepType') && isprop(step, 'TestStep') && isa(step.TestStep, criterion.Value)
                                bgColor = highlightColors(j, :); % Highlight by step type
                                break;
                            elseif strcmp(criterion.Type, 'StepLabel') && isprop(step, 'TestStep') && isprop(step.TestStep, 'TickLabel') && strcmp(step.TestStep.TickLabel, criterion.Value)
                                bgColor = highlightColors(j, :); % Highlight by step label
                                break;
                            end
                        end
                    end

                    % Fill background
                    fill([step.Data.T(1), step.Data.T(end), step.Data.T(end), step.Data.T(1)], ...
                         [cMin-0.1*cdif, cMin-0.1*cdif, cMax+0.1*cdif, cMax+0.1*cdif], ...
                         bgColor, 'EdgeColor', 'none');

                    % Plot current
                    plot(step.Data.T, step.Data.Current, 'LineWidth', 2, 'Color', colorCurrent);

                    % Add step number if total steps < 5
                    if numSteps < 5
                        tMid = mean(step.Data.T);
                        text(tMid, cText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                    end
                end
            end
            % Set y-limits for current
            ylim([cMin-0.1*cdif, cMax+0.1*cdif]);
            xlabel('Time / s', 'FontSize', 14);
            ylabel('Current / A', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, 'layer', 'top');
            hold off;
        end
        function setColormap(mapName)
            % Set the colormap for all subsequent plots
            if nargin < 1
                mapName = BatteryLoggerPlot.DefaultColormap;
            end
            colormap(mapName);
        end
        function plotVoltageVsTime(testResult, cmap)
            if nargin < 2
                cmap = BatteryLoggerPlot.DefaultColormap;
            end
            figure; hold on;
            BatteryLoggerPlot.setColormap(cmap);
            color = BatteryLoggerPlot.DefaultColor;
            stepResults = testResult.StepResults;
            yMax = [];
            % First pass: find yMax for annotation placement
            for i = 1:numel(stepResults)
                step = stepResults{i};
                if isfield(step.Data, 'Voltage')
                    yMax = max([yMax; step.Data.Voltage(:)]);
                end
            end
            yText = yMax + 0.03*abs(yMax); % 3% above max
            for i = 1:numel(stepResults)
                step = stepResults{i};
                if isfield(step.Data, 'T') && isfield(step.Data, 'Voltage')
                    plot(step.Data.T, step.Data.Voltage, 'LineWidth', 2, 'Color', color);
                    tMid = mean(step.Data.T);
                    % Step number in gray, fixed y position
                    text(tMid, yText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                    if i > 1
                        xline(step.Data.T(1), 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'LineStyle', '-');
                    end
                end
            end
            xlabel('Time / s', 'FontSize', 14);
            ylabel('Voltage / V', 'FontSize', 14);
            title('Voltage vs Time', 'FontSize', 16);
            set(gca, 'FontSize', 13);
             hold off;
        end
        function plotCurrentVsTime(testResult, cmap)
            if nargin < 2
                cmap = BatteryLoggerPlot.DefaultColormap;
            end
            figure; hold on;
            BatteryLoggerPlot.setColormap(cmap);
            color = BatteryLoggerPlot.DefaultColor;
            stepResults = testResult.StepResults;
            yMax = [];
            for i = 1:numel(stepResults)
                step = stepResults{i};
                if isfield(step.Data, 'Current')
                    yMax = max([yMax; step.Data.Current(:)]);
                end
            end
            yText = yMax + 0.03*abs(yMax);
            for i = 1:numel(stepResults)
                step = stepResults{i};
                if isfield(step.Data, 'T') && isfield(step.Data, 'Current')
                    plot(step.Data.T, step.Data.Current, 'LineWidth', 2, 'Color', color);
                    tMid = mean(step.Data.T);
                    text(tMid, yText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                    if i > 1
                        xline(step.Data.T(1), 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'LineStyle', '-');
                    end
                end
            end
            xlabel('Time / s', 'FontSize', 14);
            ylabel('Current / A', 'FontSize', 14);
            title('Current vs Time', 'FontSize', 16);
            set(gca, 'FontSize', 13);
             hold off;
        end
        function plotSOCVsTime(testResult, cmap)
            if nargin < 2
                cmap = BatteryLoggerPlot.DefaultColormap;
            end
            figure; hold on;
            BatteryLoggerPlot.setColormap(cmap);
            color = BatteryLoggerPlot.DefaultColor;
            stepResults = testResult.StepResults;
            yMax = [];
            for i = 1:numel(stepResults)
                step = stepResults{i};
                if isfield(step.Data, 'SOC')
                    yMax = max([yMax; step.Data.SOC(:)]);
                end
            end
            yText = yMax + 0.03*abs(yMax);
            for i = 1:numel(stepResults)
                step = stepResults{i};
                if isfield(step.Data, 'T') && isfield(step.Data, 'SOC')
                    plot(step.Data.T, step.Data.SOC, 'LineWidth', 2, 'Color', color);
                    tMid = mean(step.Data.T);
                    text(tMid, yText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                    if i > 1
                        xline(step.Data.T(1), 'Color', [0.5 0.5 0.5], 'LineWidth', 1, 'LineStyle', '-');
                    end
                end
            end
            xlabel('Time / s', 'FontSize', 14);
            ylabel('SOC / 1', 'FontSize', 14);
            title('SOC vs Time', 'FontSize', 16);
            set(gca, 'FontSize', 13);
             hold off;
        end
        function plotAll(testResult, cmap)
            if nargin < 2
                cmap = BatteryLoggerPlot.DefaultColormap;
            end
            BatteryLoggerPlot.plotVoltageVsTime(testResult, cmap);
            BatteryLoggerPlot.plotCurrentVsTime(testResult, cmap);
            BatteryLoggerPlot.plotSOCVsTime(testResult, cmap);
        end
        function plotThreeElectrodeVoltageAndCurrentVsTime(testResults, varargin)
            % Ensure testResults is a cell array
            if ~iscell(testResults)
                testResults = {testResults};
            end

            % Parse optional arguments
            p = inputParser;
            addParameter(p, 'Colormap', BatteryLoggerPlot.DefaultColormap, @ischar);
            addParameter(p, 'Highlight_StepType', '_', @ischar);
            addParameter(p, 'Highlight_StepLabel', '_', @ischar);
            addParameter(p, 'Highlight_Criteria', {}, @iscell);
            addParameter(p, 'Colors', {}, @iscell);
            addParameter(p, 'LineTypes', {}, @iscell);
            parse(p, varargin{:});

            cmap = p.Results.Colormap;
            highlightCriteria = p.Results.Highlight_Criteria;
            colors = p.Results.Colors;
            lineTypes = p.Results.LineTypes;

            % Use winter colormap for voltages, autumn for current
            winterMap = colormap('winter');
            autumnMap = colormap('autumn');

            % Default colors and line types if not provided
            if isempty(colors) && numel(testResults) == 1
                colors = {winterMap(round(size(winterMap,1)*0.5),:), ... % Voltage
                          winterMap(round(size(winterMap,1)*0.3),:), ... % Negative Electrode
                          winterMap(round(size(winterMap,1)*0.7),:), ... % Positive Electrode
                          autumnMap(round(size(autumnMap,1)*0.5),:)};   % Current
            elseif isempty(colors)
                colors = lines(numel(testResults)); % Generate distinct colors for multiple testResults
            end

            if isempty(lineTypes) && numel(testResults) == 1
                lineTypes = {'-', '-', '-', '-'}; % Default line types
            elseif isempty(lineTypes)
                lineTypes = repmat({'-'}, 1, numel(testResults)); % Default line type for multiple testResults
            end

            % Initialize limits
            vMax = -inf;
            vMin = inf;
            cMax = -inf;
            cMin = inf;

            % Find yMax for annotation placement across all testResults
            for testResult = testResults
                testResult=testResult{1};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Voltage')
                        vMax = max([vMax; step.Data.Voltage(:)]);
                        vMin = min([vMin; step.Data.Voltage(:)]);
                    end
                    if isfield(step.Data, 'Current')
                        cMax = max([cMax; step.Data.Current(:)]);
                        cMin = min([cMin; step.Data.Current(:)]);
                    end
                end
            end

            % Ensure valid limits
            if isinf(vMax) || isinf(vMin) || vMax <= vMin
                vMax = 1; % Default value if no data or invalid range
                vMin = 0;
            end
            if isinf(cMax) || isinf(cMin) || cMax <= cMin
                cMax = 1; % Default value if no data or invalid range
                cMin = 0;
            end

            vdif = vMax - vMin; % Calculate voltage range
            cdif = cMax - cMin; % Calculate current range

            if cMin > 0
                cMin = 0;
            end
            if cMax < 0
                cMax = 0;
            end
            vText = vMax + 0.03 * abs(vMax);
            cText = cMax + 0.03 * abs(cMax);

            figure;
            % Voltage subplot
            subplot(4,1,1); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Voltage')
                        plot(step.Data.Capacity_Step, step.Data.Voltage, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});

                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, vText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            % Set y-limits for voltage
            ylim([vMin - 0.1 * vdif, vMax + 0.1 * vdif]);
            ylabel('Voltage / V', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;

            % Negative electrode potential subplot
            subplot(4,1,2); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Potential_NegativeElectrode')
                        plot(step.Data.Capacity_Step, step.Data.Potential_NegativeElectrode, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});

                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, vText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            ylabel('Negative Electrode / V', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;

            % Positive electrode potential subplot
            subplot(4,1,3); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Potential_PositiveElectrode')
                        plot(step.Data.Capacity_Step, step.Data.Potential_PositiveElectrode, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});

                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, vText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            ylabel('Positive Electrode / V', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;

            % Current subplot
            subplot(4,1,4); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Current')
                        currentData = step.Data.Current;
                        if strcmp(step.Type, 'Discharge')
                            currentData = -currentData; % Reverse sign for discharge
                        end
                        plot(step.Data.Capacity_Step, currentData, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});

                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, cText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            % Set y-limits for current
            ylim([cMin - 0.1 * cdif, cMax + 0.1 * cdif]);
            xlabel('Capacity / Ah', 'FontSize', 14);
            ylabel('Current / A', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;
        end
        function plotThreeElectrodeVoltageAndCurrentVsCapacity(testResults, varargin)
            % Ensure testResults is a cell array
            if ~iscell(testResults)
                testResults = {testResults};
            end

            % Parse optional arguments
            p = inputParser;
            addParameter(p, 'Colormap', BatteryLoggerPlot.DefaultColormap, @ischar);
            addParameter(p, 'Highlight_StepType', '_', @ischar);
            addParameter(p, 'Highlight_StepLabel', '_', @ischar);
            addParameter(p, 'Highlight_Criteria', {}, @iscell);
            addParameter(p, 'Colors', {}, @iscell);
            addParameter(p, 'LineTypes', {}, @iscell);
            parse(p, varargin{:});

            cmap = p.Results.Colormap;
            highlightCriteria = p.Results.Highlight_Criteria;
            colors = p.Results.Colors;
            lineTypes = p.Results.LineTypes;

            % Use winter colormap for voltages, autumn for current
            winterMap = colormap('winter');
            autumnMap = colormap('autumn');

            % Default colors and line types if not provided
            if isempty(colors) && numel(testResults) == 1
                colors = {winterMap(round(size(winterMap,1)*0.5),:), ... % Voltage
                          winterMap(round(size(winterMap,1)*0.3),:), ... % Negative Electrode
                          winterMap(round(size(winterMap,1)*0.7),:), ... % Positive Electrode
                          autumnMap(round(size(autumnMap,1)*0.5),:)};   % Current
            elseif isempty(colors)
                colors = lines(numel(testResults)); % Generate distinct colors for multiple testResults
            end

            if isempty(lineTypes) && numel(testResults) == 1
                lineTypes = {'-', '-', '-', '-'}; % Default line types
            elseif isempty(lineTypes)
                lineTypes = repmat({'-'}, 1, numel(testResults)); % Default line type for multiple testResults
            end

            % Initialize limits
            vMax = -inf;
            vMin = inf;
            cMax = -inf;
            cMin = inf;

            % Find yMax for annotation placement across all testResults
            for testResult = testResults
                testResult=testResult{1};
                if isobject(testResult) && isa(testResult,'TestResultStep')
                    stepResults = testResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Voltage')
                        vMax = max([vMax; step.Data.Voltage(:)]);
                        vMin = min([vMin; step.Data.Voltage(:)]);
                    end
                    if isfield(step.Data, 'Current')
                        cMax = max([cMax; step.Data.Current(:)]);
                        cMin = min([cMin; step.Data.Current(:)]);
                    end
                end
            end

            % Ensure valid limits
            if isinf(vMax) || isinf(vMin) || vMax <= vMin
                vMax = 1; % Default value if no data or invalid range
                vMin = 0;
            end
            if isinf(cMax) || isinf(cMin) || cMax <= cMin
                cMax = 1; % Default value if no data or invalid range
                cMin = 0;
            end

            vdif = vMax - vMin; % Calculate voltage range
            cdif = cMax - cMin; % Calculate current range

            if cMin > 0
                cMin = 0;
            end
            if cMax < 0
                cMax = 0;
            end
            vText = vMax + 0.03 * abs(vMax);
            cText = cMax + 0.03 * abs(cMax);

            figure;
            % Voltage subplot
            subplot(4,1,1); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Voltage')
                        capacity_step = step.Data.Capacity_Step;
                        if strcmp(step.TestStep.Direction, 'Discharge')
                           % currentData = -currentData; % Reverse sign for discharge
                            capacity_step = -step.Data.Capacity_Step;
                        end
                        plot(capacity_step, step.Data.Voltage, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});
                        cmax(idx)=capacity_step(end);

                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, vText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            % Set y-limits for voltage
            ylim([vMin - 0.1 * vdif, vMax + 0.1 * vdif]);
            xlim([0, max(cmax)]);
            ylabel('Voltage / V', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;

            % Negative electrode potential subplot
            subplot(4,1,2); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Potential_NegativeElectrode')
                        capacity_step = step.Data.Capacity_Step;
                        if strcmp(step.TestStep.Direction, 'Discharge')
                           % currentData = -currentData; % Reverse sign for discharge
                            capacity_step = -step.Data.Capacity_Step;
                        end
                        plot(capacity_step, step.Data.Potential_NegativeElectrode, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});
cmax(idx)=capacity_step(end);
                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, vText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            ylabel('Negative Electrode / V', 'FontSize', 14);
            xlim([0, max(cmax)]);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;

            % Positive electrode potential subplot
            subplot(4,1,3); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Potential_PositiveElectrode')
                        capacity_step = step.Data.Capacity_Step;
                        if strcmp(step.TestStep.Direction, 'Discharge')
                           % currentData = -currentData; % Reverse sign for discharge
                            capacity_step = -step.Data.Capacity_Step;
                        end
                        plot(capacity_step, step.Data.Potential_PositiveElectrode, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});
cmax(idx)=capacity_step(end);
                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, vText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            ylabel('Positive Electrode / V', 'FontSize', 14);
            xlim([0, max(cmax)]);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;

            % Current subplot
            subplot(4,1,4); hold on;
            for idx = 1:numel(testResults)
                testResult = testResults{idx};
                if isstruct(testResult) && isfield(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                elseif isobject(testResult) && isprop(testResult, 'StepResults')
                    stepResults = testResult.StepResults;
                else
                    error('Invalid testResult format. Ensure it contains StepResults.');
                end

                for i = 1:numel(stepResults)
                    step = stepResults{i};
                    if isfield(step.Data, 'Capacity_Step') && isfield(step.Data, 'Current')
                        currentData = step.Data.Current;
                        capacity_step = step.Data.Capacity_Step;
                        if strcmp(step.TestStep.Direction, 'Discharge')
                            %currentData = -currentData; % Reverse sign for discharge
                            capacity_step = -step.Data.Capacity_Step;
                        end
                        plot(capacity_step, currentData, 'LineWidth', 2, 'Color', colors{min(idx, numel(colors))}, 'LineStyle', lineTypes{min(idx, numel(lineTypes))});
cmax(idx)=capacity_step(end);
                        % Add step number if total steps < 5
                        if numel(stepResults) < 5
                            tMid = mean(step.Data.Capacity_Step);
                            text(tMid, cText, num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
            end
            % Set y-limits for current
            ylim([cMin - 0.1 * cdif, cMax + 0.1 * cdif]);
            xlim([0, max(cmax)]);
            xlabel('Capacity / As', 'FontSize', 14);
            ylabel('Current / A', 'FontSize', 14);
            set(gca, 'FontSize', 13);
            set(gca, 'Layer', 'top');
            hold off;
        end
    end
end

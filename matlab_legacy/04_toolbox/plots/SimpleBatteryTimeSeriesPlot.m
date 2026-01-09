classdef SimpleBatteryTimeSeriesPlot
    % SimpleBatteryTimeSeriesPlot: A static class for plotting specified properties vs time.
    % Usage: SimpleBatteryTimeSeriesPlot.plotPropertiesVsTime(testResult, {'Voltage', 'Current'})

    properties(Constant)
        PropertyUnits = struct(...
            'Voltage', struct('unit','V','label','Voltage'), ...
            'Current', struct('unit','A','label','Current'), ...
            'Tamb', struct('unit','°C','label','T_{amb}'), ...
            'Capacity_Step', struct('unit','As','label','Step C'), ...
            'Potential_NegativeElectrode', struct('unit','V','label','\Phi_{neg}'), ...
            'Potential_PositiveElectrode', struct('unit','V','label','\Phi_{pos}') ...
        );
    end

    methods(Static)
        function plotPropertiesVsTime(testResult, properties, varargin)
            % Parse optional arguments
            p = inputParser;
            addParameter(p, 'Colormap', 'winter', @ischar); % Default colormap set to winter
            addParameter(p, 'Highlight_StepType', '_', @ischar);
            addParameter(p, 'Highlight_StepLabel', '_', @ischar);
            addParameter(p, 'Highlight_Criteria', {}, @iscell);
            parse(p, varargin{:});

            cmap = p.Results.Colormap;
            highlightCriteria = p.Results.Highlight_Criteria;

            % Generate distinct colors for each highlight criterion
            numCriteria = numel(highlightCriteria);
            highlightColors = repmat([0.8, 0.8, 0.8], numCriteria, 1) + (lines(numCriteria) * 0.2); % Slightly colored gray

            % Generate colors for properties without creating a new figure
            colormapMap = feval(cmap); % Use feval to avoid creating a new figure
            numProperties = numel(properties);
            propertyColors = colormapMap(round(linspace(1, size(colormapMap, 1)/2, numProperties)), :);

            stepResults = testResult.StepResults;
            numSteps = numel(stepResults);

            % Initialize limits for each property
            propertyLimits = struct();
            for prop = properties
                propertyLimits.(prop{1}) = struct('Max', -inf, 'Min', inf);
            end

            % Find limits for annotation placement
            for i = 1:numSteps
                step = stepResults{i};
                for prop = properties
                    % Support nested fields for electrode potentials
                    if contains(prop{1}, '.')
                        try
                            val = getfield(step.Data, strsplit(prop{1}, '.'));
                        catch
                            continue;
                        end
                    elseif isfield(step.Data, prop{1})
                        val = step.Data.(prop{1});
                    else
                        continue;
                    end
                    % Only update limits if val is numeric and non-empty
                    if isnumeric(val) && ~isempty(val)
                        propertyLimits.(prop{1}).Max = max([propertyLimits.(prop{1}).Max; val(:)]);
                        propertyLimits.(prop{1}).Min = min([propertyLimits.(prop{1}).Min; val(:)]);
                    end
                end
            end

            figure;
            for pIdx = 1:numProperties
                prop = properties{pIdx};
                subplot(numProperties, 1, pIdx); hold on;
                % Render background colors first
                for i = 1:numSteps
                    step = stepResults{i};
                    if isfield(step.Data, 'T') && (isfield(step.Data, prop) || contains(prop, '.'))
                        % Determine background color based on multiple criteria
                        bgColor = [0.9, 0.9, 0.9]; % Default light gray
                        for j = 1:numCriteria
                            criterion = highlightCriteria{j};
                            if isfield(criterion, 'Type') && isfield(criterion, 'Value') && ~isempty(step.TestStep)
                                if strcmp(criterion.Type, 'StepType') && isprop(step, 'TestStep') && isa(step.TestStep, criterion.Value)
                                    bgColor = highlightColors(j, :); % Highlight by step type
                                    break;
                                elseif strcmp(criterion.Type, 'StepLabel') && isprop(step, 'TestStep') && isprop(step.TestStep, 'TickLabel') && strcmp(step.TestStep.TickLabel, criterion.Value)
                                    bgColor = highlightColors(j, :); % Highlight by step label
                                    break;
                                end
                            end
                        end

                        % Alternate background colors if no highlight criteria match
                        if isequal(bgColor, [0.9, 0.9, 0.9])
                            if mod(i, 2) == 0
                                bgColor = [0.95, 0.95, 0.95]; % Very light gray
                            end
                        end

                        % Fill background
                        fill([step.Data.T(1), step.Data.T(end), step.Data.T(end), step.Data.T(1)], ...
                             [propertyLimits.(prop).Min - 0.1 * abs(propertyLimits.(prop).Max - propertyLimits.(prop).Min), ...
                              propertyLimits.(prop).Min - 0.1 * abs(propertyLimits.(prop).Max - propertyLimits.(prop).Min), ...
                              propertyLimits.(prop).Max + 0.1 * abs(propertyLimits.(prop).Max - propertyLimits.(prop).Min), ...
                              propertyLimits.(prop).Max + 0.1 * abs(propertyLimits.(prop).Max - propertyLimits.(prop).Min)], ...
                             bgColor, 'EdgeColor', 'none');
                    end
                end
                % Render property plots
                for i = 1:numSteps
                    step = stepResults{i};
                    if isfield(step.Data, 'T') && (isfield(step.Data, prop) || contains(prop, '.'))
                        % Support nested fields for electrode potentials
                        if contains(prop, '.')
                            val = getfield(step.Data, strsplit(prop, '.'));
                        else
                            val = step.Data.(prop);
                        end
                        plot(step.Data.T, val, 'LineWidth', 2, 'Color', propertyColors(pIdx, :));
                        % Add step number if total steps < 5
                        if numSteps < 3
                            tMid = mean(step.Data.T);
                            text(tMid, propertyLimits.(prop).Max + 0.03 * abs(propertyLimits.(prop).Max), num2str(i), 'FontWeight', 'bold', 'FontSize', 14, 'Color', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
                        end
                    end
                end
                % Set y-limits for property
                ylim_calc=([propertyLimits.(prop).Min - 0.1 * abs(propertyLimits.(prop).Max - propertyLimits.(prop).Min), ...
                      propertyLimits.(prop).Max + 0.1 * abs(propertyLimits.(prop).Max - propertyLimits.(prop).Min)]);
                
          
                if ylim_calc(1) ~= ylim_calc(2) && ~any(isnan(ylim_calc))
                    ylim(real(ylim_calc))
                end
                
                % Set x-limits from 0 to max time across all steps
                maxT = 0;
                for iStep = 1:numSteps
                    if isfield(stepResults{iStep}.Data, 'T') && ~isempty(stepResults{iStep}.Data.T)
                        maxT = max(maxT, max(stepResults{iStep}.Data.T));
                    end
                end
                if maxT ~= 0 && ~isnan(maxT)
                    xlim([0, maxT]);
                end
                
                % Add units for electrode potentials and use label from PropertyUnits if available
                if isfield(SimpleBatteryTimeSeriesPlot.PropertyUnits, prop)
                    labelStruct = SimpleBatteryTimeSeriesPlot.PropertyUnits.(prop);
                    ylabel([labelStruct.label, ' / ', labelStruct.unit], 'FontSize', 14);
                else
                    ylabel([prop], 'FontSize', 14);
                end
                set(gca, 'FontSize', 13);
                set(gca, 'Layer', 'top');
                hold off;
            end
            xlabel('Time / s', 'FontSize', 14);
        end
    end
end

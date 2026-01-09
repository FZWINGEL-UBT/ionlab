classdef ResultStepPlot
    % ResultStepPlot: Static methods to plot individual TestResultStep types
    methods(Static)
        function CompareImpedance(steps, stepnames)
            % Compare multiple impedance steps in one Nyquist and Bode plot
            if ~iscell(steps)
                steps = num2cell(steps);
            end
            nSteps = numel(steps);
            if nargin < 2 || isempty(stepnames)
                stepnames = cellfun(@(s,i) ['Step ' num2str(i)], steps, num2cell(1:nSteps), 'UniformOutput', false);
            end
            colors = lines(nSteps);
            % Nyquist plot
            figure;
            hold on;
            for i = 1:nSteps
                step = steps{i};
                if isfield(step.Data, 'Impedance_R_Ohm') && isfield(step.Data, 'Impedance_I_Ohm')
                    data = step.Data;
                elseif isfield(step.Data, 'Table')
                    data = step.Data.Table;
                else
                    error('Step does not contain impedance data in expected format.');
                end
                plot(data.Impedance_R_Ohm, -data.Impedance_I_Ohm, 'o-', 'LineWidth', 1.5, 'Color', colors(i,:), 'DisplayName', stepnames{i});
            end
            xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
            set(gca, 'FontSize', 14)
            grid on;
            axis equal;
            legend show;
            %title('Nyquist Comparison');
             box on
            hold off;
           
            % Bode plot
            figure;
            hold on;
            for i = 1:nSteps
                step = steps{i};
                if isfield(step.Data, 'Impedance_R_Ohm') && isfield(step.Data, 'Impedance_I_Ohm')
                    data = step.Data;
                elseif isfield(step.Data, 'Table')
                    data = step.Data.Table;
                else
                    error('Step does not contain impedance data in expected format.');
                end
                if isfield(data, 'Frequency_Hz')
                    Zmag = sqrt(data.Impedance_R_Ohm.^2 + data.Impedance_I_Ohm.^2);
                    semilogx(data.Frequency_Hz, Zmag, 'o-', 'LineWidth', 1.5, 'Color', colors(i,:), 'DisplayName', stepnames{i});
                end
            end
            xlabel('Frequency / Hz'); ylabel('|Z| / \Omega');
           % title('Bode Comparison'); grid on;
            legend show;
            box on
            hold off;
        end
        function plotImpedance(step)
            % Plot Nyquist and Bode plots for impedance step
            % Accept both struct and table for step.Data
            if isfield(step.Data, 'Impedance_R_Ohm') && isfield(step.Data, 'Impedance_I_Ohm')
                data = step.Data;
            elseif isfield(step.Data, 'Table')
                data = step.Data.Table;
            else
                error('Step does not contain impedance data in expected format.');
            end
            if ~isfield(data, 'Impedance_R_Ohm') || ~isfield(data, 'Impedance_I_Ohm')
                error('Impedance data missing required fields.');
            end
            % Nyquist plot
            figure;
            winterMap = colormap('winter');
            colorNyquist = winterMap(round(size(winterMap,1)*0.7),:); % blueish
            plot(data.Impedance_R_Ohm, -data.Impedance_I_Ohm, 'o','LineWidth', 1.5, 'Color', colorNyquist);
            xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
            set(gca, 'FontSize', 14)
            grid on;
            axis equal;
            xMin = min([0; data.Impedance_R_Ohm(:)]);
            xMax = max([0; data.Impedance_R_Ohm(:)]);
            yMin = min([0; -data.Impedance_I_Ohm(:)]);
            yMax = max([0; -data.Impedance_I_Ohm(:)]);
            xlim([xMin xMax]);
            ylim([yMin yMax]);
            set(gca, 'XTick', unique([0 get(gca,'XTick')]));
            set(gca, 'YTick', unique([0 get(gca,'YTick')]));
            % Bode plot
            if isfield(data, 'Frequency_Hz')
                autumnMap = colormap('autumn');
                colorBode = autumnMap(round(size(autumnMap,1)*0.7),:); % orangeish
                Zmag = sqrt(data.Impedance_R_Ohm.^2 + data.Impedance_I_Ohm.^2);
                figure;
                semilogx(data.Frequency_Hz, Zmag, 'o-', 'Color', colorBode, 'LineWidth', 1.5);
                xlabel('Frequency / Hz'); ylabel('|Z| / \Omega');
                title('Bode Plot'); grid on;
            end
        end
        function plotVoltage(step)
            if isfield(step.Data, 'T') && isfield(step.Data, 'Voltage')
                figure;
                plot(step.Data.T, step.Data.Voltage, 'LineWidth', 2);
                xlabel('Time / s'); ylabel('Voltage / V');
                title('Voltage vs Time'); grid on;
            else
                error('Step does not contain voltage data.');
            end
        end
        function plotCurrent(step)
            if isfield(step.Data, 'T') && isfield(step.Data, 'Current')
                figure;
                plot(step.Data.T, step.Data.Current, 'LineWidth', 2);
                xlabel('Time / s'); ylabel('Current / A');
                title('Current vs Time'); grid on;
            else
                error('Step does not contain current data.');
            end
        end
        function plotSOC(step)
            if isfield(step.Data, 'T') && isfield(step.Data, 'SOC')
                figure;
                plot(step.Data.T, step.Data.SOC, 'LineWidth', 2);
                xlabel('Time / s'); ylabel('SOC / 1');
                title('SOC vs Time'); grid on;
            else
                error('Step does not contain SOC data.');
            end
        end
        function plotThreeElectrodeImpedance(step)
            % Check if the step contains three-electrode impedance data
            if isfield(step.Data, 'Impedance_R_NegativeElectrode') && isfield(step.Data, 'Impedance_I_NegativeElectrode') && ...
               isfield(step.Data, 'Impedance_R_PositiveElectrode') && isfield(step.Data, 'Impedance_I_PositiveElectrode')

                % Nyquist plot for Full Cell, Negative Electrode, and Positive Electrode
                figure;
                subplot(1, 3, 1);
                plot(step.Data.Impedance_R_Ohm, -step.Data.Impedance_I_Ohm, 'o-', 'LineWidth', 1.5);
                xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
                title('Full Cell'); grid on; axis equal;

                subplot(1, 3, 2);
                plot(step.Data.Impedance_R_NegativeElectrode, -step.Data.Impedance_I_NegativeElectrode, 'o-', 'LineWidth', 1.5);
                xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
                title('Negative Electrode'); grid on; axis equal;

                subplot(1, 3, 3);
                plot(step.Data.Impedance_R_PositiveElectrode, -step.Data.Impedance_I_PositiveElectrode, 'o-', 'LineWidth', 1.5);
                xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
                title('Positive Electrode'); grid on; axis equal;
            else
                error('Step does not contain three-electrode impedance data.');
            end
        end
        function CompareThreeElectrodeImpedance(steps, stepnames)
            % Compare three-electrode impedance steps in one Nyquist plot
            if ~iscell(steps)
                steps = num2cell(steps);
            end
            nSteps = numel(steps);
            if nargin < 2 || isempty(stepnames)
                stepnames = cellfun(@(s,i) ['Step ' num2str(i)], steps, num2cell(1:nSteps), 'UniformOutput', false);
            end
            % Use a single colormap for all steps
            colormapWinter = colormap('winter');
            colors = colormapWinter(round(linspace(1, size(colormapWinter, 1), nSteps)), :);

            % Initialize axis limits
            xMin = Inf; xMax = -Inf; yMin = Inf; yMax = -Inf;

            % First pass: Determine global axis limits
            for i = 1:nSteps
                step = steps{i};
                if isfield(step.Data, 'Impedance_R_NegativeElectrode') && isfield(step.Data, 'Impedance_I_NegativeElectrode') && ...
                   isfield(step.Data, 'Impedance_R_PositiveElectrode') && isfield(step.Data, 'Impedance_I_PositiveElectrode')

                    xMin = min([xMin; step.Data.Impedance_R_Ohm(:); step.Data.Impedance_R_NegativeElectrode(:); step.Data.Impedance_R_PositiveElectrode(:)]);
                    xMax = max([xMax; step.Data.Impedance_R_Ohm(:); step.Data.Impedance_R_NegativeElectrode(:); step.Data.Impedance_R_PositiveElectrode(:)]);
                    yMin = min([yMin; -step.Data.Impedance_I_Ohm(:); -step.Data.Impedance_I_NegativeElectrode(:); -step.Data.Impedance_I_PositiveElectrode(:)]);
                    yMax = max([yMax; -step.Data.Impedance_I_Ohm(:); -step.Data.Impedance_I_NegativeElectrode(:); -step.Data.Impedance_I_PositiveElectrode(:)]);
                else
                    error('Step does not contain three-electrode impedance data.');
                end
            end

            % Second pass: Plot data
            figure;
            for i = 1:nSteps
                step = steps{i};

                subplot(1, 3, 1);
                hold on;
                plot(step.Data.Impedance_R_Ohm, -step.Data.Impedance_I_Ohm, 'o-', 'LineWidth', 1.5, 'Color', colors(i,:), 'DisplayName', stepnames{i});
                xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
                title('Full Cell'); grid on; axis equal;

                subplot(1, 3, 2);
                hold on;
                plot(step.Data.Impedance_R_NegativeElectrode, -step.Data.Impedance_I_NegativeElectrode, 'o-', 'LineWidth', 1.5, 'Color', colors(i,:), 'DisplayName', stepnames{i});
                xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
                title('Negative Electrode'); grid on; axis equal;

                subplot(1, 3, 3);
                hold on;
                plot(step.Data.Impedance_R_PositiveElectrode, -step.Data.Impedance_I_PositiveElectrode, 'o-', 'LineWidth', 1.5, 'Color', colors(i,:), 'DisplayName', stepnames{i});
                xlabel('Z_{Re} / \Omega'); ylabel('-Z_{Im} / \Omega');
                title('Positive Electrode'); grid on; axis equal;
            end

            % Apply global axis limits
            for j = 1:3
                subplot(1, 3, j);
                xlim([xMin xMax]);
                ylim([yMin yMax]);
            end

            % Add a single legend for all subplots
            legend('show', 'Location', 'best');
        end
    end
end

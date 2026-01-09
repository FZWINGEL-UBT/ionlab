classdef Dev_Zahner
    methods (Static)
        % Method to link a TestPlan to a TestResult

        % Method to translate a file into a TestResultStep
        function testResultStep = translateFileToTestResultStep(filePath)
            if ~isfile(filePath)
                error('File not found: %s', filePath);
            end

            % Read the file content
            fileContent = fileread(filePath);
            lines = regexp(fileContent, '\r?\n', 'split');

            % Parse header info and standardize keys/units
            header = struct();
            headerMap = { ...
                'File.......:', 'FileName';
                'System.....:', 'System';
                'Potential..:', 'Potential_V';
                'Current....:', 'Current_A';
                'Temperature:', 'Temperature_C';
                'Time.......:', 'Time';
                'Comment....:', 'Comment' ...
            };
            unitMap = struct('V', '', 'nA', 'e-9', 'uA', 'e-6', 'C', '', 'A', '', 'Hz', '', 'Ohm', '', 's', '', 'mV', 'e-3');
            for i = 1:min(15, numel(lines))
                line = strtrim(lines{i});
                for k = 1:size(headerMap,1)
                    key = headerMap{k,1};
                    stdName = headerMap{k,2};
                    if contains(line, key)
                        val = strtrim(extractAfter(line, ':'));
                        % Standardize units in value
                        units = fieldnames(unitMap);
                        for u = 1:numel(units)
                            if contains(val, units{u})
                                val = strrep(val, units{u}, unitMap.(units{u}));
                            end
                        end
                        header.(stdName) = val;
                    end
                end
            end

            % Find where the table starts
            tableStart = find(contains(lines, 'Number'), 1, 'first');
            if isempty(tableStart)
                error('Could not find data table in Zahner file.');
            end

            % Parse column names and standardize
            rawColNames = regexp(strtrim(lines{tableStart}), '\s+', 'split');
            colMap = { ...
                'Number', 'Index';
                'Frequency/Hz', 'Frequency_Hz';
                'impedance_R/Ohm', 'Impedance_R_Ohm';
                'impedance_I/Ohm', 'Impedance_I_Ohm';
                'Significance', 'Significance';
                'Time/s', 'Time_s';
                'Voltage/V', 'Voltage_V';
                'Current/A', 'Current_A' ...
            };
            colNames = cell(size(rawColNames));
            for c = 1:numel(rawColNames)
                mapped = false;
                for k = 1:size(colMap,1)
                    if strcmp(rawColNames{c}, colMap{k,1})
                        colNames{c} = colMap{k,2};
                        mapped = true;
                        break;
                    end
                end
                if ~mapped
                    colNames{c} = rawColNames{c};
                end
            end
            % Ensure column names are valid MATLAB field names
            colNames = matlab.lang.makeValidName(colNames);
            data = struct();
            for c = 1:numel(colNames)
                data.(colNames{c}) = [];
            end

            % Check if Impedance and Phase columns are present
            hasImpedancePhase = (ismember('Impedance_Ohm', colNames) || ismember('impedance_Ohm', colNames))  && (ismember('Phase_deg', colNames) || ismember('phase_deg', colNames));

            % Parse data rows
            for i = tableStart+1:length(lines)
                row = strtrim(lines{i});
                if isempty(row)
                    continue;
                end
                vals = regexp(row, '\s+', 'split');
                if numel(vals) ~= numel(colNames)
                    continue;
                end
                for c = 1:numel(colNames)
                    v = str2double(vals{c});
                    if isnan(v)
                        v = vals{c};
                    end
                    data.(colNames{c})(end+1,1) = v;
                end

                % If Impedance and Phase are present, calculate Real and Imaginary parts
                if hasImpedancePhase
                    impedance = str2double(vals{or(strcmp(colNames, 'Impedance_Ohm'),strcmp(colNames, 'impedance_Ohm')) });
                    phase = str2double(vals{strcmp(colNames, 'Phase_deg')});
                    if ~isnan(impedance) && ~isnan(phase)
                        realPart = impedance * cosd(phase);
                        imagPart = impedance * sind(phase);
                        % Ensure fields for Real and Imaginary parts exist before assignment
                        if ~isfield(data, 'Impedance_R_Ohm')
                            data.Impedance_R_Ohm = [];
                        end
                        if ~isfield(data, 'Impedance_I_Ohm')
                            data.Impedance_I_Ohm = [];
                        end
                        data.Impedance_R_Ohm(end+1,1) = realPart;
                        data.Impedance_I_Ohm(end+1,1) = imagPart;
                    end
                end
            end

            % Create TestResultStep object
            testResultStep = TestResultStep('ZahnerImpedance', header, []);
            % Store impedance data as struct, not table
            fields = fieldnames(data);
            for f = 1:numel(fields)
                testResultStep.Data.(fields{f}) = data.(fields{f});
            end
            testResultStep.Data.RawContent = fileContent;
        end

        % Method to translate files into a TestResultStep for a three-electrode setup
        function testResultStep = translateThreeElectrodeFilesToTestResultStep(varargin)
            % Parse input arguments
            p = inputParser;
            addParameter(p, 'FullCell', '', @(x) ischar(x) && isfile(x));
            addParameter(p, 'NegativeElectrode', '', @(x) ischar(x) && isfile(x));
            addParameter(p, 'PositiveElectrode', '', @(x) ischar(x) && isfile(x));
            parse(p, varargin{:});

            % Validate required files
            if isempty(p.Results.FullCell) || isempty(p.Results.NegativeElectrode) || isempty(p.Results.PositiveElectrode)
                error('All three file paths (FullCell, NegativeElectrode, PositiveElectrode) must be provided.');
            end

            % Parse each file
            fullCellData = Dev_Zahner.translateFileToTestResultStep(p.Results.FullCell);
            negElectrodeData = Dev_Zahner.translateFileToTestResultStep(p.Results.NegativeElectrode);
            posElectrodeData = Dev_Zahner.translateFileToTestResultStep(p.Results.PositiveElectrode);

            % Add data from negative and positive electrodes to the full cell data
            testResultStep = fullCellData;

            % Add negative electrode data
            if isfield(negElectrodeData.Data, 'Impedance_R_Ohm')
                testResultStep.Data.Impedance_R_NegativeElectrode = negElectrodeData.Data.Impedance_R_Ohm;
            end
            if isfield(negElectrodeData.Data, 'Impedance_I_Ohm')
                testResultStep.Data.Impedance_I_NegativeElectrode = negElectrodeData.Data.Impedance_I_Ohm;
            end

            % Add positive electrode data
            if isfield(posElectrodeData.Data, 'Impedance_R_Ohm')
                testResultStep.Data.Impedance_R_PositiveElectrode = posElectrodeData.Data.Impedance_R_Ohm;
            end
            if isfield(posElectrodeData.Data, 'Impedance_I_Ohm')
                testResultStep.Data.Impedance_I_PositiveElectrode = posElectrodeData.Data.Impedance_I_Ohm;
            end

            % Add metadata
            testResultStep.Metadata.FullCellFile = p.Results.FullCell;
            testResultStep.Metadata.NegativeElectrodeFile = p.Results.NegativeElectrode;
            testResultStep.Metadata.PositiveElectrodeFile = p.Results.PositiveElectrode;
        end
    end

    methods (Static)
        function eisStep = makeEISStepFromFile(filePath)
            % Parse the file to extract frequency and amplitude info
            step = Dev_Zahner.translateFileToTestResultStep(filePath);
            data = step.Data;
            % Use Frequency_Hz and Amplitude if available
            if isfield(data, 'Frequency_Hz')
                freqs = data.Frequency_Hz;
            else
                error('Frequency_Hz not found in Zahner file.');
            end
            % Try to get amplitude from header, fallback to default
            amplitude = 0.01;
            if isfield(step, 'Header') && isfield(step.Header, 'Potential_V')
                ampVal = str2double(step.Header.Potential_V);
                if ~isnan(ampVal)
                    amplitude = ampVal;
                end
            end
            eisStep = EISStep('Name', 'EIS_from_Zahner', 'Frequencies', freqs, 'Amplitude', amplitude, 'Mode', 'potentiostatic');
        end
    end
end

classdef Dev_Basytec
    methods (Static)
        function AddEISData(EISfilepaths,testResult)
            % Sort the EIS file paths in chronological order based on the timestamp in the file name
            timestamps = cellfun(@(filepath) regexp(filepath, '\d{12}', 'match', 'once'), EISfilepaths, 'UniformOutput', false);
            datetimeValues = datetime(timestamps, 'InputFormat', 'yyMMddHHmmss');
            [~, sortedIndices] = sort(datetimeValues);
            sortedEISfilepaths = EISfilepaths(sortedIndices);

            % Split the EIS file paths into FullCell, NegativeElectrode, and PositiveElectrode categories
            fullCellPaths = EISfilepaths(endsWith(EISfilepaths, '_ser00.txt'));
            negativeElectrodePaths = EISfilepaths(endsWith(EISfilepaths, '_ser03.txt'));
            positiveElectrodePaths = EISfilepaths(endsWith(EISfilepaths, '_ser01.txt'));

            % Sort each category based on the timestamp in the file name
            fullCellPaths = sortFilesByTimestamp(fullCellPaths);
            negativeElectrodePaths = sortFilesByTimestamp(negativeElectrodePaths);
            positiveElectrodePaths = sortFilesByTimestamp(positiveElectrodePaths);

            % Ensure all types are present
            if isempty(fullCellPaths) || isempty(negativeElectrodePaths) || isempty(positiveElectrodePaths)
                error('Missing one or more required file types: FullCell, NegativeElectrode, PositiveElectrode.');
            end

            % Helper function to sort file paths by timestamp
            function sortedPaths = sortFilesByTimestamp(paths)
                timestamps = cellfun(@(filepath) regexp(filepath, '\d{12}', 'match', 'once'), paths, 'UniformOutput', false);
                datetimeValues = datetime(timestamps, 'InputFormat', 'yyMMddHHmmss');
                [~, sortedIndices] = sort(datetimeValues);
                sortedPaths = paths(sortedIndices);
            end

            % Initialize eisFileIndex to track unused files
            eisFileIndex = 1;

            % Iterate through all TestResultSteps in testResult
            for i = 1:numel(testResult.StepResults)
                resultStep = testResult.StepResults{i};

                % Check if the step is an EIS step by verifying its type
                if isa(resultStep.TestStep, 'EISStep')
                    % Load the EIS data using Dev_Zahner for three-electrode setup
                    try
                        EISData = Dev_Zahner.translateThreeElectrodeFilesToTestResultStep( ...
                            'FullCell', fullCellPaths{eisFileIndex}, ...
                            'NegativeElectrode', negativeElectrodePaths{eisFileIndex}, ...
                            'PositiveElectrode', positiveElectrodePaths{eisFileIndex});

                        % Assign the data to the TestResultStep
                        testResult.StepResults{i}.Data = EISData.Data;
                        testResult.StepResults{i}.TestStep.Frequencies = EISData.Data.Frequency_Hz;

                        % Increment eisFileIndex
                        eisFileIndex = eisFileIndex + 1;
                    catch ME
                        warning('Failed to load EIS data for step %d. Error: %s', i, ME.message);
                    end
                end
            end

            % Check if there are unused EIS files
            if eisFileIndex <= numel(sortedEISfilepaths)
                warning('Some EIS files were not used.');
            end
        end

        function AddEISData2(EISfilepaths,testResult)
            % Sort the EIS file paths in chronological order based on the timestamp in the file name
            timestamps = cellfun(@(filepath) regexp(filepath, '\d{12}', 'match', 'once'), EISfilepaths, 'UniformOutput', false);
            datetimeValues = datetime(timestamps, 'InputFormat', 'yyMMddHHmmss');
            [~, sortedIndices] = sort(datetimeValues);
            sortedEISfilepaths = EISfilepaths(sortedIndices);

            % Split the EIS file paths into FullCell, NegativeElectrode, and PositiveElectrode categories
            fullCellPaths = EISfilepaths(endsWith(EISfilepaths, '_ser00.txt'));
            negativeElectrodePaths = EISfilepaths(endsWith(EISfilepaths, '_ser02.txt'));
            positiveElectrodePaths = EISfilepaths(endsWith(EISfilepaths, '_ser01.txt'));

            % Sort each category based on the timestamp in the file name
            fullCellPaths = sortFilesByTimestamp(fullCellPaths);
            negativeElectrodePaths = sortFilesByTimestamp(negativeElectrodePaths);
            positiveElectrodePaths = sortFilesByTimestamp(positiveElectrodePaths);

            % Ensure all types are present
            if isempty(fullCellPaths) || isempty(negativeElectrodePaths) || isempty(positiveElectrodePaths)
                error('Missing one or more required file types: FullCell, NegativeElectrode, PositiveElectrode.');
            end

            % Helper function to sort file paths by timestamp
            function sortedPaths = sortFilesByTimestamp(paths)
                timestamps = cellfun(@(filepath) regexp(filepath, '\d{12}', 'match', 'once'), paths, 'UniformOutput', false);
                datetimeValues = datetime(timestamps, 'InputFormat', 'yyMMddHHmmss');
                [~, sortedIndices] = sort(datetimeValues);
                sortedPaths = paths(sortedIndices);
            end

            % Initialize eisFileIndex to track unused files
            eisFileIndex = 1;

            % Iterate through all TestResultSteps in testResult
            for i = 1:numel(testResult.StepResults)
                resultStep = testResult.StepResults{i};

                % Check if the step is an EIS step by verifying its type
                if isa(resultStep.TestStep, 'EISStep')
                    % Load the EIS data using Dev_Zahner for three-electrode setup
                    try
                        EISData = Dev_Zahner.translateThreeElectrodeFilesToTestResultStep( ...
                            'FullCell', fullCellPaths{eisFileIndex}, ...
                            'NegativeElectrode', negativeElectrodePaths{eisFileIndex}, ...
                            'PositiveElectrode', positiveElectrodePaths{eisFileIndex});

                        % Assign the data to the TestResultStep
                        testResult.StepResults{i}.Data = EISData.Data;
                        testResult.StepResults{i}.TestStep.Frequencies = EISData.Data.Frequency_Hz;

                        % Increment eisFileIndex
                        eisFileIndex = eisFileIndex + 1;
                    catch ME
                        warning('Failed to load EIS data for step %d. Error: %s', i, ME.message);
                    end
                end
            end

            % Check if there are unused EIS files
            if eisFileIndex <= numel(sortedEISfilepaths)
                warning('Some EIS files were not used.');
            end
        end
        % Method to link a TestPlan to a TestResult
        function resultSteplinkTestPlanToResult(testPlan, testResult)
            if ~isa(testPlan, 'TestPlan')
                error('Input must be a TestPlan object.');
            end
            if ~isa(testResult, 'TestResult')
                error('Input must be a TestResult object.');
            end

            % Set the TestPlan in the TestResult
            testResult.TestPlan = testPlan;

            % Helper function to search recursively for a matching step
            function matchingStep = findMatchingStep(steps, lineValue)
                matchingStep = [];
                for k = 1:numel(steps)
                    step = steps{k};
                    if isfield(step.Metadata, 'Line') && isequal(step.Metadata.Line, lineValue)
                        matchingStep = step;
                        return;
                    elseif isa(step, 'LoopStep') 
                        % Recursively search in SubSteps if it's a LoopStep'
                        matchingStep = findMatchingStep(step.Steps, lineValue);
                        if ~isempty(matchingStep)
                            return;
                        end
                    end
                end
            end

            % Iterate through each TestResultStep in the TestResult
            for i = 1:numel(testResult.StepResults)
                resultStep = testResult.StepResults{i};

                % Ensure the resultStep has metadata with a Line field
                if ~isfield(resultStep.Metadata, 'Line')
                    warning('TestResultStep %s does not have a Line field in its metadata.', resultStep.StepName);
                    continue;
                end

                % Extract the Line value
                lineValue = resultStep.Metadata.Line;

                % Search for a matching step in the TestPlan recursively
                matchingStep = findMatchingStep(testPlan.Steps, lineValue);

                % Link the TestStep to the TestResultStep
                if ~isempty(matchingStep)
                    resultStep.setTestStep(matchingStep);
                else
                    warning('No matching TestStep found in TestPlan for Line %s.', lineValue);
                end
            end
        end

        % Method to load experimental results into a TestResult
        function testResult = loadExperimentalResult(filepath)
            if ~isfile(filepath)
                error('File not found: %s', filepath);
            end

            % Example logic to parse the file and create a TestResult
            fileContent = fileread(filepath);
            lines = regexp(fileContent, '\r?\n', 'split');

            % Extract metadata (example)
            metadata = struct('SourceFile', filepath);

            % Create TestResult object
            testResult = TestResult('ExperimentalResult', metadata, [], [], []);

            % Detect header lines marked by '~'
            headerLines = lines(startsWith(lines, '~'));
            if isempty(headerLines)
                error('No header lines detected in the file.');
            end

            % Use the last header line as the table column names
            headerRow = strtrim(headerLines{end});
            headerColumns = strsplit(replace(headerRow,'~',''), ',');

            % Adjust headerColumns to replace invalid characters
            headerColumns = strrep(headerColumns, '-', '_');
            headerColumns = strrep(headerColumns, '[', '_');
            headerColumns = strrep(headerColumns, ']', '_');
            headerColumns = strrep(headerColumns, '°', 'Grad');
            headerColumns = strrep(headerColumns, '.', 'Dot');

            % Define column translation, exclusion, and unit conversion
            columnRules = struct('Time_h_', struct('StandardName', 'T', 'Factor', 3600),...
                'I_A_', struct('StandardName', 'Current', 'Factor', 1),...
                'U_V_', struct('StandardName', 'Voltage', 'Factor', 1),...
                'Urn_V_',struct('StandardName', 'Potential_NegativeElectrode', 'Factor', 1),...
                'Urp_V_', struct('StandardName', 'Potential_PositiveElectrode', 'Factor', 1),...
                'Ah_Step', struct('StandardName', 'Capacity_Step', 'Factor', 3600),...
                'Line', struct('StandardName', 'Line', 'Factor', 1),...
                'Climate_T', struct('StandardName', 'Tamb', 'Factor', 1),...
                'Ah_Ah_', struct('StandardName', 'Capacity', 'Factor', 1),...
                'Exclude', struct('StandardName', '', 'Factor', NaN));

            % Map column names to indices and apply rules
            columnIndices = struct();
            fieldNames = fieldnames(columnRules);
            for j = 1:numel(headerColumns)
                columnName = headerColumns{j};
                if isfield(columnRules, columnName)
                    rule = columnRules.(columnName);
                    if ~isempty(rule.StandardName)
                        columnIndices.(rule.StandardName) = struct('Index', j, 'Factor', rule.Factor);
                    end
                % else
                %     % Default behavior: keep original name
                %     columnIndices.(columnName) = struct('Index', j, 'Factor', 1);
                end
            end

            % Parse data and populate StepResults (example logic)
            currentLineValue = '';
            stepResult = [];
            stepData = struct(); % Initialize step data structure
            for i = 1:numel(lines) % Iterate through all lines
                line = strtrim(lines{i});
                if isempty(line) || startsWith(line, '~')
                    continue;
                end

                % Split the line into columns
                columns = strsplit(line, ',');

                % Extract the Line column value
                if ~isfield(columnIndices, 'Line')
                    error('The "Line" column is missing in the file header.');
                end
                % i
                % columns

                lineValue = columns{columnIndices.Line.Index};

                % Check if the Line value indicates a new step
                if ~strcmp(lineValue, currentLineValue)
                    % Save the previous stepResult if it exists
                    if ~isempty(stepResult)
                        stepResult.Data = stepData;
                        testResult.StepResults{end+1} = stepResult;
                    end

                    % Start a new step
                    currentLineValue = lineValue;
                    stepMetadata = struct('Line', currentLineValue);

                    % Extract values based on the column indices for metadata
                    for fieldName = fieldnames(columnIndices)'
                        fieldName = fieldName{1};
                        columnInfo = columnIndices.(fieldName);
                        stepMetadata.(fieldName) = str2double(columns{columnInfo.Index}) * columnInfo.Factor;
                    end

                    % Create a new TestResultStep
                    stepResult = TestResultStep(sprintf('Step%s', currentLineValue), []);
                    stepResult.Metadata.Line = str2double(currentLineValue);

                    % Reset step data
                    stepData = struct();
                end

                % Append data points to stepData
                for fieldName = fieldnames(columnIndices)'
                    fieldName = fieldName{1};
                    columnInfo = columnIndices.(fieldName);
                    if columnInfo.Factor ~= NaN % Skip excluded columns
                        if ~isfield(stepData, fieldName)
                            stepData.(fieldName) = [];
                        end
                        stepData.(fieldName)(end+1) = str2double(columns{columnInfo.Index}) * columnInfo.Factor;
                    end
                end
            end

            % Save the last stepResult
            if ~isempty(stepResult)
                stepResult.Data = stepData;
                testResult.StepResults{end+1} = stepResult;
            end
        end
    end
end

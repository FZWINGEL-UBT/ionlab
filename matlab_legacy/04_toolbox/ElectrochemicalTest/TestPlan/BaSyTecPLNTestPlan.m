classdef BaSyTecPLNTestPlan
    methods (Static)
        function testPlan = importFromPLN(filename)
            % Check if the file exists
            if ~isfile(filename)
                error('File not found: %s', filename);
            end

            % Read the PLN file (assuming it's a text file)'
            fileContent = fileread(filename);

            % Parse the file content
            parsedData = BaSyTecPLNTestPlan.parsePLNContent(fileContent);

            % Convert parsed data into a TestPlan object
            testPlan = BaSyTecPLNTestPlan.convertToTestPlan(parsedData);
        end

        function parsedData = parsePLNContent(fileContent)
            % Split the file content into lines
            lines = strsplit(fileContent, '\n');

            % Initialize parsed data structure
            parsedData = struct('Metadata', {}, 'Steps', {});
            parsedData(1).Metadata = {}; % Initialize Metadata field
            parsedData(1).Steps = {};    % Initialize Steps field

            % Separate header and steps
            headerLines = {}; % Lines without step indications
            stepLines = {};   % Lines with step indication

            for i = 1:numel(lines)
                columns = strsplit(lines{i}, ' ');
                % Ensure columns is a cell array with multiple elements
                if numel(columns) >= 2 && iscell(columns)
                    % Check if the line starts with two numbers (e.g., "0 0", "0 1")
                    if ~isempty(regexp(columns{1}, '^\d+$', 'once')) && ~isempty(regexp(columns{2}, '^\d+$', 'once'))
                        stepLines{end+1} = lines{i};
                    else
                        lines{i} = strrep(lines{i},  char(13),'');
                        headerLines{end+1} = lines{i};
                    end
                else
                    lines{i} = strrep(lines{i},  char(13),'');
                    headerLines{end+1} = lines{i};
                end
            end

            % Assign parsed data
            parsedData(1).Metadata = headerLines;
            parsedData(1).Steps = BaSyTecPLNTestPlan.parseSteps(stepLines);
        end

        function steps = parseSteps(stepLines)
            % Initialize steps array
            steps = {};

            for i = 1:numel(stepLines)
                % Split line into columns
               stepLines{i} = regexprep(stepLines{i},'Goto ','Goto');
               columns = strsplit(stepLines{i}, ' ');

                % Replace arrow character with a space in columns{3}
                columns{3} = strrep(columns{3},  char(13),'');

                if ~str2double(columns{2})==0
                % Create a step structure
                if numel(steps) < str2double(columns{2}) || ~isstruct(steps{str2double(columns{2})})
                    steps{str2double(columns{2})} = struct();
                end
                fieldName = Name{str2double(columns{1})+1};
                if ~isfield(steps{str2double(columns{2})}, fieldName)
                    steps{str2double(columns{2})}.(fieldName) = []; % Initialize field
                end
                if ~isnan(str2double(columns{3}))
                steps{str2double(columns{2})}.(fieldName) = str2double(columns{3});
                else
                steps{str2double(columns{2})}.(fieldName) = columns{3};
                end
                % Add step to steps array
                else 
                    if str2double(columns{1})==0
                    Name{str2double(columns{1})+1}='index';
                    else
                        Name{str2double(columns{1})+1}=columns{3};
                    end
                
                end
            end
        end

        function testPlan = convertToTestPlan(parsedData)
            % Extract metadata
            numberOfVariables=str2double(parsedData.Metadata{2});
            Variables=struct();
            for i=1:numberOfVariables
                parsedData.Metadata{2+i}=strrep(parsedData.Metadata{2+i},'[','_')
                parsedData.Metadata{2+i}=strrep(parsedData.Metadata{2+i},']','_')
                parsedData.Metadata{2+i}=strrep(parsedData.Metadata{2+i},'-','')
                parsedData.Metadata{2+i}=strrep(parsedData.Metadata{2+i},'.','dot')
                Variables.(parsedData.Metadata{2+i})=[];
            end
       
            % Convert steps to TestStep objects
            steps = {};
            variableList = {};
            LineOffset = 0; % Initialize LineOffset
            [steps, iEnd,~,variableList,LineOffset] =  BaSyTecPLNTestPlan.parseStepsRecursive(parsedData,1,variableList,LineOffset);

            % Add all CorrectedVariables from variableList to Variables
            for vIdx = 1:numel(variableList)
                correctedVariableName = variableList{vIdx}.CorrectedVariableName;
                Variables.(correctedVariableName) = [];
            end

            % Create TestPlan object
            variables = Variables; % Pass the parsed variables to the TestPlan
            steps = steps; % Pass the parsed steps

            testPlan = TestPlan('Name', 'example', 'Description', '', 'Steps', steps, 'Variables', variables);
        end
        function steps = parseStepContent(stepData)
            steps = BaSyTecPLNTestPlan.parseStepsRecursive(stepData); % Start parsing from the first line
        end
        function [steps, nextIndex,nLoops,variableList,LineOffset] = parseStepsRecursive(parsedData, startIndex,variableList,LineOffset)
            steps = {}; % Initialize the list of steps
            i = startIndex; % Start parsing from the given index
            nLoops=1;
            loopStack = {}; % Stack to track nested loops

            while i <= length(parsedData.Steps)
                stepData = parsedData.Steps{i};
                switch lower(stepData.Command)
                    case 'cycle-start'
                        % Create a LoopStep and push it onto the stack
                        loopStep = LoopStep('Name', 'Cycle Loop');
                        loopStack{end+1} = loopStep; % Push the loop onto the stack

                        % Recursively parse child steps until 'cycle-end'
                        [childSteps, nextIndex,n_Loops,variableList,LineOffset] = BaSyTecPLNTestPlan.parseStepsRecursive(parsedData, i + 1,variableList,LineOffset);
                        loopStep.Steps = childSteps; % Assign child steps to the loop
                        loopStep.NumCycles=n_Loops;
                        % Add the LoopStep to the steps list
                        steps{end+1} = loopStep;
                        steps{end}.Metadata.Line = i; % Assign the line number to the step
                        i = nextIndex; % Continue parsing after the loop

                    case 'cycle-end'
                        % Pop the last loop from the stack and assign its count
                        countMatch = regexp(stepData.Parameter, 'Count=(\d+)', 'tokens');
                        count=str2double(countMatch{1});
                        nLoops =count;

                        nextIndex = i + 1; % Assign the next index after cycle-end
                        return; % Stop parsing and return the steps

                    otherwise
                        % Parse regular steps (e.g., CCStep, PauseStep)
                        %i
                        [parsedStep,variableList,LineOffset] = BaSyTecPLNTestPlan.parseStep(stepData,variableList,LineOffset);
                        if ~isempty(parsedStep)
                            steps{end+1} = parsedStep;
                            if isa(parsedStep, 'EISStep')
                                steps{end}.Metadata.Line = i+LineOffset-2; % Assign the line number to the step
                            else
                                steps{end}.Metadata.Line = i+LineOffset; % Assign the line number to the step
                            end
                            
                        end
                        i = i + 1;
                end
            end

            nextIndex = i; % Assign the next index after parsing all steps
        end
        function [parsedStep,variableList,LineOffset]=parseStep(stepData,variableList,LineOffset)

            [terminationEquations,variableList] = BaSyTecPLNTestPlan.parseEquationsFromStatement(stepData.Termination,variableList);
            [parameterEquations,variableList] = BaSyTecPLNTestPlan.parseEquationsFromStatement(stepData.Parameter,variableList);
            [regestrationEquations,variableList] = BaSyTecPLNTestPlan.parseEquationsFromStatement(stepData.Registration,variableList);
            
            stepType = BaSyTecPLNTestPlan.getStepType(stepData.Command,stepData.Parameter);

            % Create the step object based on the command
            switch stepType
                case 'CCStep'
                    parsedStep = BaSyTecPLNTestPlan.generateCCStep(stepData, terminationEquations, regestrationEquations, parameterEquations);
                case 'CVStep'
                    parsedStep = BaSyTecPLNTestPlan.generateCVStep(stepData, terminationEquations, regestrationEquations, parameterEquations);
                case 'PauseStep'
                    parsedStep = BaSyTecPLNTestPlan.generatePauseStep(stepData, terminationEquations, regestrationEquations, parameterEquations);
                case 'SetTemperatureStep'
                    parsedStep = BaSyTecPLNTestPlan.generateSetTemperatureStep(stepData, terminationEquations, regestrationEquations, parameterEquations);
                case 'CalculationStep'
                    parsedStep = BaSyTecPLNTestPlan.generateCalculationStep(stepData, terminationEquations, regestrationEquations, parameterEquations);
                case 'EIS'
                    parsedStep = BaSyTecPLNTestPlan.generateEISStep(stepData, terminationEquations, regestrationEquations, parameterEquations);
                    LineOffset = LineOffset + 27; % Increment LineOffset for EIS step
                otherwise
                    parsedStep =[];
            end

        end
        function endCriteria = parseTermination(termination)
            % Initialize default endCriteria
            endCriteria = {}; % Default to empty criteria


            % Extract I-based termination (e.g., 'I<...')
            Imatch = regexp(termination, 'I([<>])(.+)', 'tokens');
            if ~isempty(Imatch)
                direction = Imatch{1}{1}; % Extract '<' or '>'
                equationText = Imatch{1}{2}; % Extract equation text

                % Use parseEquation to interpret the termination as an equation
                currentLimit = BaSyTecPLNTestPlan.parseEquation(equationText);

                % Determine direction ('above' or 'below')
                if strcmp(direction, '>')
                    endCriteria = {CurrentEndCriterion(currentLimit, 'Above')};
                elseif strcmp(direction, '<')
                    endCriteria = {CurrentEndCriterion(currentLimit, 'Below')};
                end
                return; % Exit early if current-based criterion is found
            end

            % Extract time-based termination (e.g., 't>30s')
            timeMatch = regexp(termination, 't>(\d+)s', 'tokens');
            if ~isempty(timeMatch)
                timeLimit = str2double(timeMatch{1}{1});
                endCriteria = {TimeEndCriterion(timeLimit)}; % Create time-based end criterion
                return; % Exit early if time-based criterion is found
            end

            % Extract voltage-based termination (e.g., 'U<3.5V', 'U>1UBatCh', 'U<1UBatDch')
            voltageMatch = regexp(termination, 'U([<>])(\d+\.\d+|1UBatCh|1UBatDch)', 'tokens');
            if ~isempty(voltageMatch)
                direction = voltageMatch{1}{1}; % Extract '<' or '>'
                voltageValue = voltageMatch{1}{2}; % Extract voltage value or special case

                % Handle special cases for '1UBatCh' and '1UBatDch'
                if strcmp(voltageValue, '1UBatCh')
                    voltageLimit = 'useAdaptorUpper';
                elseif strcmp(voltageValue, '1UBatDch')
                    voltageLimit = 'useAdaptorLower';
                else
                    voltageLimit = str2double(voltageValue); % Convert numeric voltage value
                end

                % Determine direction ('above' or 'below')
                if strcmp(direction, '>')
                    endCriteria = {VoltageEndCriterion(voltageLimit, 'Above')};
                elseif strcmp(direction, '<')
                    endCriteria = {VoltageEndCriterion(voltageLimit, 'Below')};
                end
            end
        end
        function logConfig = parseRegistration(registration)
            % Initialize default logConfig
            logConfig = FixedStepNumberLogger(100); % Default logger

            % Extract time interval (e.g., 't=100s')
            timeMatch = regexp(registration, 't=(\d+)s', 'tokens');
            if ~isempty(timeMatch)
                timeInterval = str2double(timeMatch{1}{1});
                logConfig = TimeBasedLogger(timeInterval); % Prioritize time-based logger
                return; % Exit early if time-based logger is found
            end

            % Extract voltage change (e.g., 'U=10mV')
            voltageMatch = regexp(registration, 'U=(\d+)mV', 'tokens');
            if ~isempty(voltageMatch)
                voltageChange = str2double(voltageMatch{1}{1}) / 1000; % Convert mV to V
                logConfig = VoltageChangeLogger(voltageChange); % Use voltage-based logger if no time-based logger
            end
        end
        function [equationStructs,variableList] = parseEquationsFromStatement(statementText,variableList)
            % Define predefined keywords mapping to adaptor parameters
            predefinedKeywords = struct('CA', 'adaptor.Qref', 'UBatCh', 'adaptor.UpperVoltageCutoff', 'UBatDch', 'adaptor.LowerVoltageCutoff', 'UBatMax', 'adaptor.UpperVoltageCutoff_Safety', 'UBatMin', 'adaptor.LowerVoltageCutoff_Safety', 'IBatMax', 'adaptor.UpperCurrentCutoff_Safety', 'IBatMin', 'adaptor.LowerCurrentCutoff_Safety');

            % Define predefined units
            predefinedUnits = {'s', 'mV', '°C', 'A', 'V','h','min'};

            % Initialize the output cell array for rows
            equationStructs = {};

            % Split the statement text into rows using þý as the separator
            rows = strsplit(statementText, 'þý');

            for rowIdx = 1:numel(rows)
                % Initialize the equations cell array for the current row
                equationsCell = {};

                % Split each row into columns using & as the separator
                columns = strsplit(rows{rowIdx}, '&');

                for colIdx = 1:numel(columns)
                    % Extract the variable, operation, and equation from each column
                    columnText = strtrim(columns{colIdx});
                    % Adjusted regex to ensure predefined keywords and units are captured
                    match = regexp(columnText, '^(.*)([=<>])(.*)$', 'tokens');

                    if ~isempty(match)
                        variable = match{1}{1}; % Extract the variable
                        operation = match{1}{2}; % Extract the operation
                        equationText = match{1}{3}; % Extract the equation

                        % Special case: Detect structure with brackets [] and prefix As_C or As_D
                        if (contains(equationText, 'As_C') || contains(equationText, 'As_D')) && contains(equationText, '[') && contains(equationText, ']')
                            % Extract the variables inside brackets
                            bracketMatches = regexp(equationText, 'As_[CD]\[(\w+)\]', 'tokens');
                            numberToWord = {'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'}; % Define a list to translate numbers 0-9 to words

                            % Replace numeric digits in bracketMatches by words
                            for bmIdx = 1:numel(bracketMatches)
                                varName = bracketMatches{bmIdx}{1};
                                for digit = 0:9
                                    varName = strrep(varName, num2str(digit), numberToWord{digit+1});
                                end
                                bracketMatches{bmIdx}{1} = varName;
                            end

                            correctedVariableName = variable;
                            for digit = 0:9
                                correctedVariableName = strrep(correctedVariableName, num2str(digit), numberToWord{digit+1});
                            end

                            if ~isempty(bracketMatches)
                                if contains(equationText, 'As_C')
                                    % Build the logic to sum StepCapacity of referenced variables for As_C
                                    sumLogic = strjoin(cellfun(@(var) ['variables.As_step.' var ], [bracketMatches{:}], 'UniformOutput', false), ' + ');
                                elseif contains(equationText, 'As_D')
                                    % Build the logic to sum StepCapacity of referenced variables for As_D with sign change
                                    sumLogic = strjoin(cellfun(@(var) ['-variables.As_step.' var ], [bracketMatches{:}], 'UniformOutput', false), ' + ');
                                end
                                equationText = sumLogic; % Replace equationText with the sum logic
                            end
                        end

                        % If variable is not part of VariableName, add it to variableList
                        % Check if the variable is already in variableList
                        isVariableName = false;
                        for vIdx = 1:numel(variableList)
                            if isfield(variableList{vIdx}, 'VariableName') && strcmp(variableList{vIdx}.VariableName, variable)
                                isVariableName = true;
                                variable = variableList{vIdx}.CorrectedVariableName;
                                break;
                            end
                        end
                        if ~isVariableName
                            % Replace numeric expressions with descriptive text
                            numberToWord = {'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'}; % Define a list to translate numbers 0-9 to words
                            correctedVariableName = variable;
                            for digit = 0:9
                                correctedVariableName = strrep(correctedVariableName, num2str(digit), numberToWord{digit+1});
                            end
                            correctedVariableName = strrep(correctedVariableName, '.', 'Dot'); % Replace dot with 'Dot'
                            correctedVariableName = strrep(correctedVariableName, '-', 'Dash'); % Replace dot with 'Dot'
                            variableList{end+1} = struct('VariableName', variable, 'CorrectedVariableName', correctedVariableName);
                            variable = correctedVariableName; % Use corrected name
                        end

                        % Remove predefined units only if they directly follow a number
                        for unitIdx = 1:numel(predefinedUnits)
                            unit = predefinedUnits{unitIdx};
                            if strcmp(unit, 'h')
                                % Replace e.g. 2h with 2*3600
                                equationText = regexprep(equationText, '(\d+\.?\d*)h', '$1*3600');
                            elseif strcmp(unit, 'min')
                                equationText = regexprep(equationText, '(\d+\.?\d*)min', '$1*60');
                            else
                                equationText = regexprep(equationText, ['(\d+\.?\d*)' unit], '$1');
                            end
                        end

                        % Replace predefined keywords with adaptor references
                        keywordFields = fieldnames(predefinedKeywords);
                        for i = 1:numel(keywordFields)
                            keyword = keywordFields{i};
                            equationText = strrep(equationText, keyword, predefinedKeywords.(keyword));
                        end

                        % Replace VariableNames from variableList with their CorrectedVariableName
                        for vIdx = 1:numel(variableList)
                            origVar = variableList{vIdx}.VariableName;
                            corrVar = variableList{vIdx}.CorrectedVariableName;
                            % Use word boundaries to avoid partial replacements
                            equationText = regexprep(equationText, ['\<' origVar '\>'], ['variables.' corrVar]);
                        end
                        % Handle number directly followed by a variable (e.g., 0.1CA -> 0.1*CA)
                        % Only insert * between a number and a variable/keyword if there is no * or / or . before the variable
                        % This avoids splitting numbers like 0.01CA into 0*.01*CA
                        equationText = regexprep(equationText, '(?<![\d\.])(\d+\.?\d*)([a-zA-Z_][a-zA-Z0-9_\.]*)', '$1*$2');


                        % Create the function handle
                        funcHandle = eval(['@(adaptor, variables) ' equationText]);

                        % Add the equation struct to the equations cell array
                        equationsCell{end+1} = struct('Variable', variable, 'Operation', operation, 'EquationHandle', funcHandle);
                    end
                end

                % Add the row struct to the output cell array
                equationStructs{end+1} = struct('Equation', equationsCell);
            end
        end
        function stepType = getStepType(command, parameter)
            % Define logic to determine step type based on command and parameter text
            if strcmpi(command, 'charge') || strcmpi(command, 'discharge')
                if contains(parameter, 'U=')
                    stepType = 'CVStep';
                else
                    stepType = 'CCStep';
                end
            elseif strcmpi(command, 'pause')
                stepType = 'PauseStep';
            elseif strcmpi(command, 'set-temp')
                stepType = 'SetTemperatureStep';
            elseif strcmpi(command, 'calconce')
                stepType = 'CalculationStep';
            elseif strcmpi(command, '@EIS_PAD4')
                stepType ='EIS';
            else
                stepType = 'UnknownStep';
            end
        end
        function parsedStep = generateCCStep(stepData, terminationEquations, registrationEquations, parameterEquations)
            % Parse registration for logConfig
            logConfig = [];
            for i = 1:numel(registrationEquations)
                if isempty(registrationEquations)
                    break;
                else
                    theEquationRows = registrationEquations{i}.Equation;
                    for j = 1:numel(theEquationRows)
                        if strcmp(theEquationRows(j).Variable, 't')
                            logConfig = TimeBasedLogger(theEquationRows(j).EquationHandle);
                            break;
                        end
                    end
                end
            end

            if isempty(logConfig)
                for i = 1:numel(registrationEquations)
                    theEquationRows = registrationEquations{i}.Equation;
                    for j = 1:numel(theEquationRows)
                        if strcmp(theEquationRows(j).Variable, 'U')
                            logConfig = VoltageChangeLogger(theEquationRows(j).EquationHandle);
                            break;
                        end
                    end
                end
            end

            if isempty(logConfig)
                logConfig = FixedStepNumberLogger(100);
            end


            actions = BaSyTecPLNTestPlan.parseActions(stepData.Action);

            % Parse termination for endCriteria
            endCriteria = {};
            for i = 1:numel(terminationEquations)
                theEquationRows = terminationEquations{i}.Equation;
                if ~isempty(theEquationRows)
                    firstRow = theEquationRows(1); % Implement the first criterion of each row
                    if strcmp(firstRow.Variable, 'U')
                        operation = firstRow.Operation;
                        direction = 'Below';
                        if strcmp(operation, '>')
                            direction = 'Above';
                        end
                        if ~isempty(actions)
                            endCriteria{end+1} = VoltageEndCriterion(firstRow.EquationHandle, direction, actions(i).Action);
                        else
                            endCriteria{end+1} = VoltageEndCriterion(firstRow.EquationHandle, direction);
                        end
                    elseif strcmp(firstRow.Variable, 't')
                        if ~isempty(actions)
                            endCriteria{end+1} = TimeEndCriterion(firstRow.EquationHandle, actions(i).Action);
                        else
                            endCriteria{end+1} = TimeEndCriterion(firstRow.EquationHandle);
                        end
                    elseif strcmp(firstRow.Variable, 'Ah') % Detect 'Ah' for CapacityEndCriterion
                        operation = firstRow.Operation;
                        direction = 'Below';
                        if strcmp(operation, '>')
                            direction = 'Above';
                        end
                        if ~isempty(actions)
                            endCriteria{end+1} = CapacityEndCriterion(firstRow.EquationHandle,direction, actions(i).Action);
                        else
                            endCriteria{end+1} = CapacityEndCriterion(firstRow.EquationHandle,direction);
                        end
                    end
                end
            end

            % Parse parameterEquations for current equation
            currentEquation = [];
            for i = 1:numel(parameterEquations)
                theEquationRows = parameterEquations{i}.Equation;
                for j = 1:numel(theEquationRows)
                    if strcmp(theEquationRows(j).Variable, 'I')
                        currentEquation = theEquationRows(j).EquationHandle;
                        break;
                    end
                end
            end

            if isempty(currentEquation)
                error('Current equation not found in parameterEquations');
            end

            % Create CCStep
            parsedStep = CCStep('Name', stepData.Command, 'Current', currentEquation, 'Direction', stepData.Command, 'LogConfig', logConfig, 'EndCriteria', endCriteria);

            % Add TickLabel if stepData.Label has a string
            if isfield(stepData, 'Label') && ischar(stepData.Label) && ~isempty(stepData.Label)
                label = stepData.Label;
                numberToWord = {'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'};
                for digit = 0:9
                    label = regexprep(label, num2str(digit), numberToWord{digit+1});
                end
                parsedStep.TickLabel = label;
            end
        end

        function parsedStep = generateCVStep(stepData, terminationEquations, registrationEquations, parameterEquations)
            % Parse registration for logConfig
            logConfig = [];
            for i = 1:numel(registrationEquations)
            theEquationRows = registrationEquations{i}.Equation;
            for j = 1:numel(theEquationRows)
                if strcmp(theEquationRows(j).Variable, 't')
                logConfig = TimeBasedLogger(theEquationRows(j).EquationHandle);
                break;
                end
            end
            end

            if isempty(logConfig)
            for i = 1:numel(registrationEquations)
                theEquationRows = registrationEquations{i}.Equation;
                for j = 1:numel(theEquationRows)
                    if strcmp(theEquationRows(j).Variable, 'U')
                        logConfig = VoltageChangeLogger(theEquationRows(j).EquationHandle);
                        break;
                    end
                end
            end
            end

            if isempty(logConfig)
            logConfig = FixedStepNumberLogger(100);
            end

            actions = BaSyTecPLNTestPlan.parseActions(stepData.Action);

            % Parse termination for endCriteria
            endCriteria = {};
            for i = 1:numel(terminationEquations)
                theEquationRows = terminationEquations{i}.Equation;
                if ~isempty(theEquationRows)
                    if strcmp(stepData.Command,'Discharge')
                     theEquationRows(1).EquationHandle=@(adaptor,variables)-abs(theEquationRows(1).EquationHandle(adaptor,variables)); 
                    else
                        theEquationRows(1).EquationHandle=@(adaptor,variables)abs(theEquationRows(1).EquationHandle(adaptor,variables)); 
                    end
                    firstRow = theEquationRows(1); % Implement the first criterion of each row
                    if strcmp(firstRow.Variable, 'I')
                        operation = firstRow.Operation;
                        direction = 'Below';
                        if strcmp(operation, '>')
                            direction = 'Above';
                        end
                        if ~isempty(actions)
                            endCriteria{end+1} = CurrentEndCriterion(firstRow.EquationHandle, direction,actions(i).Action);
                        else
                            endCriteria{end+1} = CurrentEndCriterion(firstRow.EquationHandle, direction);
                        end
                    elseif strcmp(firstRow.Variable, 't')
                        
                        if ~isempty(actions)
                        endCriteria{end+1} = TimeEndCriterion(firstRow.EquationHandle,actions(i).Action);
                        else
                         endCriteria{end+1} = TimeEndCriterion(firstRow.EquationHandle);
                        end
                    end
                end
            end


            % Parse parameterEquations for voltage equation
            voltageEquation = [];
            for i = 1:numel(parameterEquations)
            theEquationRows = parameterEquations{i}.Equation;
            for j = 1:numel(theEquationRows)
                if strcmp(theEquationRows(j).Variable, 'U')
                voltageEquation = theEquationRows(j).EquationHandle;
                break;
                end
            end
            end

            if isempty(voltageEquation)
            error('Voltage equation not found in parameterEquations');
            end

            % Create CVStep
            parsedStep = CVStep('Name', stepData.Command, 'Voltage', voltageEquation, 'LogConfig', logConfig, 'EndCriteria', endCriteria);

            % Add TickLabel if stepData.Label has a string, replacing numbers with words
            if isfield(stepData, 'Label') && ischar(stepData.Label) && ~isempty(stepData.Label)
                label = stepData.Label;
                numberToWord = {'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'};
                for digit = 0:9
                    label = regexprep(label, num2str(digit), numberToWord{digit+1});
                end
                parsedStep.TickLabel = label;
            end
        end

        function parsedStep = generateEISStep(stepData, terminationEquations, registrationEquations, parameterEquations)
            % Parse registration for logConfig
      
            %actions = BaSyTecPLNTestPlan.parseActions(stepData.Action);



            % Parse parameterEquations for voltage equation
            % EISEquation = [];
            % for i = 1:numel(parameterEquations)
            % theEquationRows = parameterEquations{i}.Equation;
            % for j = 1:numel(theEquationRows)
            %     if strcmp(theEquationRows(j).Variable, 'U')
            %     EISEquation = theEquationRows(j).EquationHandle;
            %     break;
            %     end
            % end
            % end

            % Create CVStep
            parsedStep = EISStep('Name', stepData.Command);

            % Add TickLabel if stepData.Label has a string, replacing numbers with words
            if isfield(stepData, 'Label') && ischar(stepData.Label) && ~isempty(stepData.Label)
                label = stepData.Label;
                numberToWord = {'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'};
                for digit = 0:9
                    label = regexprep(label, num2str(digit), numberToWord{digit+1});
                end
                parsedStep.TickLabel = label;
            end
        end

        function parsedStep = generatePauseStep(stepData, terminationEquations, registrationEquations, parameterEquations)
            % Look for the variable 't' in registrationEquations
            logConfig = [];
            for i = 1:numel(registrationEquations)
                if ~isempty(registrationEquations{1,1})
                    theEquationRows = registrationEquations{i}.Equation;
                    for j = 1:numel(theEquationRows)
                        if strcmp(theEquationRows(j).Variable, 't')
                            logConfig = TimeBasedLogger(theEquationRows(j).EquationHandle);
                            break;
                        end
                    end
                else 
                    break;
                end
            end

            % If no time-based logger found, look for 'U' in registrationEquations
            if isempty(logConfig)
                for i = 1:numel(registrationEquations)
                    if ~isempty(registrationEquations{1,1})
                        theEquationRows = registrationEquations{i}.Equation;
                        for j = 1:numel(theEquationRows)
                            if strcmp(theEquationRows(j).Variable, 'U')
                                logConfig = VoltageChangeLogger(theEquationRows(j).EquationHandle);
                                break;
                            end
                        end
                    else 
                        break;
                    end
                end
            end

            % If registrationEquations is empty, default to FixedStepNumberLogger with 100 steps
            if isempty(logConfig)
                logConfig = FixedStepNumberLogger(100);
            end

            % Look for the variable 't' in terminationEquations
            endCriteriaEquation = [];
            for i = 1:numel(terminationEquations)
                theEquationRows = terminationEquations{i}.Equation;
                for j = 1:numel(theEquationRows)
                    if strcmp(theEquationRows(j).Variable, 't')
                        endCriteriaEquation = @(adaptor, variables) theEquationRows(j).EquationHandle(adaptor, variables);
                        break;
                    end
                end
            end

            endCriteria = {TimeEndCriterion(endCriteriaEquation)};

            parsedStep = PauseStep('Name', stepData.Command, 'LogConfig', logConfig, 'EndCriteria', endCriteria);

                        % Add TickLabel if stepData.Label has a string
            if isfield(stepData, 'Label') && ischar(stepData.Label) && ~isempty(stepData.Label)
                label = stepData.Label;
                numberToWord = {'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'};
                for digit = 0:9
                    label = regexprep(label, num2str(digit), numberToWord{digit+1});
                end
                parsedStep.TickLabel = label;
            end
        end

        function parsedStep = generateSetTemperatureStep(stepData, terminationEquations, registrationEquations, parameterEquations)
            % Look for the variable 'T' in parameterEquations
            tempEquation = [];
            for i = 1:numel(parameterEquations)
                theEquationrows = parameterEquations{i}.Equation;
                for j=1:numel(theEquationrows)
                    if strcmp(theEquationrows(j).Variable, 'T')
                        tempEquation = @(adaptor, variables) theEquationrows(j).EquationHandle(adaptor, variables) + 273.15;
                        break;
                    end
                end
            end

            if isempty(tempEquation)
                error('Temperature equation not found in parameterEquations');
            end

            parsedStep = CalculationStep('Name', stepData.Command, 'VariableName', 'T_amb', 'Calculation', tempEquation);
        end

        function parsedStep = generateCalculationStep(stepData, terminationEquations, registrationEquations, parameterEquations)
            % Look for the variable in parameterEquations
            calculationEquation = [];
            variableName = '';
            for i = 1:numel(parameterEquations)
                theEquationrows = parameterEquations{i}.Equation;
                for j = 1:numel(theEquationrows)
                    if isfield(theEquationrows(j), 'Variable') && isfield(theEquationrows(j), 'EquationHandle')
                        variableName = theEquationrows(j).Variable;
                        calculationEquation = @(adaptor, variables) theEquationrows(j).EquationHandle(adaptor, variables);
                        break;
                    end
                end
                if ~isempty(calculationEquation)
                    break;
                end
            end

            if isempty(calculationEquation)
                error('Calculation equation not found in parameterEquations');
            end

            % Create CalculationStep
            parsedStep = CalculationStep('Name', stepData.Command, 'VariableName', variableName, 'Calculation', calculationEquation);
        end
        function actionsStruct = parseActions(actionString)
            % Split the action string into individual actions using 'þý' as the separator
            if isempty(actionString)
                actionsStruct=[];
            else
            actions = strsplit(actionString, 'þý','CollapseDelimiters',false);

            % Initialize the actions struct
            actionsStruct = struct();

            % Iterate over the actions and populate the struct
            for i = 1:numel(actions)
                action = strtrim(actions{i}); % Remove leading/trailing whitespace

                if strcmpi(action, 'Next') || strcmpi(action,'')
                    actionsStruct(i).Action = 'NEXT'; % Default action
                elseif startsWith(action, 'Goto')
                    target = strtrim(strrep(action, 'Goto', '')); % Extract target after 'Goto '
                    actionsStruct(i).Action = target; % Set action to target
                else
                    error('Unknown action format: %s', action);
                end
            end
            end
        end
    end
end

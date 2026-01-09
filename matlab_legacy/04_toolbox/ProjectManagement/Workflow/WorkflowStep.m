classdef WorkflowStep < handle
    properties
        Name % Name of the workflow step
        WorkflowStepTypeName % Name of the step type
        Properties % Properties associated with the step
        Status % Status of the step ('pending', 'completed', 'needs_repeat')
        LastExecuted % Timestamp of the last execution
        Result % Result of the step, e.g., a figure or other output
        InputFiles % Struct array to store input file metadata
        OutputFiles % Struct array to store output file metadata
    end

    methods
        % Constructor
        function obj = WorkflowStep(name, stepTypeName)
            obj.Name = name;
            obj.WorkflowStepTypeName = stepTypeName; % Store the step type name
            obj.Properties = struct(); % Initialize properties dynamically
            obj.Status = 'pending';
            obj.LastExecuted = []; % Not executed yet
            obj.Result = struct('Hallo',{}); % Initialize Result as empty
            obj.InputFiles = struct('Filename', {}, 'FolderPath', {}, 'Type', {}); % Initialize InputFiles
            obj.OutputFiles = struct('Filename', {}, 'FolderPath', {}, 'Type', {}); % Initialize OutputFiles
        end

        % Fetch required properties from the step type class
        function requiredProperties = getRequiredProperties(obj)
            stepTypeClass = str2func(obj.WorkflowStepTypeName); % Get the class name dynamically
            requiredProperties = stepTypeClass.getRequiredProperties(); % Call static method
        end

        % Fetch feasible file types from the step type class
        function feasibleFileTypes = getFeasibleFileTypes(obj)
            stepTypeClass = eval(obj.WorkflowStepTypeName); % Initialize the class dynamically
            feasibleFileTypes = stepTypeClass.getFeasibleFileTypes(); % Call static method
        end

        % Execute the step using the step type class
        function execute(obj, project)
            if exist(obj.WorkflowStepTypeName, 'class')
                stepTypeClass = eval(obj.WorkflowStepTypeName); % Initialize the class dynamically
                stepTypeClass.execute(obj, project); % Call static method
                obj.Status = 'completed';
                obj.LastExecuted = datetime('now');
            else
                error('Step type class "%s" does not exist.', obj.WorkflowStepTypeName);
            end
        end

        % Update properties
        function updateProperties(obj, propertyName, propertyValue)
            if isprop(obj, propertyName)
                obj.(propertyName) = propertyValue;
                obj.Status = 'needs_repeat'; % Mark for repeat if a property is updated
            else
                error('Property "%s" does not exist in the step.', propertyName);
            end
        end

        % Add an input file
        function addInputFile(obj, type, path)
            if isfile(path)
                [folderPath, filename, ext] = fileparts(path); % Extract folder path, filename, and extension
                idx = find(strcmp({obj.InputFiles.Type}, type), 1);
                if isempty(idx)
                    obj.InputFiles(end+1) = struct('Filename', [filename, ext], 'FolderPath', folderPath, 'Type', type);
                else
                    obj.InputFiles(idx).Filename{end+1} = [filename, ext];
                    obj.InputFiles(idx).FolderPath{end+1} = folderPath;
                end
            else
                error('File "%s" does not exist.', path);
            end
        end

        % Add an output file
        function addOutputFile(obj, type, path)
            idx = find(strcmp({obj.OutputFiles.Type}, type), 1);
            if isempty(idx)
                obj.OutputFiles(end+1) = struct('Type', type, 'Paths', {path});
            else
                obj.OutputFiles(idx).Paths{end+1} = path;
            end
        end

        % Delete an input file
        function deleteInputFile(obj, type, filename)
            idx = find(strcmp({obj.InputFiles.Type}, type), 1);
            if isempty(idx)
                error('No input files of type "%s" found.', type);
            end

            % Find the file by filename
            fileIdx = find(strcmp({obj.InputFiles(idx).Filename}, filename), 1);
            if isempty(fileIdx)
                error('File "%s" not found in input files of type "%s".', filename, type);
            end

            % Remove the file from the list
            obj.InputFiles(idx).Filename(fileIdx) = [];
            obj.InputFiles(idx).FolderPath(fileIdx) = [];

            % If no files remain for this type, remove the type entry
            if isempty(obj.InputFiles(idx).Filename)
                obj.InputFiles(idx) = [];
            end
        end
    end
end

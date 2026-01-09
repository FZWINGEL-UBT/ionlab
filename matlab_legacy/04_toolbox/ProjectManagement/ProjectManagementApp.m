classdef ProjectManagementApp < handle
    properties
        UIFigure % Main GUI figure
        Project % Instance of Project
        ProjectLabel % Label to display the current project name
        WorkflowTable % Table to display the workflow and group structure
        ExecuteStepButton % Button to execute the selected step
        EditStepButton % Button to edit the selected step's properties
        ShowResultButton % Button to show the result of the selected step
        ManageFilesButton % Button to manage input/output files of the selected step
        ModelsTable % Table to display the models of the project
        WorkflowStepRegistry % Instance of WorkflowStepRegistry
        ResourceRegistry % Instance of ResourceRegistry
    end

    methods
        % Constructor
        function app = ProjectManagementApp()
            app.createUI();
            app.loadWorkflowStepRegistry(); % Ensure the registry is loaded during initialization
            app.loadResourceRegistry(); % Ensure the resource registry is loaded
        end

        % Create the GUI
        function createUI(app)
            % Main figure
            app.UIFigure = uifigure('Name', 'Project Management', 'Position', [100, 100, 800, 600]);

            % Create menu bar
            menuBar = uimenu(app.UIFigure, 'Text', 'File');

            % Add menu items
            uimenu(menuBar, 'Text', 'New Project', 'MenuSelectedFcn', @(src, event) app.createNewProject());
            uimenu(menuBar, 'Text', 'Load Project', 'MenuSelectedFcn', @(src, event) app.loadProject());
            uimenu(menuBar, 'Text', 'Save Project', 'MenuSelectedFcn', @(src, event) app.saveProject());

            % Add a label to display the current project name
            app.ProjectLabel = uilabel(app.UIFigure, ...
                'Text', 'No project open', ...
                'Position', [20, 560, 760, 30], ...
                'HorizontalAlignment', 'center', ...
                'FontSize', 14);

            % Add a label for the workflow section
            uilabel(app.UIFigure, 'Text', 'Workflow', ...
                'Position', [20, 520, 360, 30], 'FontSize', 12);

            % Add a table to display the workflow steps
            app.WorkflowTable = uitable(app.UIFigure, ...
                'Position', [20, 220, 360, 300], ...
                'ColumnName', {'Step Name', 'Status', 'Last Executed'}, ...
                'ColumnEditable', [false, false, false]);

            % Add buttons for workflow management
            uibutton(app.UIFigure, 'Text', 'Add Workflow Step', ...
                'Position', [20, 180, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.addWorkflowStep());

            uibutton(app.UIFigure, 'Text', 'Move Step Up', ...
                'Position', [150, 180, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.moveStep('up'));

            uibutton(app.UIFigure, 'Text', 'Move Step Down', ...
                'Position', [280, 180, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.moveStep('down'));

            uibutton(app.UIFigure, 'Text', 'Delete Step', ...
                'Position', [20, 140, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.deleteStep());

            % Add buttons for step modification and execution
            uibutton(app.UIFigure, 'Text', 'Edit Step', ...
                'Position', [150, 140, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.editSelectedStep());

            uibutton(app.UIFigure, 'Text', 'Execute Step', ...
                'Position', [280, 140, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.executeSelectedStep());

            uibutton(app.UIFigure, 'Text', 'Execute All Steps', ...
                'Position', [20, 100, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.executeAllSteps());

            uibutton(app.UIFigure, 'Text', 'Show Result', ...
                'Position', [150, 100, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.showStepResult());

            % Add a label for the resources section
            uilabel(app.UIFigure, 'Text', 'Resources', ...
                'Position', [420, 520, 360, 30], 'FontSize', 12);

            % Add a table to display the models and other resources
            app.ModelsTable = uitable(app.UIFigure, ...
                'Position', [420, 220, 360, 300], ...
                'ColumnName', {'Name', 'Type'}, ...
                'ColumnEditable', [false, false]);

            % Add buttons for resource management
            uibutton(app.UIFigure, 'Text', 'Add Resource', ...
                'Position', [420, 180, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.addResource());

            uibutton(app.UIFigure, 'Text', 'Delete Resource', ...
                'Position', [550, 180, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.deleteResource());

            % Add a button to show available workflow steps
            uibutton(app.UIFigure, 'Text', 'Show Workflow Steps', ...
                'Position', [420, 140, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.showAvailableWorkflowSteps());

            % Add a single button to manage files
            uibutton(app.UIFigure, 'Text', 'Manage Files', ...
                'Position', [20, 100, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.manageFiles());

            % Add a button to reinitialize a workflow step
            uibutton(app.UIFigure, 'Text', 'Reinitialize Step', ...
                'Position', [280, 100, 120, 30], ...
                'ButtonPushedFcn', @(src, event) app.reinitializeSelectedStep());
        end

        % Update the project label
        function updateProjectLabel(app)
            if isempty(app.Project)
                app.ProjectLabel.Text = 'No project open';
            else
                app.ProjectLabel.Text = sprintf('Current Project: %s', app.Project.Name);
            end
            app.updateWorkflowTable();
            app.updateModelsTable();
        end

        % Update the table with workflow data, converting LastExecuted to string
        function updateWorkflowTable(app)
            if isempty(app.Project) || isempty(app.Project.Workflow)
                app.WorkflowTable.Data = {}; % Clear table if no workflow
            else
                workflow = app.Project.Workflow;
                data = cell(length(workflow.Steps), 3);
                for i = 1:length(workflow.Steps)
                    step = workflow.Steps{i};
                    if isobject(step) || isstruct(step)
                        if isprop(step, 'Name') && isprop(step, 'Status') && isprop(step, 'LastExecuted')
                            data{i, 1} = step.Name;
                            data{i, 2} = step.Status;
                            if isempty(step.LastExecuted)
                                data{i, 3} = ''; % Display empty string if not executed
                            else
                                data{i, 3} = datestr(step.LastExecuted); % Convert datetime to string
                            end
                        else
                            data{i, 1} = 'Invalid Step';
                            data{i, 2} = 'Error';
                            data{i, 3} = '';
                        end
                    else
                        data{i, 1} = 'Invalid Step';
                        data{i, 2} = 'Error';
                        data{i, 3} = '';
                    end
                end
                app.WorkflowTable.Data = data;

                % Apply green background for completed steps
                completedRows = find(cellfun(@(step) isobject(step) && strcmp(step.Status, 'completed'), workflow.Steps));
                if ~isempty(completedRows)
                    app.WorkflowTable.BackgroundColor = repmat([1, 1, 1], size(data, 1), 1); % Default white background
                    for row = completedRows
                        app.WorkflowTable.BackgroundColor(row, :) = [0.8, 1, 0.8]; % Light green background
                    end
                end
            end
        end

        % Update the models table with project data
        function updateModelsTable(app)
            if isempty(app.Project) || isempty(app.Project.Resources)
                app.ModelsTable.Data = {}; % Clear table if no resources
            else
                resources = app.Project.Resources;
                data = cell(length(resources), 2);
                for i = 1:length(resources)
                    resource = resources{i};
                    data{i, 1} = resource.Name; % Assuming resources have a Name property
                    data{i, 2} = resource.Type; % Assuming resources have a Type property
                end
                app.ModelsTable.Data = data;
            end
        end

        % Create a new project
        function createNewProject(app)
            name = inputdlg('Enter project name:', 'New Project');
            if isempty(name)
                return; % User canceled
            end

            folder = uigetdir(pwd, 'Select Project Folder');
            if folder == 0
                return; % User canceled
            end

            app.Project = Project(name{1}, folder);
            app.updateProjectLabel();
            uialert(app.UIFigure, sprintf('Project "%s" created in folder "%s".', name{1}, folder), 'Success');
        end

        % Load a project
        function loadProject(app)
            [file, path] = uigetfile('*.mat', 'Select Project File');
            if isequal(file, 0)
                return; % User canceled
            end

            loadedData = load(fullfile(path, file));
            if isfield(loadedData, 'Project') && isa(loadedData.Project, 'Project')
                app.Project = loadedData.Project; % Load the Project object
                app.updateProjectLabel();
                app.loadWorkflowStepRegistry(); % Reload the registry when a project is loaded
                uialert(app.UIFigure, sprintf('Project "%s" loaded from "%s".', app.Project.Name, fullfile(path, file)), 'Success');
            else
                uialert(app.UIFigure, 'Invalid project file.', 'Error');
            end
        end

        % Save the project
        function saveProject(app)
            if isempty(app.Project)
                uialert(app.UIFigure, 'No project to save.', 'Error');
                return;
            end

            saveFile = fullfile(app.Project.FileBase, [app.Project.Name, '.mat']);
            Project = app.Project; % Assign app.Project to a local variable
            save(saveFile, 'Project', '-v7.3'); % Save the local variable
            uialert(app.UIFigure, sprintf('Project saved to "%s".', saveFile), 'Success');
        end

        % Update the method to add a workflow step directly to the Steps list
        function addWorkflowStep(app)
            if isempty(app.Project) || isempty(app.Project.Workflow)
                uialert(app.UIFigure, 'No workflow available to add a step.', 'Error');
                return;
            end

            % Create a dropdown menu for selecting step type
            stepTypeWindow = uifigure('Name', 'Select Step Type', 'Position', [200, 200, 300, 200]);
            uilabel(stepTypeWindow, 'Text', 'Select step type:', 'Position', [20, 120, 100, 30]);

            % Get available step names from the registry
            if isempty(app.WorkflowStepRegistry)
                stepNames = {'WorkflowStep', 'SpecificWorkflowStep'};
            else
                registrySteps = app.WorkflowStepRegistry.getSteps();
                if isempty(registrySteps) || ~iscell(registrySteps) || ~all(cellfun(@(step) isstruct(step) && isfield(step, 'Name'), registrySteps))
                    uialert(app.UIFigure, 'Workflow step registry is empty or invalid.', 'Error');
                    return;
                end
                stepNames = arrayfun(@(step) step.Name, [registrySteps{:}], 'UniformOutput', false);
            end

            stepTypeDropdown = uidropdown(stepTypeWindow, 'Items', stepNames, ...
                'Position', [130, 120, 150, 30]);

            % Add a button to confirm selection
            uibutton(stepTypeWindow, 'Text', 'Next', 'Position', [100, 50, 100, 30], ...
                'ButtonPushedFcn', @(src, event) selectName());

            % Nested function to select name
            function selectName()
                selectedStepName = stepTypeDropdown.Value;
                close(stepTypeWindow);

                % Find the selected step type from the registry
                selectedStep = [registrySteps{:}];
                selectedStep = selectedStep(strcmp({selectedStep.Name}, selectedStepName));
                if isempty(selectedStep)
                    uialert(app.UIFigure, 'Invalid step type selected.', 'Error');
                    return;
                end

                % Prompt user for step name with default value
                prompt = {'Enter step name:'};
                dlgTitle = 'New Workflow Step';
                defInput = {selectedStepName};
                stepDetails = inputdlg(prompt, dlgTitle, [1 50], defInput);
                if isempty(stepDetails)
                    return; % User canceled
                end

                stepName = stepDetails{1};

                % Create the step as a WorkflowStep
                newStep = WorkflowStep(stepName,selectedStep.Type);

                % Add the step to the workflow
                app.Project.Workflow.addStep(newStep);

                % Update the table
                app.updateWorkflowTable();

                uialert(app.UIFigure, sprintf('Step "%s" added to the workflow.', stepName), 'Success');
            end
        end

        % Create a method to load the workflow step registry
        function loadWorkflowStepRegistry(app)
            app.WorkflowStepRegistry = WorkflowStepRegistry();
            registrySteps = app.WorkflowStepRegistry.getSteps();
            if isempty(registrySteps) %|| ~all(arrayfun(@(step) isfield(step, 'Name') && isfield(step, 'Type'), registrySteps))
                uialert(app.UIFigure, 'Workflow step registry is invalid or empty.', 'Error');
                app.WorkflowStepRegistry = []; % Reset registry if invalid
            end
        end

        % Display available workflow steps
        function showAvailableWorkflowSteps(app)
            if isempty(app.WorkflowStepRegistry)
                uialert(app.UIFigure, 'Workflow step registry is not loaded.', 'Error');
                return;
            end

            steps = app.WorkflowStepRegistry.getSteps();
            stepNames = arrayfun(@(step) step.Name, steps, 'UniformOutput', false);
            uialert(app.UIFigure, sprintf('Available Workflow Steps:\n%s', strjoin(stepNames, '\n')), 'Workflow Steps');
        end

        % Add a method to execute the selected step
        function executeSelectedStep(app)
            if isempty(app.Project) || isempty(app.Project.Workflow)
                uialert(app.UIFigure, 'No workflow available to execute a step.', 'Error');
                return;
            end

            selectedRow = app.WorkflowTable.Selection;
            if isempty(selectedRow)
                uialert(app.UIFigure, 'No step selected.', 'Error');
                return;
            end

            stepIndex = selectedRow(1); % Get the index of the selected row
            step = app.Project.Workflow.Steps{stepIndex};
            step.execute(app.Project);

            % Update the table to reflect the new status and last executed time
            app.updateWorkflowTable();
            app.updateResourcesTable();

            uialert(app.UIFigure, sprintf('Step "%s" executed.', step.Name), 'Success');
        end

        % Add a method to edit the selected step's properties
        function editSelectedStep(app)
            if isempty(app.Project) || isempty(app.Project.Workflow)
                uialert(app.UIFigure, 'No workflow available to edit a step.', 'Error');
                return;
            end

            selectedRow = app.WorkflowTable.Selection;
            if isempty(selectedRow)
                uialert(app.UIFigure, 'No step selected.', 'Error');
                return;
            end

            stepIndex = selectedRow(1); % Get the index of the selected row
            step = app.Project.Workflow.Steps{stepIndex};

            % Create a subwindow for editing properties
            editWindow = uifigure('Name', sprintf('Edit Properties: %s', step.Name), 'Position', [200, 200, 400, 300]);

            % Fetch required properties from the step type's static class
            stepTypeClass = eval(step.WorkflowStepTypeName); % Initialize the class dynamically
            requiredProperties = stepTypeClass.getRequiredProperties();

            % Initialize numProperties based on the length of requiredProperties
            numProperties = length(requiredProperties);

            % Adjust window height dynamically based on the number of properties
            editWindow.Position(4) = max(300, 50 + numProperties * 40);

            % Display each required property in the subwindow
            for i = 1:numProperties
                propertyName = requiredProperties{i}.Name;
                propertyType = requiredProperties{i}.Type;

                % Ensure the property exists in step.Properties
                if ~isfield(step.Properties, propertyName)
                    if propertyType == "double"
                        step.Properties.(propertyName) = 0; % Initialize numeric property
                    else
                        step.Properties.(propertyName) = ""; % Initialize string property
                    end
                end
                propertyValue = step.Properties.(propertyName);

                % Create appropriate input field based on property type
                uilabel(editWindow, 'Text', propertyName, 'Position', [20, editWindow.Position(4) - i * 40, 100, 30]);
                if propertyType == "double"
                    propertyFields{i} = uieditfield(editWindow, 'numeric', 'Value', propertyValue, ...
                        'Position', [130, editWindow.Position(4) - i * 40, 200, 30]);
                else
                    propertyFields{i} = uieditfield(editWindow, 'text', 'Value', propertyValue, ...
                        'Position', [130, editWindow.Position(4) - i * 40, 200, 30]);
                end
            end

            % Add a button to save changes
            uibutton(editWindow, 'Text', 'Save', 'Position', [150, 20, 100, 30], ...
                'ButtonPushedFcn', @(src, event) saveProperties());

            % Nested function to save properties
            function saveProperties()
                for i = 1:numProperties
                    step.Properties.(requiredProperties{i}.Name) = propertyFields{i}.Value;
                end
                step.Status = 'needs_repeat'; % Mark step for repeat
                close(editWindow);
                app.updateWorkflowTable();
                uialert(app.UIFigure, sprintf('Properties updated for step "%s".', step.Name), 'Success');
            end
        end

        % Add a method to show the result of the selected step
        function showStepResult(app)
            if isempty(app.Project) || isempty(app.Project.Workflow)
            uialert(app.UIFigure, 'No workflow available to show a step result.', 'Error');
            return;
            end

            selectedRow = app.WorkflowTable.Selection;
            if isempty(selectedRow)
            uialert(app.UIFigure, 'No step selected.', 'Error');
            return;
            end

            stepIndex = selectedRow(1); % Get the index of the selected row
            step = app.Project.Workflow.Steps{stepIndex};

            % Open figures from the Result.Figures property
            if isempty(step.Result) || ~isfield(step.Result, 'Figures') || isempty(step.Result.Figures)
                uialert(app.UIFigure, sprintf('No figures found for step "%s".', step.Name), 'Error');
                return;
            end

            for i = 1:numel(step.Result.Figures)
                figFilePath = step.Result.Figures{i};
                if isfile(figFilePath)
                    openfig(figFilePath);
                else
                    uialert(app.UIFigure, sprintf('Figure file "%s" not found.', figFilePath), 'Error');
                end
            end
        end


        % Update the manageFiles method to handle the new InputFiles structure with Filename, FolderPath, and Type.
        function manageFiles(app, fileType)
            if isempty(app.Project) || isempty(app.Project.Workflow)
                uialert(app.UIFigure, 'No workflow available to manage files.', 'Error');
                return;
            end

            selectedRow = app.WorkflowTable.Selection;
            if isempty(selectedRow)
                uialert(app.UIFigure, 'No step selected.', 'Error');
                return;
            end

            stepIndex = selectedRow(1); % Get the index of the selected row
            step = app.Project.Workflow.Steps{stepIndex};

            % Convert InputFiles and OutputFiles to cell arrays manually
            inputData = vertcat(arrayfun(@(file) {file.Filename, file.Type, file.FolderPath}, step.InputFiles, 'UniformOutput', false));
            outputData = vertcat(arrayfun(@(file) {file.Filename, file.Type, file.FolderPath}, step.OutputFiles, 'UniformOutput', false));

            % Create a subwindow for managing files
            fileWindow = uifigure('Name', sprintf('Manage Files: %s', step.Name), 'Position', [200, 200, 600, 400]);

            % Create tables for input and output files with file types
            inputTable = uitable(fileWindow, 'Data', vertcat(inputData{:}), 'ColumnName', {'Filename', 'File Type', 'Folder Path'}, ...
                'Position', [20, 220, 260, 150], 'ColumnEditable', [false, false, false]);
            outputTable = uitable(fileWindow, 'Data', vertcat(outputData{:}), 'ColumnName', {'Filename', 'File Type', 'Folder Path'}, ...
                'Position', [320, 220, 260, 150], 'ColumnEditable', [false, false, false]);

            % Add buttons to add and delete files
            uibutton(fileWindow, 'Text', 'Add Input File', 'Position', [20, 180, 120, 30], ...
                'ButtonPushedFcn', @(src, event) addFile('Input'));
            uibutton(fileWindow, 'Text', 'Add Output File', 'Position', [320, 180, 120, 30], ...
                'ButtonPushedFcn', @(src, event) addFile('Output'));
            uibutton(fileWindow, 'Text', 'Delete Input File', 'Position', [20, 140, 120, 30], ...
                'ButtonPushedFcn', @(src, event) deleteFile('Input'));
            uibutton(fileWindow, 'Text', 'Delete Output File', 'Position', [320, 140, 120, 30], ...
                'ButtonPushedFcn', @(src, event) deleteFile('Output'));

            % Nested function to add files
            function addFile(type)
                if isempty(step.getFeasibleFileTypes())
                    uialert(fileWindow, 'No feasible file types defined for this step. Adding files is not possible.', 'Error');
                    return;
                end

                [file, path] = uigetfile('*.*', sprintf('Select %s File', type));
                if isequal(file, 0)
                    return; % User canceled
                end

                filePath = fullfile(path, file);
                relativePath = strrep(filePath, app.Project.FileBase, ''); % Calculate relative path
                [folderPath, filename, ext] = fileparts(relativePath); % Extract folder path, filename, and extension

                % Create a dropdown for file type selection
                fileTypeWindow = uifigure('Name', 'Select File Type', 'Position', [300, 300, 300, 150]);
                uilabel(fileTypeWindow, 'Text', 'Select file type:', 'Position', [20, 80, 100, 30]);
                fileTypeDropdown = uidropdown(fileTypeWindow, 'Items', step.getFeasibleFileTypes(), ...
                    'Position', [130, 80, 150, 30]);

                % Add a button to confirm selection
                uibutton(fileTypeWindow, 'Text', 'Confirm', 'Position', [100, 20, 100, 30], ...
                    'ButtonPushedFcn', @(src, event) confirmSelection());

                % Nested function to confirm selection
                function confirmSelection()
                    fileType = fileTypeDropdown.Value;
                    close(fileTypeWindow);

                    % Add filename and type to the appropriate list
                    if strcmp(type, 'Input')
                        step.InputFiles = [step.InputFiles; struct('Filename', [filename, ext], 'FolderPath', folderPath, 'Type', fileType)];
                        inputData = vertcat(arrayfun(@(file) {file.Filename, file.Type, file.FolderPath}, step.InputFiles, 'UniformOutput', false));
                        inputTable.Data = vertcat(inputData{:});
                    elseif strcmp(type, 'Output')
                        step.OutputFiles = [step.OutputFiles; struct('Filename', [filename, ext], 'FolderPath', folderPath, 'Type', fileType)];
                        outputData = vertcat(arrayfun(@(file) {file.Filename, file.Type, file.FolderPath}, step.OutputFiles, 'UniformOutput', false));
                        outputTable.Data = vertcat(outputData{:});
                    end
                end
            end

            % Nested function to delete files
            function deleteFile(type)
                if strcmp(type, 'Input')
                    selectedRow = inputTable.Selection;
                    if isempty(selectedRow)
                        uialert(fileWindow, 'No input file selected.', 'Error');
                        return;
                    end

                    % Get the selected file's filename and folder path
                    filename = inputTable.Data{selectedRow(1), 1};
                    folderPath = inputTable.Data{selectedRow(1), 3};

                    % Delete the file from the step
                    step.InputFiles = step.InputFiles(~(strcmp({step.InputFiles.Filename}, filename) & strcmp({step.InputFiles.FolderPath}, folderPath)));

                    % Update the table
                    inputData = vertcat(arrayfun(@(file) {file.Filename, file.Type, file.FolderPath}, step.InputFiles, 'UniformOutput', false));
                    inputTable.Data = vertcat(inputData{:});
                elseif strcmp(type, 'Output')
                    selectedRow = outputTable.Selection;
                    if isempty(selectedRow)
                        uialert(fileWindow, 'No output file selected.', 'Error');
                        return;
                    end

                    % Get the selected file's filename and folder path
                    filename = outputTable.Data{selectedRow(1), 1};
                    folderPath = outputTable.Data{selectedRow(1), 3};

                    % Delete the file from the step
                    step.OutputFiles = step.OutputFiles(~(strcmp({step.OutputFiles.Filename}, filename) & strcmp({step.OutputFiles.FolderPath}, folderPath)));

                    % Update the table
                    outputData = vertcat(arrayfun(@(file) {file.Filename, file.Type, file.FolderPath}, step.OutputFiles, 'UniformOutput', false));
                    outputTable.Data = vertcat(outputData{:});
                end
            end

            % Add a button to close the subwindow
            uibutton(fileWindow, 'Text', 'Close', 'Position', [250, 20, 100, 30], ...
                'ButtonPushedFcn', @(src, event) close(fileWindow));
        end

        % Add a method to manage models
        function manageModels(app)
            if isempty(app.Project)
                uialert(app.UIFigure, 'No project available to manage models.', 'Error');
                return;
            end

            % Create a subwindow for managing models
            modelWindow = uifigure('Name', 'Manage Models', 'Position', [200, 200, 400, 300]);

            % Create a table for models
            modelTable = uitable(modelWindow, 'Data', app.ModelsTable.Data, 'ColumnName', {'Name', 'Type'}, ...
                'Position', [20, 60, 360, 200], 'ColumnEditable', [false, false]);

            % Add buttons to add and delete models
            uibutton(modelWindow, 'Text', 'Add Model', 'Position', [20, 20, 100, 30], ...
                'ButtonPushedFcn', @(src, event) addModel());
            uibutton(modelWindow, 'Text', 'Delete Model', 'Position', [140, 20, 100, 30], ...
                'ButtonPushedFcn', @(src, event) deleteModel());

            % Nested function to add a model
            function addModel()
                name = inputdlg('Enter model name:', 'New Model');
                if isempty(name)
                    return; % User canceled
                end

                type = inputdlg('Enter model type:', 'Model Type');
                if isempty(type)
                    return; % User canceled
                end

                newModel = struct('Name', name{1}, 'Type', type{1});
                app.Project.Models{end + 1} = newModel;
                app.updateModelsTable();
                modelTable.Data = app.ModelsTable.Data;
            end

            % Nested function to delete a model
            function deleteModel()
                selectedRow = modelTable.Selection;
                if isempty(selectedRow)
                    uialert(modelWindow, 'No model selected.', 'Error');
                    return;
                end

                app.Project.Models(selectedRow(1)) = [];
                app.updateModelsTable();
                modelTable.Data = app.ModelsTable.Data;
            end

            % Add a button to close the subwindow
            uibutton(modelWindow, 'Text', 'Close', 'Position', [260, 20, 100, 30], ...
                'ButtonPushedFcn', @(src, event) close(modelWindow));
        end

        function moveStep(app, direction)
            if isempty(app.Project) || isempty(app.Project.Workflow)
                uialert(app.UIFigure, 'No workflow available to move steps.', 'Error');
                return;
            end

            selectedRow = app.WorkflowTable.Selection;
            if isempty(selectedRow)
                uialert(app.UIFigure, 'No step selected.', 'Error');
                return;
            end

            stepIndex = selectedRow(1); % Get the index of the selected row
            workflowSteps = app.Project.Workflow.Steps;

            if strcmp(direction, 'up')
                if stepIndex == 1
                    uialert(app.UIFigure, 'Step is already at the top.', 'Error');
                    return;
                end
                % Swap the selected step with the one above it
                [workflowSteps{stepIndex - 1}, workflowSteps{stepIndex}] = deal(workflowSteps{stepIndex}, workflowSteps{stepIndex - 1});
            elseif strcmp(direction, 'down')
                if stepIndex == numel(workflowSteps)
                    uialert(app.UIFigure, 'Step is already at the bottom.', 'Error');
                    return;
                end
                % Swap the selected step with the one below it
                [workflowSteps{stepIndex + 1}, workflowSteps{stepIndex}] = deal(workflowSteps{stepIndex}, workflowSteps{stepIndex + 1});
            end

            % Update the workflow steps
            app.Project.Workflow.Steps = workflowSteps;

            % Refresh the table to reflect the new order
            app.updateWorkflowTable();
        end

        function deleteStep(app)
            if isempty(app.Project) || isempty(app.Project.Workflow)
                uialert(app.UIFigure, 'No workflow available to delete a step.', 'Error');
                return;
            end

            selectedRow = app.WorkflowTable.Selection;
            if isempty(selectedRow)
                uialert(app.UIFigure, 'No step selected.', 'Error');
                return;
            end

            stepIndex = selectedRow(1); % Get the index of the selected row

            % Confirm deletion
            choice = uiconfirm(app.UIFigure, sprintf('Are you sure you want to delete step "%s"?', app.Project.Workflow.Steps{stepIndex}.Name), ...
                'Confirm Deletion', 'Options', {'Yes', 'No'}, 'DefaultOption', 2);

            if strcmp(choice, 'Yes')
                % Remove the step from the workflow
                app.Project.Workflow.Steps(stepIndex) = [];

                % Refresh the table to reflect the updated workflow
                app.updateWorkflowTable();

                uialert(app.UIFigure, 'Step deleted successfully.', 'Success');
            end
        end

        % Add a resource to the project
        function addResource(app)
            if isempty(app.Project)
                uialert(app.UIFigure, 'No project available to add a resource.', 'Error');
                return;
            end

            % Create a dropdown menu for selecting resource type
            resourceTypeWindow = uifigure('Name', 'Select Resource Type', 'Position', [200, 200, 300, 200]);
            uilabel(resourceTypeWindow, 'Text', 'Select resource type:', 'Position', [20, 120, 100, 30]);

            % Get available resource names from the registry
            if isempty(app.ResourceRegistry)
                uialert(app.UIFigure, 'Resource registry is not loaded.', 'Error');
                return;
            end

            registryResources = app.ResourceRegistry.getResources();
            resourceNames = cellfun(@(res) res.Name, app.ResourceRegistry.Resources, 'UniformOutput', false);

            resourceTypeDropdown = uidropdown(resourceTypeWindow, 'Items', resourceNames, ...
                'Position', [130, 120, 150, 30]);

            % Add a button to confirm selection
            uibutton(resourceTypeWindow, 'Text', 'Next', 'Position', [100, 50, 100, 30], ...
                'ButtonPushedFcn', @(src, event) selectResource());

            % Nested function to select resource
            function selectResource()
                selectedResourceName = resourceTypeDropdown.Value;
                close(resourceTypeWindow);

                % Generate the resource using the registry
                try
                    resourceStruct = app.ResourceRegistry.createResource(selectedResourceName);
                catch ME
                    uialert(app.UIFigure, sprintf('Error generating resource: %s', ME.message), 'Error');
                    return;
                end

                % Add the resource struct to the project's resources
                app.Project.addResource(resourceStruct);

                % Update the table
                app.updateResourcesTable();

                uialert(app.UIFigure, sprintf('Resource "%s" added to the project.', selectedResourceName), 'Success');
            end
        end

        % Delete a resource from the project
        function deleteResource(app)
            if isempty(app.Project) || isempty(app.Project.Resources)
                uialert(app.UIFigure, 'No resources available to delete.', 'Error');
                return;
            end

            % Get the selected row in the ModelsTable
            selectedRow = app.ModelsTable.Selection;
            if isempty(selectedRow)
                uialert(app.UIFigure, 'No resource selected.', 'Error');
                return;
            end

            % Get the name of the selected resource
            resourceName = app.ModelsTable.Data{selectedRow(1), 1};

            % Find and remove the resource from the project
            resourceIndex = find(cellfun(@(res) isfield(res, 'Name') && strcmp(res.Name, resourceName), app.Project.Resources));
            if isempty(resourceIndex)
                uialert(app.UIFigure, sprintf('Resource "%s" not found.', resourceName), 'Error');
                return;
            end

            app.Project.Resources(resourceIndex) = []; % Remove the resource
            app.updateModelsTable(); % Refresh the table
            uialert(app.UIFigure, sprintf('Resource "%s" deleted.', resourceName), 'Success');
        end

        % Update the resources table with project data
        function updateResourcesTable(app)
            if isempty(app.Project) || isempty(app.Project.Resources)
                app.ModelsTable.Data = {}; % Clear table if no resources
            else
                resources = app.Project.Resources;
                data = cell(length(resources), 2);
                for i = 1:length(resources)
                    resource = resources{i};
                    data{i, 1} = resource.Name; % Display resource name
                    data{i, 2} = resource.Type; % Display resource type
                end
                app.ModelsTable.Data = data;
            end
        end

        % Create a method to load the resource registry
        function loadResourceRegistry(app)
            app.ResourceRegistry = ResourceRegistry();
            registryResources = app.ResourceRegistry.getResources();
            if isempty(registryResources)
                uialert(app.UIFigure, 'Resource registry is invalid or empty.', 'Error');
                app.ResourceRegistry = []; % Reset registry if invalid
            end
        end

        % Display available resources
        function showAvailableResources(app)
            if isempty(app.ResourceRegistry)
                uialert(app.UIFigure, 'Resource registry is not loaded.', 'Error');
                return;
            end

            resources = app.ResourceRegistry.getResources();
            resourceNames = arrayfun(@(res) res.Name, resources, 'UniformOutput', false);
            uialert(app.UIFigure, sprintf('Available Resources:\n%s', strjoin(resourceNames, '\n')), 'Resources');
        end

        % Reinitialize the selected workflow step'
        function reinitializeSelectedStep(app)
            % Get the selected step from the workflow table
            if isempty(app.WorkflowTable.Selection)
                uialert(app.UIFigure, 'Please select a valid workflow step.', 'Error');
                return;
            end
            selectedIndex = app.WorkflowTable.Selection(1); % Get the selected row index

            % Get the current step
            currentStep = app.Project.Workflow.Steps{selectedIndex}; % Access the selected WorkflowStep object

            % Create a new instance of the WorkflowStep class
            newStep = WorkflowStep(currentStep.Name, currentStep.WorkflowStepTypeName);

            % Copy all properties from the current step to the new instance
            newStep.Properties = currentStep.Properties;
            newStep.Status = currentStep.Status;
            newStep.LastExecuted = currentStep.LastExecuted;
            newStep.Result = currentStep.Result;
            newStep.InputFiles = currentStep.InputFiles;
            newStep.OutputFiles = currentStep.OutputFiles;

            % Replace the current step in the workflow
            app.Project.Workflow.Steps{selectedIndex} = newStep;

            % Update the workflow table
            app.updateWorkflowTable();

            % Notify the user
            uialert(app.UIFigure, 'Workflow step reinitialized successfully.', 'Success');
        end
    end
end

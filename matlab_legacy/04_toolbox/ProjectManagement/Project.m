classdef Project < handle
    properties
        Name % Name of the project
        Workflow % Instance of Workflow
        FileBase % Base directory for project files
        Resources % Container for various types of objects
    end

    methods
        % Constructor
        function obj = Project(name, fileBase)
            obj.Name = name;
            obj.FileBase = fileBase;
            obj.Workflow = Workflow();
            obj.Resources = {}; % Initialize as an empty cell array
        end

        % Add a workflow step
        function addWorkflowStep(obj, stepName)
            newStep = WorkflowStep(stepName);
            obj.Workflow.addStep(newStep);
        end

        % Execute the workflow
        function executeWorkflow(obj)
            obj.Workflow.execute();
        end

        % Get project details
        function details = getDetails(obj)
            details = sprintf('Project Name: %s\nFile Base: %s\nWorkflow Steps: %d', ...
                obj.Name, obj.FileBase, length(obj.Workflow.Steps));
        end

        % Add a resource to the project
        function addResource(obj, resource)
            if isempty(obj.Resources)
                obj.Resources = {}; % Initialize as an empty cell array if not already
            end
            obj.Resources{end + 1} = resource;
        end

        % Get all resources in the project
        function resources = getResources(obj)
            resources = obj.Resources;
        end

        % Remove a resource from the project
        function removeResource(obj, resource)
            obj.Resources = obj.Resources(~cellfun(@(res) isequal(res, resource), obj.Resources));
        end

        % Access a resource by its name
        function resource = getResourceByName(obj, resourceName)
            resource = [];
            for i = 1:numel(obj.Resources)
                if isfield(obj.Resources{i}, 'Name') && strcmp(obj.Resources{i}.Name, resourceName)
                    resource = obj.Resources{i};
                    return;
                end
            end
            if isempty(resource)
                error('Resource with name "%s" not found.', resourceName);
            end
        end
    end
end

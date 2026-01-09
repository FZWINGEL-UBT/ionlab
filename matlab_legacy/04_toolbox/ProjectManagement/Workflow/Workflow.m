classdef Workflow < handle
    properties
        Steps % List of WorkflowStep objects
    end

    methods
        % Constructor
        function obj = Workflow()
            obj.Steps = {};
        end

        % Execute the workflow sequentially
        function execute(obj)
            for i = 1:length(obj.Steps)
                obj.Steps{i}.execute();
            end
        end

        % Mark a step as needing repetition
        function markStepForRepeat(obj, stepName)
            for i = 1:length(obj.Steps)
                if strcmp(obj.Steps{i}.Name, stepName)
                    obj.Steps{i}.Status = 'needs_repeat';
                    return;
                end
            end
            error('Step "%s" not found in workflow.', stepName);
        end

        % Update properties of a step
        function updateStepProperties(obj, stepName, properties)
            for i = 1:length(obj.Steps)
                if strcmp(obj.Steps{i}.Name, stepName)
                    obj.Steps{i}.Properties = properties;
                    obj.markStepForRepeat(stepName); % Mark step for repeat if properties are updated
                    return;
                end
            end
            error('Step "%s" not found in workflow.', stepName);
        end

        % Execute a single step by name
        function executeStep(obj, stepName)
            for i = 1:length(obj.Steps)
                if strcmp(obj.Steps{i}.Name, stepName)
                    obj.Steps{i}.execute();
                    return;
                end
            end
            error('Step "%s" not found in workflow.', stepName);
        end

        % Add a method to add a step to the workflow
        function addStep(obj, step)
            if ~isa(step, 'WorkflowStep')
                error('Input must be a WorkflowStep object.');
            end
            obj.Steps{end+1} = step;
        end
    end
end

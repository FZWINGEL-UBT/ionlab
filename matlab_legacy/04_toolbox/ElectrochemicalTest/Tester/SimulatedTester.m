classdef SimulatedTester < ElectrochemicalTester
    % SimulatedTester: Executes a TestPlan on a simulated electrochemical system

    properties (Access = private)
        StepContextStack % Stack to manage nested step contexts
    end

    methods
        function obj = SimulatedTester(systemAdaptor, testPlan)
            obj@ElectrochemicalTester(systemAdaptor, testPlan);
            obj.initializeStepContextStack();
        end

        function run(obj, varargin)
            % Parse optional arguments
            p = inputParser;
            addParameter(p, 'SOC', NaN, @isnumeric);
            parse(p, varargin{:});

            soc = p.Results.SOC;

            disp('Starting simulation with dynamic context management...');
            obj.TestResult = TestResult(obj.TestPlan.Name, struct(), obj, obj.TestPlan, obj.SystemAdaptor);
            ecsys = obj.SystemAdaptor;
            steps = obj.TestPlan.Steps;

            % Use getInitialStateWithSOC if SOC is provided, otherwise use getInitialState
            if ~isnan(soc)
                x = ecsys.Model.getInitialStateWithSOC(soc);
            else
                x = ecsys.Model.getInitialState();
            end

            t0 = 0;

            % Initialize the StepContextStack
            obj.initializeStepContextStack();

            % Simulate steps with dynamic context management
            obj.simulateSteps(steps, ecsys, '', x, t0);

            disp('Simulation complete.');
        end
    end

    methods (Access = private)
        function [x, t0] = simulateSteps(obj, steps, ecsys, prefix, x, t0)
            % Push the current steps onto the StepContextStack
            context=struct('Steps', {steps}, 'NumCycles', 1, 'CurrentCycle', 1,'CurrentIndex',1);
            obj.pushStepContext(context);

            i = 1; % Start at the first step
            while i <= numel(steps)
                step = steps{i};
                stepName = [prefix 'Step' num2str(i) '_' step.Name];

                % Ensure step is a valid TestStep
                if ~isa(step, 'TestStep')
                    error('Step must be a TestStep object.');
                end

                % Create TestResultStep and add to TestResult
                %testResultStep = TestResultStep(step.Name, struct(), step);

                % Measure voltage and check for potential outputs
                % U = ecsys.measureVoltage(x, struct('Mode', 'Voltage', 'Value', NaN, 'T_amb', 298.15));
                % if isstruct(U) && isfield(U, 'Potential_NegativeElectrode') && isfield(U, 'Potential_PositiveElectrode')
                %     testResultStep.Data.Voltage = U.Voltage;
                %     testResultStep.Data.Potential_NegativeElectrode = U.Potential_NegativeElectrode;
                %     testResultStep.Data.Potential_PositiveElectrode = U.Potential_PositiveElectrode;
                % else
                %     testResultStep.Data.Voltage = U.Voltage;
                % end
                % 
                % obj.TestResult.StepResults{end} = testResultStep;

                % Handle different step types
                if isa(step, 'LoopStep')
            % Push loop context onto the stack
            loopContext = struct('Steps', {step.Steps}, 'NumCycles', step.NumCycles, 'CurrentCycle', 1);
            steps=step.Steps;
            obj.pushStepContext(loopContext);
            i=0;

                else
                    % Execute the step and determine the next action
                    params = step.getExecutionParams(ecsys);
                    [ACTION, duration, x] = obj.executeStep(step, params, ecsys, x, t0);
                    t0 = t0 + duration;

                    % Handle GotoStep
                    if ~strcmp(ACTION, 'NEXT')
                        [steps, i, foundInParent] = obj.findStepByLabel(ACTION);
                        if foundInParent
                            obj.popStepContext(); % Remove the current context only if jumping back to the parent
                        else
                            % If jumping outside the loop, clear all loop contexts
                            while ~isempty(obj.StepContextStack) && ~obj.isStepInCurrentContext(ACTION)
                                obj.popStepContext();
                            end
                        end
                        continue; % Skip to the target step
                    end
                end

                % Advance to the next step
                i = i + 1;
                obj.StepContextStack{end}.CurrentIndex=i;
                if i>numel(obj.StepContextStack{end}.Steps)
                    obj.StepContextStack{end}.CurrentCycle = obj.StepContextStack{end}.CurrentCycle + 1;
                    if obj.StepContextStack{end}.CurrentCycle > obj.StepContextStack{end}.NumCycles
                        obj.popStepContext();
                        if ~isempty(obj.StepContextStack)
                        test = numel(obj.StepContextStack)
                        steps = obj.StepContextStack{end}.Steps;
                        i=obj.StepContextStack{end}.CurrentIndex;
                        i=i+1;
                        obj.StepContextStack{end}.CurrentIndex=i;
                        end
                    else
                        i=1;
                        obj.StepContextStack{end}.CurrentIndex=i;
                    end
                end
               

            end

            % Pop the current steps from the StepContextStack
            obj.popStepContext();
        end

        function [value, isterminal, direction] = checkEndCriteria(obj, step, x, u, ecsys, t, t0)
            % Evaluate all end criteria, stop if any is met
            crits = step.EndCriteria;
            if isempty(crits)
                value = 1; % Default to no stopping
                isterminal = 0; % Continue simulation
                direction = 0; % No specific direction
                return;
            end

            value = zeros(1, numel(crits)); % Initialize value vector
            isterminal = ones(1, numel(crits)); % Initialize isterminal vector
            direction = zeros(1, numel(crits)); % Initialize direction vector

            for k = 1:numel(crits)
                crit = crits{k};
                switch crit.Type
                    case 'Voltage'
                        voltageLimit = crit.Voltage;
                        if ischar(voltageLimit) && strcmpi(voltageLimit, 'useAdaptorUpper')
                            voltageLimit = ecsys.UpperVoltageCutoff;
                        elseif ischar(voltageLimit) && strcmpi(voltageLimit, 'useAdaptorLower')
                            voltageLimit = ecsys.LowerVoltageCutoff;
                        end
                        U = ecsys.measureVoltage(x, u);
                        if isa(voltageLimit,'function_handle')
                            voltageLimit=voltageLimit(ecsys, obj.TestPlan.Variables);
                        end
                            
                        % Always use U.Voltage as the adaptor provides a struct
                        if strcmpi(crit.Direction, 'Above')
                            value(k) = U.Voltage - voltageLimit;
                        else
                            value(k) = voltageLimit - U.Voltage;
                        end

                    case 'Current'
                        I = ecsys.measureCurrent(x, u);
                        currentLimit = crit.Current;
                        if isa(currentLimit, 'function_handle')
                            currentLimit = currentLimit(ecsys, obj.TestPlan.Variables); % Dynamically calculate setpoint
                        end

                        if strcmpi(crit.Direction, 'Above')
                            value(k) = I - currentLimit;
                        else
                            value(k) = currentLimit - I;
                        end

                    case 'Time'
                        elapsedTime = t - t0;
                        duration = crit.Duration;
                        if isa(duration, 'function_handle')
                            duration = duration(ecsys, obj.TestPlan.Variables);
                        end
                        value(k) = elapsedTime - duration;

                    case 'Capacity'
                if isa(step, 'CCStep')
                    capacityLimit = crit.Capacity;
                        if isa(capacityLimit, 'function_handle')
                            capacityLimit = capacityLimit(ecsys, obj.TestPlan.Variables); % Dynamically calculate setpoint
                        end
                    I = u.Value; % Current from input
                    elapsedTime = t - t0; % Time elapsed
                    capacity = elapsedTime * abs(I); % Calculate capacity
                    value(k) = capacity - abs(capacityLimit); % Compare with criterion
                else
                    value(k) = 1; % Default to no stopping for non-CC steps
                end

                    otherwise
                        value(k) = 1; % Default to no stopping
                end
            end
        end

        function initializeStepContextStack(obj)
            % Initialize the StepContextStack
            obj.StepContextStack = {};
        end

        function pushStepContext(obj, steps)
            % Push a new context onto the stack
            obj.StepContextStack{end + 1} = steps;
        end

        function popStepContext(obj)
            % Pop the top context from the stack
            if ~isempty(obj.StepContextStack)
                obj.StepContextStack(end) = [];
            end
        end

        function storeDynamicResults(obj, step, T, X, u, ecsys)
            % Store results for dynamic steps
            testResultStep = TestResultStep(step.Name, struct(), step);
            testResultStep.Data.T = T;
            U = arrayfun(@(idx) ecsys.measureVoltage(X(idx, :)', u), 1:length(T));
            if isstruct(U) && isfield(U, 'Potential_NegativeElectrode') && isfield(U, 'Potential_PositiveElectrode')
            testResultStep.Data.Voltage = [U(:).Voltage];
            testResultStep.Data.Potential_NegativeElectrode = [U(:).Potential_NegativeElectrode];
            testResultStep.Data.Potential_PositiveElectrode = [U(:).Potential_PositiveElectrode];
            else
                testResultStep.Data.Voltage=[U(:).Voltage];
            end
            testResultStep.Data.Current = arrayfun(@(idx) ecsys.measureCurrent(X(idx, :)', u), 1:length(T));

            % Calculate capacity and energy
            current = testResultStep.Data.Current;
            voltage = testResultStep.Data.Voltage;
            testResultStep.Data.Capacity_Step = cumtrapz(T, current);
            testResultStep.Data.Energy_Step = cumtrapz(T, voltage .* current);
            testResultStep.Data.Tamb = u.T_amb.*ones(numel(T),1)-273.15;

            As_step = testResultStep.Data.Capacity_Step(end);
            Ws_step = testResultStep.Data.Energy_Step(end);

            % Check if the step has a TickLabel
            if isprop(step, 'TickLabel') && ~isempty(step.TickLabel)
                % Store As_step in TestPlan Variables using TickLabel
                obj.TestPlan.Variables.As_step.(step.TickLabel) = As_step;
                obj.TestPlan.Variables.Ws_step.(step.TickLabel) = Ws_step;
            end

            % Append the TestResultStep to TestResult.StepResults
            obj.TestResult.StepResults{end + 1} = testResultStep;
        end

        function storeStationaryResults(obj, step, params, t0, u, ecsys)
            % Store results for stationary steps
            testResultStep = TestResultStep(step.Name, struct(), step);
            Duration = params.EndCriteria{1}.Duration;
            logTimes = step.LogConfig.getLogTimes([t0; t0 + Duration], [t0; t0 + Duration]);
            nLog = numel(logTimes);
            Voltage = NaN(nLog, 1);
            Current = NaN(nLog, 1);

            for kLog = 1:nLog
                Voltage(kLog) = ecsys.measureVoltage([], u);
                Current(kLog) = u.Value;
            end

            testResultStep.Data.T = logTimes;
            testResultStep.Data.Voltage = Voltage;
            testResultStep.Data.Current = Current;

            % Append the TestResultStep to TestResult.StepResults
            obj.TestResult.StepResults{end} = testResultStep;
        end

        function [ACTION, stepDuration,x] = executeStep(obj, step, params, ecsys, x, t0)
            % Execute a step and determine the next action and step duration
            if isa(step, 'CCStep')
                mode = 'Current';
                setpoint = params.Current;

                % Handle special keywords for setpoint
                if isa(setpoint, 'function_handle')
                    setpoint = setpoint(ecsys, obj.TestPlan.Variables);
                elseif ischar(setpoint)
                    if strcmpi(setpoint, 'useAdaptorUpper')
                        setpoint = ecsys.UpperVoltageCutoff;
                    elseif strcmpi(setpoint, 'useAdaptorLower')
                        setpoint = ecsys.LowerVoltageCutoff;
                    end
                end

                % Distinguish between charge and discharge
                if strcmpi(step.Direction, 'Charge')
                    setpoint = abs(setpoint); % Positive for charge
                elseif strcmpi(step.Direction, 'Discharge')
                    setpoint = -abs(setpoint); % Negative for discharge
                end
            elseif isa(step, 'CVStep')
                mode = 'Voltage';
                setpoint = params.Voltage;

                % Handle special keywords for setpoint
                if isa(setpoint, 'function_handle')
                    setpoint = setpoint(ecsys, obj.TestPlan.Variables);
                elseif ischar(setpoint)
                    if strcmpi(setpoint, 'useAdaptorUpper')
                        setpoint = ecsys.UpperVoltageCutoff;
                    elseif strcmpi(setpoint, 'useAdaptorLower')
                        setpoint = ecsys.LowerVoltageCutoff;
                    end
                end
            elseif isa(step, 'EISStep')
                % EISStep: Impedance simulation
                mode = step.Mode;
                amplitude = step.Amplitude;
                freqs = step.Frequencies;
                % Use adaptor for impedance measurement
                if ismethod(ecsys, 'measureImpedance')
                    [Re, Im] = ecsys.measureImpedance(freqs);
                    % Store results in TestResultStep
                    testResultStep = TestResultStep(step.Name, struct(), step);
                    testResultStep.Data.Frequency_Hz = freqs;
                    testResultStep.Data.Impedance_R_Ohm = Re;
                    testResultStep.Data.Impedance_I_Ohm = Im;
                    obj.TestResult.StepResults{end+1} = testResultStep;
                    ACTION = 'NEXT';
                    stepDuration = 5400;
                    return;
                else
                    error('SimulatedTester:EISStep', 'Adaptor does not support measureImpedance.');
                end
            elseif isa(step, 'CalculationStep')
                % Perform calculation and log results
                step.execute(obj.TestPlan, ecsys);
                calculationResult = obj.TestPlan.Variables.(step.VariableName);
                disp(['Calculation performed for ' step.Name ': ' num2str(calculationResult)]);
                ACTION = 'NEXT';
                stepDuration = 0; % No duration for calculation steps
                return;
            else
                error('SimulatedTester:UnknownStepType', 'Unsupported step type encountered.');
            end

            % Ensure T_amb is included in the control struct
            u = struct('Mode', mode, 'Value', setpoint, 'T_amb', obj.TestPlan.Variables.T_amb);

            % Check if the model is dynamic
            model = ecsys.Model;
            isDynamic = false;
            if ismethod(model, 'isDynamicModel')
                isDynamic = model.isDynamicModel();
            elseif isa(model, 'DynamicBatteryModelBase')
                isDynamic = true;
            end

            if isDynamic
                % Dynamic: ODE integration
                tspan = [t0 t0 + 3600000];
                ode = @(t, x) model.dxdt(t, x, u, mode);
                options = odeset('Events', @(t, x) obj.checkEndCriteria(step, x, u, ecsys, t, t0));
                [T, X, ~, ~, IE] = ode15s(ode, tspan, x, options);
                x=X(end,:)';%'

                if T(end)-t0 >=3600000
                hallo = T(end)-t0
                end
                obj.storeDynamicResults(step, T , X, u, ecsys);

                % Determine ACTION based on end criteria
                if ~isempty(IE)
                    ACTION = step.EndCriteria{IE}.Action;
                else
                    ACTION = 'NEXT';
                end

                % Calculate step duration
                stepDuration = T(end) - T(1);
            else
                % Stationary: Log results at multiple log times
                obj.storeStationaryResults(step, params, t0, u, ecsys);
                ACTION = 'NEXT';
                stepDuration = params.EndCriteria{1}.Duration;
            end
        end

        function [steps, index, foundInParent] = findStepByLabel(obj, label)
            % Locate a step within the current or parent context
            foundInParent = false; % Initialize flag to indicate if found in parent context
            for i = numel(obj.StepContextStack):-1:1
                context = obj.StepContextStack{i}.Steps;
                for j = 1:numel(context)
                    if isprop(context{j}, 'TickLabel') && strcmp(upper(context{j}.TickLabel), upper(label))
                        steps = context;
                        index = j;
                        foundInParent = (i < numel(obj.StepContextStack)); % Check if found in parent context
                        return;
                    end
                end
            end
            error('Step with label "%s" not found.', label);
        end

        function ACTION = evaluateEndCriteria(obj, step, ecsys, x, t0)
            % Evaluate end criteria and return the corresponding action
            [value, isterminal, direction] = obj.checkEndCriteria(step, x, struct(), ecsys, t0, t0);
            if any(isterminal)
                ACTION = step.EndCriteria{find(isterminal, 1)}.Action;
            else
                ACTION = 'NEXT';
            end
        end

        function inCurrentContext = isStepInCurrentContext(obj, stepLabel)
            % Check if a step with the given label is in the current context
            if isempty(obj.StepContextStack)
                inCurrentContext = false;
                return;
            end

            currentContext = obj.StepContextStack{end}.Steps;
            inCurrentContext = false;
            for i = 1:numel(currentContext)
                if isprop(currentContext{i}, 'TickLabel') && strcmp(upper(currentContext{i}.TickLabel), upper(stepLabel))
                    inCurrentContext = true;
                    break;
                end
            end
        end
    end
end

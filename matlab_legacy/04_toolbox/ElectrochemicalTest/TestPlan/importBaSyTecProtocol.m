function plan = importBaSyTecProtocol(filename)
%IMPORTBASYTECPROTOCOL Import a BaSyTec .pro file and create a TestPlan object
%   plan = importBaSyTecProtocol(filename)

fid = fopen(filename, 'r');
if fid == -1
    error('Could not open file: %s', filename);
end
lines = {};
while ~feof(fid)
    lines{end+1,1} = strtrim(fgetl(fid));
end
fclose(fid);

steps = {};
loops = struct();
planName = '';
planDesc = '';

% Parse lines
i = 1;
while i <= numel(lines)
    line = lines{i};
    if startsWith(line, '[General]')
        i = i + 1;
        while i <= numel(lines) && ~startsWith(lines{i}, '[')
            if startsWith(lines{i}, 'Name=')
                planName = extractAfter(lines{i}, 'Name=');
            elseif startsWith(lines{i}, 'Comment=')
                planDesc = extractAfter(lines{i}, 'Comment=');
            end
            i = i + 1;
        end
    elseif startsWith(line, '[Step')
        % Parse step
        stepType = '';
        params = struct();
        stepName = line(2:end-1); % e.g., Step1
        i = i + 1;
        while i <= numel(lines) && ~startsWith(lines{i}, '[')
            tokens = split(lines{i}, '=');
            if numel(tokens) == 2
                params.(strtrim(tokens{1})) = strtrim(tokens{2});
            end
            i = i + 1;
        end
        % Create step object
        switch upper(params.Mode)
            case 'CC'
                endCrit = VoltageEndCriterion(str2double(params.EndValue), 'Above');
                if strcmpi(params.EndType, 'Voltage')
                    endCrit = VoltageEndCriterion(str2double(params.EndValue), 'Above');
                elseif strcmpi(params.EndType, 'Time')
                    endCrit = TimeEndCriterion(str2double(params.EndValue));
                end
                stepObj = CCStep('Name', stepName, 'Current', str2double(params.Current), 'Direction', params.Direction, 'EndCriteria', {endCrit}, 'FixedStepNumber', 100);
            case 'CV'
                endCrit = CurrentEndCriterion(str2double(params.EndValue), 'Below');
                if strcmpi(params.EndType, 'Current')
                    endCrit = CurrentEndCriterion(str2double(params.EndValue), 'Below');
                elseif strcmpi(params.EndType, 'Time')
                    endCrit = TimeEndCriterion(str2double(params.EndValue));
                end
                stepObj = CVStep('Name', stepName, 'Voltage', str2double(params.Voltage), 'Direction', params.Direction, 'EndCriteria', {endCrit}, 'FixedStepNumber', 100);
            otherwise
                error('Unsupported step mode: %s', params.Mode);
        end
        steps{end+1} = stepObj;
    elseif startsWith(line, '[Loop')
        % Parse loop
        loopName = line(2:end-1); % e.g., Loop1
        i = i + 1;
        loopParams = struct();
        while i <= numel(lines) && ~startsWith(lines{i}, '[')
            tokens = split(lines{i}, '=');
            if numel(tokens) == 2
                loopParams.(strtrim(tokens{1})) = strtrim(tokens{2});
            end
            i = i + 1;
        end
        loops.(loopName) = loopParams;
    else
        i = i + 1;
    end
end

% Assemble loops (only supports one loop for now)
if ~isempty(fieldnames(loops))
    loopNames = fieldnames(loops);
    for l = 1:numel(loopNames)
        lp = loops.(loopNames{l});
        idxStart = str2double(lp.StartStep);
        idxEnd = str2double(lp.EndStep);
        loopSteps = steps(idxStart:idxEnd);
        loopObj = LoopStep('Name', loopNames{l}, 'Steps', loopSteps, 'NumCycles', str2double(lp.Cycles), 'EndCriteria', {}, 'FixedStepNumber', 20);
        steps = {loopObj}; % Only top-level loop in plan
    end
end

plan = TestPlan('Name', planName, 'Description', planDesc, 'Steps', steps);
end

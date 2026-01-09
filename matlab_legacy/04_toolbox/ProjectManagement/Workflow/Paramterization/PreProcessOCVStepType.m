classdef PreProcessOCVStepType
    properties
    end

    methods (Static)
        % Define required properties
        function properties = getRequiredProperties()
            properties = {
                struct('Name', 'T_ref', 'Type', 'double'),
                struct('Name', 'nernst_till', 'Type', 'double'),
                struct('Name', 'nernst_from', 'Type', 'double'),
                struct('Name', 'measurement_from', 'Type', 'double'),
                struct('Name', 'measurement_till', 'Type', 'double'),
                struct('Name', 'nernst_left_ch', 'Type', 'double'),
                struct('Name', 'nernst_left_dch', 'Type', 'double'),
                struct('Name', 'nernst_right_ch', 'Type', 'double'),
                struct('Name', 'nernst_right_dch', 'Type', 'double'),
                struct('Name', 'ProtocolName', 'Type', 'string')
            };
        end

        % Define feasible file types
        function fileTypes = getFeasibleFileTypes()
            fileTypes = {'OCVRawData', 'OCVTable','OCVInfoFile','OCVProtocol'};
        end

        % Define execution logic
        function execute(step, project)
            fprintf('Executing PreProcessOCV step: %s\n', step.Name);
            fprintf('Using project: %s\n', project.Name);
            fprintf('Cooler name');

            pp_specs = step.Properties; 
            projectpath = project.FileBase; % Assuming FileBase is the path to the project
            inputfiles = step.InputFiles; % Define the path to raw data
            outputfiles = step.OutputFiles; % Define the path to raw data

            step.Result = {};
            step.Result.Figures = {};
            close all

            % Extract OCV points from raw data
            OCV_table = PreProcessOCVStepType.extract_OCV_points_from_raw_data(pp_specs,projectpath,inputfiles);
    
            % Translate capacitance data to Depth of Life (DOL) representation
            [OCV_Entropy_DOL, OCV_Entropy_DOL_info] = PreProcessOCVStepType.translate_capacit_to_DOL(pp_specs,OCV_table,step,projectpath);
    
            % Write OCV and OCV info files to specified locations
            % Find the OCV file and OCVInfoFile entry in outputfiles
            ocvFileIdx = find(strcmp({outputfiles.Type}, 'OCVTable'), 1);
            infoFileIdx = find(strcmp({outputfiles.Type}, 'OCVInfoFile'), 1);

            if ~isempty(ocvFileIdx)
                ocvFile = outputfiles(ocvFileIdx);
                writetable(OCV_Entropy_DOL, ...
                    fullfile(projectpath, ocvFile.FolderPath, ocvFile.Filename), ...
                    'WriteVariableNames', true ...
                );
            end

            if ~isempty(infoFileIdx)
                infoFile = outputfiles(infoFileIdx);
                writetable(OCV_Entropy_DOL_info, ...
                    fullfile(projectpath, infoFile.FolderPath, infoFile.Filename), ...
                    'WriteVariableNames', true ...
                );
            end

            
            % Plot the OCV_Entropy_DOL data
            figure;
            plot(OCV_Entropy_DOL.DOL, OCV_Entropy_DOL.U_ch, 'ro','LineWidth',1.4,'MarkerSize',4);
            hold on
            plot(OCV_Entropy_DOL.DOL, OCV_Entropy_DOL.U_dch, 'bo','LineWidth',1.4,'MarkerSize',4);
            xlabel('DOL / -');
            ylabel('Open Circuit Voltage / V');
            legend('Lithiation','Delithiation')
            % Store the plot in step.Result

            % Store the plot in step.Result
            %if ~isprop(step, 'Result') || ~isfield(step.Result, 'Figures') || isempty(step.Result.Figures)
    
            %end

            % Store the whole figure handle in the Result.Figures cell array
            hFig1 = gcf;
            % Save the figure to a .fig file
            figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
            savefig(hFig1, figFilePath);

            % Store the file path in the Result.Figures cell array
            step.Result.Figures{end+1} = figFilePath;

            % Plot the entropy data and store as figure handle
           figure;
            plot(OCV_Entropy_DOL.DOL, OCV_Entropy_DOL.S_ch, 'ro','LineWidth',1.4,'MarkerSize',4);
            hold on
            plot(OCV_Entropy_DOL.DOL, OCV_Entropy_DOL.S_dch, 'bo','LineWidth',1.4,'MarkerSize',4);
            xlabel('DOL / -');
            ylabel('Enropy / J mol$^{-1} K$^{-1}');
            legend('Lithiation','Delithiation')

            % Store the plot in step.Result
            if ~isprop(step, 'Result') || ~isfield(step.Result, 'Figures') || isempty(step.Result.Figures)
                step.Result.Figures = {};
            end

            hFig2 = gcf;
            % Save the figure to a .fig file
            figFilePath = fullfile(projectpath,'/04_results', sprintf('%s_Figure%d.fig', step.Name, numel(step.Result.Figures) + 1));
            savefig(hFig2, figFilePath);


            % Store the file path in the Result.Figures cell array
            step.Result.Figures{end+1} = figFilePath;
            

            % Example logic
%            fprintf('Threshold: %f\n', step.Properties.Threshold.*pi);
%            fprintf('MaxIterations: %d\n', step.Properties.MaxIterations);
        end
        function OCV_table = extract_OCV_points_from_raw_data(pp_specs,projectpath,inputfiles)
    
        % Get the number of raw data files
        n_raw = size(inputfiles, 1);
    
        % Load protocol settings
        protocol = eval("Protocol." + pp_specs.ProtocolName + "()");
    
        % Initialize an empty table for processed data
        OCV_table = table([], [], [], strings(0,1), [], ...
            'VariableNames', ["Q", "U", "T", "ChDir", "Cell"]);
    
        % Get protocol settings for OCV steps
        OCV_steps = protocol.getFeatureSteps("OCV");
        OCV_Position = protocol.getFeaturePosition("OCV");
        OCV_step_type = protocol.getFeatureType("OCV");
    
        % Preallocate cell arrays for efficiency
        ds = cell(n_raw, 1);
        ts = cell(n_raw, 1);

        OCVFileIDs=[];
        for iData=1:n_raw
            if strcmp(inputfiles(iData).Type,'OCVRawData')
                OCVFileIDs(end+1)= iData;
            elseif strcmp(inputfiles(iData).Type,'OCVProtocol')
                PtocolD=iData;
            end

        end

        filePath_prtocol = fullfile(projectpath,inputfiles(PtocolD).FolderPath, inputfiles(PtocolD).Filename);
        TestPlan = BaSyTecPLNTestPlan.importFromPLN(filePath_prtocol);
    
        % Process each raw data file
        for iData = 1:numel(OCVFileIDs)
            iOCVFile=OCVFileIDs(iData);
            % Load the data file
            filePath = fullfile(projectpath,inputfiles(iOCVFile).FolderPath, inputfiles(iOCVFile).Filename);

            TestResult = Dev_Basytec.loadExperimentalResult(filePath);
            Dev_Basytec.resultSteplinkTestPlanToResult(TestPlan, TestResult);

            BatteryLoggerPlot.plotVoltageAndCurrentVsTime(TestResult)
            %[ds{iData}, ts{iData}] = Dev_BaSyTec.LoadFile_TimeDomain(filePath, "Type", "Full");
            %elementarray_ts_Chdri=[ts{iData,1}.CtrlChDir];
            % Extract feature points from measurement
            for iSteps =1:numel(TestResult.StepResults)
                %if strcmp(OCV_Position, "last") && strcmp(OCV_step_type, "line")
                    % Check if the last recorded step matches the OCV steps
                    step = TestResult.StepResults{iSteps};
                    step.TestStep.TickLabel;
                    if isprop(step, 'TestStep') && isprop(step.TestStep, 'TickLabel') && strcmp(step.TestStep.TickLabel, 'DCH_BREAK')
                        U=step.Data.Voltage(end);
                        Q=step.Data.Capacity(end)*3600; %Convert to As
                        T=step.Data.Tamb(end);
                        ChDir="Dch";
                        CellID=iData;
                        % any(ds{iData}(1, iPoints).Data_t.Line(end) == OCV_steps)
                        % % Extract relevant data
                        % U = ds{iData}(1, iPoints).Data_t.U(end);
                        % Q = ds{iData}(1, iPoints).Data_t.Q(end);
                        % T = ds{iData}(1, iPoints).Data_t.T(end);
                        % ChDir = elementarray_ts_Chdri(iPoints-1);
                        % CellID = iData;
    
                        % Create a new row and append it to the table
                        newEntry = {Q, U, T, ChDir, CellID};
                        newRow = cell2table(newEntry, 'VariableNames', OCV_table.Properties.VariableNames);
                        OCV_table = [OCV_table; newRow];
                    elseif isprop(step, 'TestStep') && isprop(step.TestStep, 'TickLabel') && strcmp(step.TestStep.TickLabel, 'CH_BREAK')
                        U=step.Data.Voltage(end);
                        Q=step.Data.Capacity(end)*3600; %Convert to As
                        T=step.Data.Tamb(end);
                        ChDir="Ch";
                        CellID=iData;
                        % any(ds{iData}(1, iPoints).Data_t.Line(end) == OCV_steps)
                        % % Extract relevant data
                        % U = ds{iData}(1, iPoints).Data_t.U(end);
                        % Q = ds{iData}(1, iPoints).Data_t.Q(end);
                        % T = ds{iData}(1, iPoints).Data_t.T(end);
                        % ChDir = elementarray_ts_Chdri(iPoints-1);
                        % CellID = iData;
    
                        % Create a new row and append it to the table
                        newEntry = {Q, U, T, ChDir, CellID};
                        newRow = cell2table(newEntry, 'VariableNames', OCV_table.Properties.VariableNames);
                        OCV_table = [OCV_table; newRow];
                    end
                %end
            end
        end
    
    
        end
    function [OCV_Table_DOL, OCV_Table_DOL_info] = translate_capacit_to_DOL(pp_specs,OCV_table,step,projectpath)

    % Reference temperature from specifications
    T_ref =pp_specs.T_ref;

    % Align OCV table to reference Measurement at specific Temperature and Cell
    [Overlap_Capacity, Split_Table_Opt_aligned, Q_left, Q_right] = PreProcessOCVStepType.AlignToReference(OCV_table,["T", "Cell"],[T_ref, 1]);

    % Determine OCV and entropy values
    [x, U_ch, U_dch, S_ch, S_dch, Q_abs_total] = PreProcessOCVStepType.DetermineOCVandEnetropy( ...
        'pp_specs', pp_specs, ...
        'Q_left', Q_left, ...
        'Q_right', Q_right, ...
        'AlignedOCV', Split_Table_Opt_aligned, ...
        'Overlap_Capacity', Overlap_Capacity, ...
        'T_ref', T_ref, ...
        'Step',step, ...
        'projectpath',projectpath ... 
    );

    % Create output table with DOL information
    OCV_Table_DOL = table(x', U_ch', U_dch', S_ch', S_dch', ...
        'VariableNames', ["DOL", "U_ch", "U_dch", "S_ch", "S_dch"]);

    % Create output table with reference temperature and electrode capacity
    Reference_Temperature = T_ref + 273.15;  % Convert to Kelvin
    Electrode_Capacity = Q_abs_total ./ 3600;  % Convert capacity

    OCV_Table_DOL_info = table(Reference_Temperature, Electrode_Capacity, ...
        'VariableNames', ["Reference_Temperature", "Electrode_Capacity"]);

    end
    function [Overlap_Capacity, AlignedTable, Q_left, Q_right] = AlignToReference(OCV_table,OptColumns,RefConditions)


    % Step 1: Separate reference table and non-reference table
    Reference_Table = PreProcessOCVStepType.FilterTable(OCV_table,OptColumns,0,RefConditions);

    Table_without_Reference = PreProcessOCVStepType.FilterTable(OCV_table,OptColumns,1,RefConditions);

    % Step 2: Split non-reference table based on optional columns
    Split_Table_Opt =  PreProcessOCVStepType.SplitTable(Table_without_Reference,OptColumns);

    % Step 3: Process charging data
    OCV_table_ch = PreProcessOCVStepType.FilterTable(OCV_table,["ChDir"],0,["Ch"]);

    Table_without_Reference_ch = PreProcessOCVStepType.FilterTable(OCV_table_ch,OptColumns,1,RefConditions);

    Split_Table_Opt_ch = PreProcessOCVStepType.SplitTable(Table_without_Reference_ch,OptColumns);

    % Step 4: Initialize scaling and shift parameters
    nOpt = size(Split_Table_Opt_ch, 1);
    Scaling = ones(nOpt, 1);
    Shift = zeros(nOpt, 1);
    x0 = [Scaling; Shift];

    % Step 5: Optimize alignment using nonlinear least squares
    x = lsqnonlin(@(x) PreProcessOCVStepType.Evaluate_AlignToReference( ...
        'p_opt', x, ...
        'OCV_table_Refenc', Reference_Table, ...
        'OCV_Splittable', Split_Table_Opt, ...
        'nOpt', nOpt ...
    ), x0);

    % Step 6: Evaluate alignment results
    [~, Q_eval] = PreProcessOCVStepType.Evaluate_AlignToReference( ...
        'p_opt', x, ...
        'OCV_table_Refenc', Reference_Table, ...
        'OCV_Splittable', Split_Table_Opt, ...
        'nOpt', nOpt ...
    );

    % Extract optimized scaling and shift parameters
    optScaling = x(1:nOpt);
    optShift = x(nOpt+1:nOpt*2);

    % Step 7: Compute charge boundaries
    Q_left = Q_eval(1);
    Q_right = Q_eval(end);

    % Step 8: Apply alignment to the split tables
    Split_Table_Opt_aligned = Split_Table_Opt;
    for i = 1:nOpt
        Split_Table_Opt_aligned{i}.Q = (Split_Table_Opt{i}.Q + optShift(i)) .* optScaling(i);
    end

    % Step 9: Combine aligned tables with the reference table
    AlignedTable = vertcat(Split_Table_Opt_aligned{:}, Reference_Table);

    % Step 10: Calculate overlap capacity
    Overlap_Capacity = mean((Q_right - Q_left) ./ [1; optScaling]);

    end
    function FilteredTable = FilterTable(Table,FilterColumns,Not,FilterCriteria)
    % This function filters a table based on the specified criteria.

    % Validate the input columns exist in the table
    if ~ismember(FilterColumns, Table.Properties.VariableNames)
        error('Error: One or more specified columns do not exist in the table.');
    end
    
    % Initialize filtered table as the input table
    FilteredTable = Table;

    % Create a logical array that starts as all true (1)
    filterMask = true(size(FilteredTable, 1), 1);

    % Apply the filtering criteria for each specified column
    for i = 1:numel(FilterColumns)
        % Check if the value in the column matches the filter criteria
        filterMask = filterMask & (FilteredTable.(FilterColumns{i}) == FilterCriteria(i));
    end

    % If 'args.Not' is set to 1, exclude rows that match the criteria
    if Not
        FilteredTable = FilteredTable(~filterMask, :);
    else
        FilteredTable = FilteredTable(filterMask, :);
    end
    end
    function SplittedTable = SplitTable(Table,SplitColumns)
    % SplitTable splits a table based on unique combinations of values in specified columns.
    %
    % arguments
    %    args.SplitColumns %- A cell array of column names to split by (e.g., {'Column1', 'Column2'})
    %    args.Table        %- The table to be split
    % end

    
    % Validate that all specified columns exist in the table
    if ~all(ismember(SplitColumns, Table.Properties.VariableNames))
        error('Error: One or more specified columns do not exist in the table.');
    end

    % Extract the unique combinations of values in the specified columns
    [uniqueGroups, ~, groupIndices] = unique(Table(:, SplitColumns));

    % Preallocate the output cell array to hold the individual tables
    numGroups = height(uniqueGroups);  % Number of unique groups
    SplittedTable = cell(numGroups, 1);  % Cell array to store the resulting tables

    % Loop through each unique group and create a sub-table
    for groupIdx = 1:numGroups
        % Select the rows that belong to the current group
        SplittedTable{groupIdx} = Table(groupIndices == groupIdx, :);
    end
    end
    function [res, Q_eval] = Evaluate_AlignToReference(args)
    arguments
        args.OCV_table_Refence   % Reference OCV table
        args.OCV_Splittable      % Split OCV tables
        args.nOpt                % Number of optimization variables
        args.p_opt               % Optimization parameters (scaling & shift)
    end

    % Extract Scaling and Shift parameters
    Scaling = args.p_opt(1:args.nOpt);
    Shift = args.p_opt(args.nOpt+1:args.nOpt*2);

    % Identity matrix for optimization
    OptMat = eye(args.nOpt, args.nOpt);

    % Split Reference Table into Charging and Discharging
    Reference_Table = args.OCV_table_Refence;
    Reference_Table_ch = PreProcessOCVStepType.FilterTable(Reference_Table, ["ChDir"],0, "Ch");
    Reference_Table_dch = PreProcessOCVStepType.FilterTable(Reference_Table, ["ChDir"],0,"Dch");

    % Split OCV Tables into Charging and Discharging
    SplitTable = args.OCV_Splittable;
    nTables = size(SplitTable, 1);

    SplitTable_ch = cell(nTables, 1);
    SplitTable_dch = cell(nTables, 1);

    for i = 1:nTables
        SplitTable_ch{i} = PreProcessOCVStepType.FilterTable(SplitTable{i}, ["ChDir"],0, "Ch");
        SplitTable_dch{i} = PreProcessOCVStepType.FilterTable(SplitTable{i}, ["ChDir"],0, "Dch");
    end

    % Initialize Charge Boundaries
    max_Q_left_ch = min(Reference_Table_ch.Q);
    min_Q_right_ch = max(Reference_Table_ch.Q);
    
    max_Q_left_dch = min(Reference_Table_dch.Q);
    min_Q_right_dch = max(Reference_Table_dch.Q);

    % Compute Aligned Charge Boundaries for Charging
    splitTable_Q_ch = cell(nTables, 1);
    splitTable_U_ch = cell(nTables, 1);

    for i = 1:nTables
        splitTable_Q_ch{i} = ((OptMat(i, :) * Shift) + SplitTable_ch{i}.Q) .* (OptMat(i, :) * Scaling);
        splitTable_U_ch{i} = SplitTable_ch{i}.U;

        max_Q_left_ch = max(max_Q_left_ch, min(splitTable_Q_ch{i}));
        min_Q_right_ch = min(min_Q_right_ch, max(splitTable_Q_ch{i}));
    end

    % Compute Aligned Charge Boundaries for Discharging
    splitTable_Q_dch = cell(nTables, 1);
    splitTable_U_dch = cell(nTables, 1);

    for i = 1:nTables
        splitTable_Q_dch{i} = ((OptMat(i, :) * Shift) + SplitTable_dch{i}.Q) .* (OptMat(i, :) * Scaling);
        splitTable_U_dch{i} = SplitTable_dch{i}.U;

        max_Q_left_dch = max(max_Q_left_dch, min(splitTable_Q_dch{i}));
        min_Q_right_dch = min(min_Q_right_dch, max(splitTable_Q_dch{i}));
    end

    % Determine Final Charge Boundaries
    max_Q_left = max(max_Q_left_ch, max_Q_left_dch);
    min_Q_right = min(min_Q_right_ch, min_Q_right_dch);

    % Create Evaluation Points
    Q_eval = linspace(max_Q_left, min_Q_right, 100);

    % Compute Residuals (Difference between Reference & Aligned Values)
    res = [];
    for i = 1:nTables
        U_ref_ch = interp1(Reference_Table_ch.Q, Reference_Table_ch.U, Q_eval);
        U_align_ch = interp1(splitTable_Q_ch{i}, splitTable_U_ch{i}, Q_eval);
        
        U_ref_dch = interp1(Reference_Table_dch.Q, Reference_Table_dch.U, Q_eval);
        U_align_dch = interp1(splitTable_Q_dch{i}, splitTable_U_dch{i}, Q_eval);

        res = [res, U_ref_ch - U_align_ch, U_ref_dch - U_align_dch];
    end

end
function [OCV_ch_x_ident, U_ch_neu, U_dch_neu, S_ch_neu, S_dch_neu, Q_abs_total] = DetermineOCVandEnetropy(args)
    arguments
        args.pp_specs
        args.Q_left
        args.Q_right
        args.AlignedOCV
        args.Overlap_Capacity
        args.T_ref
        args.step
        args.projectpath
    end
    
    % -------------------- Filter and Split OCV Table by Temperature and Channel Direction --------------------
    % Filter OCV table by reference temperature
    OCV_table_T_ref = PreProcessOCVStepType.FilterTable(args.AlignedOCV, ["T"], 0, [args.T_ref]);
    
    % Filter by charging and discharging direction
    OCV_table_T_ref_ch = PreProcessOCVStepType.FilterTable( OCV_table_T_ref, ["ChDir"], 0, ["Ch"]);
    OCV_table_T_ref_dch = PreProcessOCVStepType.FilterTable(OCV_table_T_ref, ["ChDir"],0, ["Dch"]);
    
    % Split tables by Cell
    OCV_table_T_ref_ch_split = PreProcessOCVStepType.SplitTable(OCV_table_T_ref_ch, ["Cell"]);
    OCV_table_T_ref_dch_split = PreProcessOCVStepType.SplitTable(OCV_table_T_ref_dch, ["Cell"]);

    % -------------------- Split Aligned OCV Table by Channel Direction --------------------
    OCV_table_ch = PreProcessOCVStepType.FilterTable(args.AlignedOCV,  ["ChDir"], 0, ["Ch"]);
    OCV_table_dch = PreProcessOCVStepType.FilterTable( args.AlignedOCV, ["ChDir"], 0, ["Dch"]);
    
    % Split tables by temperature
    OCV_table_ch_split = PreProcessOCVStepType.SplitTable( OCV_table_ch, ["T"]);
    OCV_table_dch_split = PreProcessOCVStepType.SplitTable(OCV_table_dch,  ["T"]);
    
    % -------------------- Define Nernst and Measurement Variables --------------------
    nernst_till_x = args.pp_specs.nernst_till;
    maesaurment_x_start = args.pp_specs.measurement_from;
    maesaurment_x_end = args.pp_specs.measurement_till;
    nernst_from_x = args.pp_specs.nernst_from;
    
    Nernst_left_ch_V0 = args.pp_specs.nernst_left_ch;
    Nernst_left_dch_V0 = args.pp_specs.nernst_left_dch;
    Nernst_right_ch_V0 = args.pp_specs.nernst_right_ch;
    Nernst_right_dch_V0 = args.pp_specs.nernst_right_dch;
    
    DOL_step = 0.01;
    OCV_ch_x_ident = [DOL_step:DOL_step:1-DOL_step];
    
    % Calculate Nernst Voltage for Left Side
    x_Nernst_left = [DOL_step:DOL_step:fix(nernst_till_x / DOL_step) * DOL_step];
    U_Nernst_left_ch = PreProcessOCVStepType.CalculateVoltage_withNernst('x', x_Nernst_left, 'T', args.T_ref, 'U_ref', Nernst_left_ch_V0);
    U_Nernst_left_dch = PreProcessOCVStepType.CalculateVoltage_withNernst('x', x_Nernst_left, 'T', args.T_ref, 'U_ref', Nernst_left_dch_V0);
    
    % Calculate Nernst Voltage for Right Side
    x_Nernst_right = [fix(nernst_from_x / DOL_step) * DOL_step:DOL_step:1 - DOL_step];
    U_Nernst_right_ch = PreProcessOCVStepType.CalculateVoltage_withNernst('x', x_Nernst_right, 'T', args.T_ref, 'U_ref', Nernst_right_ch_V0);
    U_Nernst_right_dch = PreProcessOCVStepType.CalculateVoltage_withNernst('x', x_Nernst_right, 'T', args.T_ref, 'U_ref', Nernst_right_dch_V0);
    
    % -------------------- Calculate Total Absorbed Capacity --------------------
    Q_abs_total = args.Overlap_Capacity / (maesaurment_x_end - maesaurment_x_start);
    
    % -------------------- Generate Measurement Data --------------------
    x_Measurment = [fix(maesaurment_x_start / DOL_step) * DOL_step:DOL_step:fix(maesaurment_x_end / DOL_step) * DOL_step]';
    Q_Measurment = [args.Q_right:(args.Q_left - args.Q_right) / (size(x_Measurment, 1) - 1):args.Q_left]';
    Q_step=(args.Q_left - args.Q_right) / (size(x_Measurment, 1) - 1);
    
    % Interpolate for Charging and Discharging (Reference)
    for i = 1:size(OCV_table_T_ref_ch_split, 1)
        U_Measurment_ref_ch_split(:, i) = spline(OCV_table_T_ref_ch_split{i}.Q, OCV_table_T_ref_ch_split{i}.U, Q_Measurment);
        U_Measurment_ref_dch_split(:, i) = spline(OCV_table_T_ref_dch_split{i}.Q, OCV_table_T_ref_dch_split{i}.U, Q_Measurment);
    end

    
    % -------------------- Calculate Entropy for Charging and Discharging --------------------
    for i = 1:size(OCV_table_ch_split, 1)
        % Split by Cell
        OCV_table_ch_split_split = PreProcessOCVStepType.SplitTable( OCV_table_ch_split{i}, ["Cell"]);
        OCV_table_dch_split_split = PreProcessOCVStepType.SplitTable( OCV_table_dch_split{i},  ["Cell"]);
        
        for j = 1:size(OCV_table_ch_split_split, 1)
            % Interpolate for Charging and Discharging (Per Cell)
            U_Measurment_ref_ch_split_split(:, j) = spline(OCV_table_ch_split_split{j}.Q, OCV_table_ch_split_split{j}.U, Q_Measurment);
            U_Measurment_ref_dch_split_split(:, j) = spline(OCV_table_dch_split_split{j}.Q, OCV_table_dch_split_split{j}.U, Q_Measurment);
        end
        
        % Take the mean voltage for each temperature
        U_Measurment_ch_T(:, i) = mean(U_Measurment_ref_ch_split_split, 2);
        U_Measurment_dch_T(:, i) = mean(U_Measurment_ref_dch_split_split, 2);
        
        % Store temperature values
        T_val_ch(1, i) = OCV_table_ch_split{i}.T(1);
        T_val_dch(1, i) = OCV_table_dch_split{i}.T(1);
    end
    
    % -------------------- Calculate Entropy from Polyfit --------------------
    for j = 1:size(U_Measurment_ch_T, 1)
        p_ch = polyfit(T_val_ch, U_Measurment_ch_T(j,:), 1);
        p_dch = polyfit(T_val_dch, U_Measurment_dch_T(j,:), 1);
        S_ch_measurment(j) = p_ch(1) * PhysicalConstants.F.Value;
        S_dch_measurment(j) = p_dch(1) * PhysicalConstants.F.Value;
    end
    
    % -------------------- Finalize Voltage and Entropy --------------------
    U_Measurment_ch = mean(U_Measurment_ref_ch_split, 2);
    U_Measurment_dch = mean(U_Measurment_ref_dch_split, 2);
    
    % Combine voltages and entropy for final output
    U_ch = [U_Nernst_left_ch; U_Measurment_ch; U_Nernst_right_ch'];
    U_dch = [U_Nernst_left_dch; U_Measurment_dch; U_Nernst_right_dch'];
    S_ch = [zeros(size(U_Nernst_left_dch, 2), 1); S_ch_measurment'; zeros(size(U_Nernst_right_dch, 2), 1)];
    S_dch = [zeros(size(U_Nernst_left_dch, 2), 1); S_dch_measurment'; zeros(size(U_Nernst_right_dch, 2), 1)];
    x = [x_Nernst_left'; x_Measurment; x_Nernst_right'];
    
    % -------------------- Interpolate --------------------
    x_neu = OCV_ch_x_ident;
    U_ch_neu = spline(x, U_ch, x_neu);
    U_dch_neu = spline(x, U_dch, x_neu);
    S_ch_neu = spline(x, S_ch, x_neu);
    S_dch_neu = spline(x, S_dch, x_neu);
    
    % -------------------- Plot Results --------------------

    colors_cold = winter(3);
    colors_hot =autumn(3);

    U_max = max([U_ch_neu,U_dch_neu]);
    U_min = min([U_ch_neu,U_dch_neu]);
    margin_u = (U_max-U_min)*0.2
    figure
    hold off
    rectangle('Position',[maesaurment_x_start,U_min-margin_u,maesaurment_x_end-maesaurment_x_start,U_max-U_min+2*margin_u],'FaceColor',[0.9 0.9 0.9],'LineStyle','none','HandleVisibility','on');
    text(maesaurment_x_start*1.3, U_max*1.05, 'measurment based','Color',[0.5 0.5 0.5])
        ylim([U_min-margin_u U_max+margin_u])
        hold on
    plot(x_neu, U_ch_neu, '-','Color',colors_hot(2,:),'LineWidth',1.5)

    plot(x_neu, U_dch_neu, '-','Color',colors_cold(2,:),'LineWidth',1.5)
    for i=1:size(OCV_table_ch_split,1)
        
    Q=OCV_table_ch_split{i}.Q;
    x=(-(Q-args.Q_right)).*(-DOL_step/Q_step)+maesaurment_x_start;
    U = OCV_table_ch_split{i}.U;
    if OCV_table_ch_split{i}.T(1)==args.T_ref
        plot(x,U,'x','MarkerEdgeColor',colors_hot(1,:),'MarkerSize',4)
    else
        plot(x,U,'o','MarkerEdgeColor',colors_hot(1,:),'MarkerSize',4)
    end
    end
    
    for i=1:size(OCV_table_dch_split,1)
    Q=OCV_table_dch_split{i}.Q;
    x=(-(Q-args.Q_right)).*(-DOL_step/Q_step)+maesaurment_x_start;
    U = OCV_table_dch_split{i}.U;
    if OCV_table_dch_split{i}.T(1)==args.T_ref
        plot(x,U,'x','MarkerEdgeColor',colors_cold(1,:),'MarkerSize',4)
    else
        plot(x,U,'o','MarkerEdgeColor',colors_cold(1,:),'MarkerSize',4)
    end
    end
    xline(nernst_till_x,':','LineWidth',2,'HandleVisibility','off')
    xline(nernst_from_x,':','LineWidth',2,'HandleVisibility','off')
    yline(Nernst_left_ch_V0,':','Color',colors_hot(2,:),'LineWidth',1.5,'HandleVisibility','off')
    yline(Nernst_right_ch_V0,':','Color',colors_hot(2,:),'LineWidth',1.5,'HandleVisibility','off')
    yline(Nernst_left_dch_V0,':','Color',colors_cold(2,:),'LineWidth',1.5,'HandleVisibility','off')
    yline(Nernst_right_dch_V0,':','Color',colors_cold(2,:),'LineWidth',1.5,'HandleVisibility','off')
    box on
    set(gca, 'Layer', 'top') 
    fontsize(14,'points')
    xlabel('Degree of lithation / - ')
    ylabel('Potential / V ')
    legend('delithiation','lithiation')



            % Store the whole figure handle in the Result.Figures cell array
            hFig1 = gcf;
            % Save the figure to a .fig file
            figFilePath = fullfile(args.projectpath,'/04_results', sprintf('%s_Figure%d.fig', args.step.Name, numel(args.step.Result.Figures) + 1));
            savefig(hFig1, figFilePath);

            % Store the file path in the Result.Figures cell array
            args.step.Result.Figures{end+1} = figFilePath;


    
    S_min = min([S_ch_neu,S_dch_neu]);
    S_max = max([S_ch_neu,S_dch_neu]);
    margin = (S_max-S_min)*0.1;

    figure
    hold off
    rectangle('Position',[maesaurment_x_start,S_min-margin,maesaurment_x_end-maesaurment_x_start,S_max-S_min+2*margin],'FaceColor',[0.9 0.9 0.9],'LineStyle','none','HandleVisibility','on');
    text(maesaurment_x_start*1.3, S_max*1.05, 'measurment based','Color',[0.5 0.5 0.5])
    
    ylim([S_min-margin S_max+margin])
    hold on
    plot(x_neu, S_ch_neu, '-','Color',colors_hot(2,:),'LineWidth',1.5)

    plot(x_neu, S_dch_neu,'-','Color',colors_cold(1,:),'LineWidth',1.5)

    xline(nernst_till_x,':','LineWidth',1.5)
    xline(nernst_from_x,':','LineWidth',1.5)
    % xline(maesaurment_x_start,'LineWidth',2)
    % xline(maesaurment_x_end,'LineWidth',2)
    box on
    set(gca, 'Layer', 'top') 
    fontsize(14,'points')
    xlabel('Degree of lithation / - ')
    ylabel('Entropy / J mol^{-1} K^{-1} ')
    legend('delithiation','lithiation')


            % Store the whole figure handle in the Result.Figures cell array
            hFig1 = gcf;
            % Save the figure to a .fig file
            figFilePath = fullfile(args.projectpath,'/04_results', sprintf('%s_Figure%d.fig', args.step.Name, numel(args.step.Result.Figures) + 1));
            savefig(hFig1, figFilePath);

            % Store the file path in the Result.Figures cell array
            args.step.Result.Figures{end+1} = figFilePath;

end
function U = CalculateVoltage_withNernst(args)
    arguments
        args.x
        args.T
        args.U_ref
    end
    % Convert temperature to Kelvin
    temperature_K = args.T + 273.16;

    % Constants
    gas_constant = PhysicalConstants.R.Value;  % Gas constant (J/mol·K)
    faraday_constant = PhysicalConstants.F.Value;  % Faraday's constant (C/mol)

    % Nernst equation: U = U_ref + (RT/F) * log((1-x)/x)
    voltage = args.U_ref + ((gas_constant * temperature_K) / faraday_constant) .* log((1 - args.x) ./ args.x);

    % Output the calculated voltage
    U = voltage;
end


    end
end

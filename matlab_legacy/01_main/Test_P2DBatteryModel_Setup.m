% Test_P2DBatteryModel_Setup.m
% Test script for setting up a P2DBatteryModel from JSON/struct configuration

% Load system parameters
sys_json = fileread(fullfile('06_parameters','system','P2DBatteryModel','PAT.json'));
config = jsondecode(sys_json);

% Load component parameters (updated paths and filenames)
anode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','anode.json'));
cathode_json = fileread(fullfile('06_parameters','component','P2DElectrodeComponent','cathode.json'));
separator_json = fileread(fullfile('06_parameters','component','P2DSeparatorComponent','separator.json'));
electrolyte_json = fileread(fullfile('06_parameters','component','P2DElectrolyteComponent','electrolyte.json'));

anode = jsondecode(anode_json);
cathode = jsondecode(cathode_json);
separator = jsondecode(separator_json);
electrolyte = jsondecode(electrolyte_json);

% Assemble config struct for P2DBatteryModel
%config = struct();
%config.SystemParameters = systemParams;
%config.Components = struct();
config.Components.NegativeElectrode = anode;
config.Components.PositiveElectrode = cathode;
config.Components.Separator = separator;
config.Components.Electrolyte =  electrolyte;

% Construct the battery model
battery = P2DBatteryModel(config);

disp('P2DBatteryModel successfully constructed.');
disp(battery);

classdef EISStep < TestStep
    % Electrochemical Impedance Spectroscopy step
    properties
        Amplitude      % Amplitude value (V or A)
        Mode           % 'galvanostatic' or 'potentiostatic'
        Frequencies    % Array of frequencies (Hz)
        FreqHighest    % Highest frequency (Hz)
        FreqLowest     % Lowest frequency (Hz)
        FrequenciesPerDecade % Number of frequencies per decade
    end
    methods
        function obj = EISStep(varargin)
            % Robustly split varargin into TestStep and EISStep properties
            teststep_fields = {'Name','EndCriteria','LogConfig','FixedStepNumber','TickLabel'};
            teststep_args = {};
            eisstep_args = {};
            k = 1;
            while k <= length(varargin)
                key = varargin{k};
                val = varargin{k+1};
                if any(strcmp(key, teststep_fields))
                    teststep_args = [teststep_args key val];
                elseif isprop(EISStep, key)
                    eisstep_args = [eisstep_args key val];
                else
                    warning('EISStep:UnknownProperty', 'Unknown property "%s" ignored.', key);
                end
                k = k + 2;
            end
            obj@TestStep(teststep_args{:});
            % Set EISStep-specific properties
            for k = 1:2:length(eisstep_args)
                obj.(eisstep_args{k}) = eisstep_args{k+1};
            end
            % If Frequencies is not set, generate based on FreqHighest, FreqLowest, FrequenciesPerDecade
            if isempty(obj.Frequencies) && ~isempty(obj.FreqHighest) && ~isempty(obj.FreqLowest) && ~isempty(obj.FrequenciesPerDecade)
                decades = log10(obj.FreqHighest) - log10(obj.FreqLowest);
                nFreqs = round(decades * obj.FrequenciesPerDecade) + 1;
                obj.Frequencies = logspace(log10(obj.FreqHighest), log10(obj.FreqLowest), nFreqs);
            end
        end
        function t = getType(obj)
            t = 'EIS';
        end
        function params = getExecutionParams(obj, ecsys)
            params.Type = 'EIS';
            params.Amplitude = obj.Amplitude;
            params.Mode = obj.Mode;
            params.Frequencies = obj.Frequencies;
            params.EndCriteria = obj.EndCriteria;
            params.LogConfig = obj.LogConfig;
        end
    end
end

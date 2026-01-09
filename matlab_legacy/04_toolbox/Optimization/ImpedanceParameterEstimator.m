classdef ImpedanceParameterEstimator
    % Static class for estimating model parameters by comparing simulation and experiment
    methods(Static)
        function [optParams, resHistory] = estimateParams(modelClass, paramInit, paramNames, experimentStep, testStep, x0, adaptorArgs, options)
            % modelClass: handle to model class (e.g., @TLMQModel)
            % paramInit: struct of initial parameter guesses
            % paramNames: cell array of parameter names to optimize
            % experimentStep: TestResultStep from experiment
            % testStep: EISStep for simulation (frequencies etc)
            % x0: initial state for model
            % adaptorArgs: cell array for BatteryAdaptor (Qref, upperV, lowerV)
            % options: optimset options for fminsearch/fminunc
            % Returns: optParams (struct), resHistory (vector)

            % Extract experimental impedance
            expData = experimentStep.Data;
            fExp = expData.Frequency_Hz;
            ZExp = expData.Impedance_R_Ohm + 1i*expData.Impedance_I_Ohm;

            % Objective function: returns sum of squared residuals
            function res = objFun(pVec)
                % Update parameter struct
                params = paramInit;
                for k = 1:numel(paramNames)
                    params.(paramNames{k}) = pVec(k);
                end
                % Create model and adaptor
                model = modelClass(params, x0);
                adaptor = BatteryAdaptor(model, adaptorArgs{:});
                % Simulate impedance
                [ReSim, ImSim] = adaptor.measureImpedance(fExp);
                ZSim = ReSim + 1i*ImSim;
                % Residual (sum of squared differences)
                res = sum(abs(ZSim - ZExp).^2);
            end

            % Initial parameter vector
            p0 = cellfun(@(n) paramInit.(n), paramNames);
            % Run optimization
            resHistory = [];
            if nargin < 8 || isempty(options)
                options = optimset('Display','iter');
            end
            % Use fminsearch for simplicity
            [pOpt, ~] = fminsearch(@(p)objFun(p), p0, options);
            % Return optimized parameters as struct
            optParams = paramInit;
            for k = 1:numel(paramNames)
                optParams.(paramNames{k}) = pOpt(k);
            end
        end
    end
end

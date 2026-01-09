classdef (Abstract) DynamicPDEModelBase < ModelBase
    % DynamicPDEModelBase: Base class for models with dynamic (time-dependent) PDEs
    % Inherits from ModelBase and adds interface for dynamic PDEs (e.g., for use with ODE/PDE solvers)
    % This class is designed for extension by specific dynamic PDE components.
    properties (Abstract)
        Equations
        PDEs % struct or containers.Map of PDEWithAssembler objects, one per PDE in the component
    end
    methods (Abstract)
        x0 = getInitialState(obj)
        dx = dxdt(obj, t, x, u)
    end
    methods
        function [nParams, nEquations, nPDEs] = processConfigStruct(obj, config)
            % Recursively process config struct and set obj.Parameters, obj.Equations, obj.Variables, obj.PDEs
            if isempty(obj.Parameters), obj.Parameters = struct(); end
            if isempty(obj.Equations), obj.Equations = struct(); end
            if isempty(obj.Variables), obj.Variables = struct(); end
            if isempty(obj.PDEs), obj.PDEs = struct(); end
            if isempty(obj.PhysicalConstants), obj.PhysicalConstants = struct(); end
            nParams = 0; nEquations = 0; nPDEs = 0;
            fields = fieldnames(config);
            for i = 1:numel(fields)
                key = fields{i};
                entry = config.(key);
                if isstruct(entry) && isfield(entry, 'Type')
                    switch entry.Type
                        case 'const'
                            obj.Parameters.(key) = entry.Value;
                            nParams = nParams + 1;
                        case 'PDEEquation'
                            if isfield(entry, 'Args')
                                obj.processConfigStruct(entry.Args);
                            end
                            found = false;
                            eqObj = [];
                            try
                                eqFun = str2func(['P2DPDEEquationLibrary.' entry.Name]);
                                if nargin(eqFun) == 0
                                    eqObj = eqFun();
                                else
                                    eqObj = eqFun();
                                end
                                found = true;
                            catch
                            end
                            if ~found
                                error('Function %s not found in P2DPDEEquationLibrary.', entry.Name);
                            end
                            if ~isfield(obj.PDEs, key)
                                key
                                obj.PDEs.(key) = PDEWithAssembler(eqObj);
                  
                                nPDEs = nPDEs + 1;
                            end
                            % Add PhysicalConstants if present
                            if isprop(eqObj, 'PhysicalConstants') && ~isempty(eqObj.PhysicalConstants)
                                pcList = eqObj.PhysicalConstants;
                                if ischar(pcList)
                                    pcList = {pcList};
                                end
                                for kpc = 1:numel(pcList)
                                    pcName = pcList{kpc};
                                    if ~isfield(obj.PhysicalConstants, pcName)
                                        % Try to get the value from PhysicalConstants property (case-insensitive)
                                        pcProps = properties(PhysicalConstants);
                                        matchIdx = find(strcmpi(pcProps, pcName), 1);
                                        if ~isempty(matchIdx)
                                            propName = pcProps{matchIdx};
                                            obj.PhysicalConstants.(pcName) = PhysicalConstants.(propName).Value;
                                        else
                                            error('Physical constant "%s" not found in PhysicalConstants.', pcName);
                                        end
                                    end
                                end
                            end
                            if isfield(entry, 'Args')
                                obj.processConfigStruct(entry.Args);
                            end
                            continue;
                        case 'Equation'
                            if isfield(entry, 'Args')
                                obj.processConfigStruct(entry.Args);
                            end
                            found = false;
                            eqObj = [];
                            if isfield(entry,'Expression')
                                eqObj=Equation(str2func(entry.Expression),entry.Variables',entry.Parameters',entry.Description',entry.EquationType,"",entry.PhysicalConstants')
                                test =1;
                                %Implement the equation as provided 
                            else
                                try
                                    eqFun=str2func(['P2DEquationLibrary.' entry.Name]);
                                    if nargin(eqFun) == 0
                                        eqObj = eqFun();
                                    else
                                        eqObj = eqFun();
                                    end
                                    found = true;
                                catch
                                end
                                if ~found
                                    error('Function %s not found in P2DEquationLibrary.', entry.Name);
                                end
                            end
                            if isa(eqObj, 'Equation')
                                obj.Equations.(key) = eqObj;
                                obj.Variables.(key) = eqObj.Expression;
                                nEquations = nEquations + 1;
                                % Add PhysicalConstants if present
                                if isprop(eqObj, 'PhysicalConstants') && ~isempty(eqObj.PhysicalConstants)
                                    pcList = eqObj.PhysicalConstants;
                                    if ischar(pcList)
                                        pcList = {pcList};
                                    end
                                    for kpc = 1:numel(pcList)
                                        pcName = pcList{kpc};
                                        if ~isfield(obj.PhysicalConstants, pcName)
                                            % Try to get the value from PhysicalConstants property (case-insensitive)
                                            pcProps = properties(PhysicalConstants);
                                            matchIdx = find(strcmpi(pcProps, pcName), 1);
                                            if ~isempty(matchIdx)
                                                propName = pcProps{matchIdx};
                                                obj.PhysicalConstants.(pcName) = PhysicalConstants.(propName).Value;
                                            else
                                                error('Physical constant "%s" not found in PhysicalConstants.', pcName);
                                            end
                                        end
                                    end
                                end
                            else
                                obj.Parameters.(key) = eqObj;
                                nParams = nParams + 1;
                            end                                   
                        otherwise                                               
                            % Ignore or handle other types as needed
                    end
                elseif isstruct(entry)
                    obj.processConfigStruct(entry);
                else
                    obj.Parameters.(key) = entry;
                    nParams = nParams + 1;
                end
            end
        end

    end
end

classdef Number
    % Number: Represents a physical or mathematical number with value, type, unit, name (LaTeX), and datatype
    properties
        Value      % Numeric or logical value
        Type       % Type/category (e.g., 'parameter', 'variable', 'constant')
        Unit       % String representing the unit (e.g., 'V', 'A', 'mol')
        Name       % Name in LaTeX notation (e.g., 'R', 'C_1', 'U_{ocv}')
        DataType   % Data type as string (e.g., 'double', 'bool', 'int')
    end
    methods
        function obj = Number(value, type, unit, name, datatype)
            if nargin > 0
                obj.Value = value;
                obj.Type = type;
                obj.Unit = unit;
                obj.Name = name;
                if nargin < 5
                    obj.DataType = class(value);
                else
                    obj.DataType = datatype;
                end
            end
        end
    end
end

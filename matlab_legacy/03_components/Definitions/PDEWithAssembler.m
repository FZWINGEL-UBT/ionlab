classdef PDEWithAssembler
    % PDEWithAssembler: Associates a PDE equation with its FV assembler
    properties
        Equation
        Assembler
    end
    methods
        function obj = PDEWithAssembler(equation)
            obj.Equation = equation;
            % Automatic assembler selection based on equation metadata
            if isfield(equation.Metadata, 'CoordinateSystem') && isfield(equation.Metadata, 'SystemType')
                coord = lower(equation.Metadata.CoordinateSystem);
                systype = lower(equation.Metadata.SystemType); % 'stationary' or 'dynamic'
                switch systype
                    case 'dynamic'
                        switch coord
                            case {'cartesian', 'cartesian1d', 'planar'}
                                obj.Assembler = FVAssemblerCartesian1D_Dynamic();
                            case {'spherical', 'spherical1d'}
                                obj.Assembler = FVAssemblerSpherical1D_Dynamic();
                            otherwise
                                error('Unknown coordinate system: %s', coord);
                        end
                    case 'stationary'
                        switch coord
                            case {'cartesian', 'cartesian1d', 'planar'}
                                obj.Assembler = FVAssemblerCartesian1D_Stationary();
                            case {'spherical', 'spherical1d'}
                                obj.Assembler = FVAssemblerSpherical1D_Stationary();
                            otherwise
                                error('Unknown coordinate system: %s', coord);
                        end
                    otherwise
                        error('Unknown SystemType: %s', systype);
                end
            else
                error('Equation metadata must specify both CoordinateSystem and SystemType');
            end
        end
    end
end

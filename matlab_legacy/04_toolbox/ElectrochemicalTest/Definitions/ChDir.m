%% class ChDir (Charge Direction)
% University Bayreuth - Methoden des Batteriemanagements
% 
% * Created by: 
% * Revised by:

%% Description
% Direction of the current flow


classdef ChDir < Simulink.IntEnumType
   
   enumeration
      UnDef  (0)    % Undefined
      Ch     (1)    % Charge
      Dch    (2)    % Discharge
   end % enumeration

end % classdef
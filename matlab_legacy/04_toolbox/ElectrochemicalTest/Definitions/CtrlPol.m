%% Class CtrlPol (Control Policy)
% Universität Bayreuth - Methoden des Batteriemanagements
%
% * Created by:
% * Revised by:

%% Description
% Enumeration of control procedures


classdef CtrlPol < Simulink.IntEnumType
   
   enumeration
      UnDef    (0)  % Undefined
      OC       (1)  % Open circuit
      CC       (2)  % Constant current
      CV       (3)  % Constant voltage
      T_Set    (4)  % Set ambient temperature
      Loop_Beg (5)  %TODO: Begin of loop
      Loop_End (6)  %TODO: End of loop
      EIS      (7)  %TODO:  Electrochemical Impedance Spectroscopy (Galvanostatic/Potentiostatic)
      Table    (8)  %TODO: Look-Up Table
      CYCV     (9)  %TODO: Cyclic voltametry
   end % enumeration
end % classdef
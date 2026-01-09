classdef Protocol
    properties
        ProtocolName string
        FeaturePointMap containers.Map
        FeaturePointPosition containers.Map
        FeaturePointType containers.Map
    end
    
    methods
        % Constructor: Initialize the FeaturePointMap
        function obj = Protocol(name)
            if nargin > 0
                obj.ProtocolName = name;
            else
                obj.ProtocolName = "Unnamed Protocol";
            end
            obj.FeaturePointMap = containers.Map('KeyType', 'char', 'ValueType', 'any'); 
            obj.FeaturePointPosition = containers.Map('KeyType', 'char', 'ValueType', 'any'); 
        end
        
        % Method to add a feature with its steps
        function obj = addFeature(obj, featureName, steps,position,type)
            obj.FeaturePointMap(featureName) = steps;
            obj.FeaturePointPosition(featureName) = position;
            obj.FeaturePointType(featureName) = type;
        end
        
        % Method to get steps for a specific feature
        function steps = getFeatureSteps(obj, featureName)
            if isKey(obj.FeaturePointMap, featureName)
                steps = obj.FeaturePointMap(featureName);
            else
                error("Feature '%s' not found.", featureName);
            end
        end
        
        % Method to get steps for a specific feature position
        function steps = getFeaturePosition(obj, featureName)
            if isKey(obj.FeaturePointPosition, featureName)
                steps = obj.FeaturePointPosition(featureName);
            else
                error("Feature '%s' not found.", featureName);
            end
        end

        % Method to get steps for a specific feature position
        function steps = getFeatureType(obj, featureName)
            if isKey(obj.FeaturePointType, featureName)
                steps = obj.FeaturePointType(featureName);
            else
                error("Feature '%s' not found.", featureName);
            end
        end
        
        % Method to list all features
        function featureList = listFeatures(obj)
            featureList = keys(obj.FeaturePointMap);
        end
    end
    
    % Static methods for predefined protocol objects
    methods (Static)
        function obj = OCV_V2()
            obj = Protocol("OCV_V2");
            obj = obj.addFeature("OCV", [39,45],'last','line');
        end
        
        function obj = standardProtocol2()
            obj = Protocol("Standard Protocol 2");
            obj = obj.addFeature("Charge", [5, 7, 8]);
            obj = obj.addFeature("Discharge", [2, 4, 6]);
        end
    end
end

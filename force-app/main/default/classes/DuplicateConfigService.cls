/**
 * @description Service class for managing duplicate detection configuration
 *              Provides cached access to Custom Metadata configurations
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class DuplicateConfigService {

    // Singleton pattern with lazy initialization
    private static DuplicateConfigService instance;

    // Cached configurations
    private Map<String, Duplicate_Detection_Config__mdt> configCache;
    private Map<String, List<Duplicate_Field_Mapping__mdt>> fieldMappingCache;

    /**
     * @description Private constructor for singleton pattern
     */
    private DuplicateConfigService() {
        this.configCache = new Map<String, Duplicate_Detection_Config__mdt>();
        this.fieldMappingCache = new Map<String, List<Duplicate_Field_Mapping__mdt>>();
        loadConfigurations();
    }

    /**
     * @description Get singleton instance
     * @return DuplicateConfigService instance
     */
    public static DuplicateConfigService getInstance() {
        if (instance == null) {
            instance = new DuplicateConfigService();
        }
        return instance;
    }

    /**
     * @description Load all configurations from Custom Metadata
     */
    @TestVisible
    private void loadConfigurations() {
        // Load detection configs
        List<Duplicate_Detection_Config__mdt> configs = [
            SELECT Id, DeveloperName, MasterLabel, Object_API_Name__c,
                   Is_Active__c, Confidence_Threshold__c,
                   Enable_Real_Time_Prevention__c, Max_Records_To_Scan__c,
                   Batch_Size__c
            FROM Duplicate_Detection_Config__mdt
            WHERE Is_Active__c = true
            WITH SECURITY_ENFORCED
        ];

        for (Duplicate_Detection_Config__mdt config : configs) {
            configCache.put(config.Object_API_Name__c.toLowerCase(), config);
        }

        // Load field mappings
        List<Duplicate_Field_Mapping__mdt> mappings = [
            SELECT Id, DeveloperName, MasterLabel, Detection_Config__c,
                   Detection_Config__r.Object_API_Name__c, Field_API_Name__c,
                   Weight__c, Match_Type__c, Is_Primary_Key__c, Merge_Strategy__c
            FROM Duplicate_Field_Mapping__mdt
            WITH SECURITY_ENFORCED
        ];

        for (Duplicate_Field_Mapping__mdt mapping : mappings) {
            String objectName = mapping.Detection_Config__r.Object_API_Name__c.toLowerCase();
            if (!fieldMappingCache.containsKey(objectName)) {
                fieldMappingCache.put(objectName, new List<Duplicate_Field_Mapping__mdt>());
            }
            fieldMappingCache.get(objectName).add(mapping);
        }
    }

    /**
     * @description Get configuration for a specific object
     * @param objectApiName API name of the object
     * @return Duplicate_Detection_Config__mdt configuration or null
     */
    public Duplicate_Detection_Config__mdt getConfig(String objectApiName) {
        if (String.isBlank(objectApiName)) {
            return null;
        }
        return configCache.get(objectApiName.toLowerCase());
    }

    /**
     * @description Get field mappings for a specific object
     * @param objectApiName API name of the object
     * @return List of field mappings
     */
    public List<Duplicate_Field_Mapping__mdt> getFieldMappings(String objectApiName) {
        if (String.isBlank(objectApiName)) {
            return new List<Duplicate_Field_Mapping__mdt>();
        }
        List<Duplicate_Field_Mapping__mdt> mappings = fieldMappingCache.get(objectApiName.toLowerCase());
        return mappings != null ? mappings : new List<Duplicate_Field_Mapping__mdt>();
    }

    /**
     * @description Check if duplicate detection is active for an object
     * @param objectApiName API name of the object
     * @return Boolean indicating if detection is active
     */
    public Boolean isDetectionActive(String objectApiName) {
        Duplicate_Detection_Config__mdt config = getConfig(objectApiName);
        return config != null && config.Is_Active__c;
    }

    /**
     * @description Check if real-time prevention is enabled for an object
     * @param objectApiName API name of the object
     * @return Boolean indicating if prevention is enabled
     */
    public Boolean isPreventionEnabled(String objectApiName) {
        Duplicate_Detection_Config__mdt config = getConfig(objectApiName);
        return config != null && config.Enable_Real_Time_Prevention__c;
    }

    /**
     * @description Get confidence threshold for an object
     * @param objectApiName API name of the object
     * @return Decimal confidence threshold (default 75)
     */
    public Decimal getConfidenceThreshold(String objectApiName) {
        Duplicate_Detection_Config__mdt config = getConfig(objectApiName);
        return config != null ? config.Confidence_Threshold__c : 75;
    }

    /**
     * @description Get all configured object names
     * @return Set of object API names
     */
    public Set<String> getConfiguredObjects() {
        return configCache.keySet();
    }

    /**
     * @description Clear cache and reload configurations (for testing)
     */
    @TestVisible
    private void refreshCache() {
        configCache.clear();
        fieldMappingCache.clear();
        loadConfigurations();
    }

    /**
     * @description Reset singleton instance (for testing)
     */
    @TestVisible
    private static void resetInstance() {
        instance = null;
    }
}

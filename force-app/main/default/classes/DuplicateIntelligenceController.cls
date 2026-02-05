/**
 * @description Controller class for the Duplicate Intelligence Dashboard LWC
 *              Provides data and actions for the UI
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class DuplicateIntelligenceController {

    /**
     * @description Dashboard statistics wrapper
     */
    public class DashboardStats {
        @AuraEnabled public Integer totalDuplicateSets { get; set; }
        @AuraEnabled public Integer highConfidenceCount { get; set; }
        @AuraEnabled public Integer mediumConfidenceCount { get; set; }
        @AuraEnabled public Integer lowConfidenceCount { get; set; }
        @AuraEnabled public Decimal averageConfidence { get; set; }
        @AuraEnabled public Integer totalRecordsAffected { get; set; }
        @AuraEnabled public List<ObjectStats> objectBreakdown { get; set; }

        public DashboardStats() {
            this.objectBreakdown = new List<ObjectStats>();
        }
    }

    /**
     * @description Per-object statistics
     */
    public class ObjectStats {
        @AuraEnabled public String objectName { get; set; }
        @AuraEnabled public String objectLabel { get; set; }
        @AuraEnabled public Integer duplicateCount { get; set; }
        @AuraEnabled public Boolean isActive { get; set; }
    }

    /**
     * @description Get dashboard statistics
     * @return DashboardStats containing overall statistics
     */
    @AuraEnabled(cacheable=true)
    public static DashboardStats getDashboardStats() {
        DashboardStats stats = new DashboardStats();

        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        Set<String> configuredObjects = configService.getConfiguredObjects();

        Integer totalSets = 0;
        Integer highCount = 0;
        Integer mediumCount = 0;
        Integer lowCount = 0;
        Integer totalRecords = 0;
        Decimal totalConfidence = 0;

        for (String objectName : configuredObjects) {
            Duplicate_Detection_Config__mdt config = configService.getConfig(objectName);

            ObjectStats objStats = new ObjectStats();
            objStats.objectName = objectName;
            objStats.isActive = config.Is_Active__c;

            // Get object label
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectName);
            if (sObjectType != null) {
                objStats.objectLabel = sObjectType.getDescribe().getLabel();
            } else {
                objStats.objectLabel = objectName;
            }

            // Scan for duplicates
            if (config.Is_Active__c) {
                List<DuplicateDetectionEngine.DuplicateSet> duplicates =
                    DuplicateDetectionEngine.scanAllRecords(objectName);

                objStats.duplicateCount = duplicates.size();
                totalSets += duplicates.size();

                for (DuplicateDetectionEngine.DuplicateSet dupSet : duplicates) {
                    totalRecords += dupSet.recordCount;
                    totalConfidence += dupSet.confidenceScore;

                    if (dupSet.confidenceScore >= 95) {
                        highCount++;
                    } else if (dupSet.confidenceScore >= 75) {
                        mediumCount++;
                    } else {
                        lowCount++;
                    }
                }
            }

            stats.objectBreakdown.add(objStats);
        }

        stats.totalDuplicateSets = totalSets;
        stats.highConfidenceCount = highCount;
        stats.mediumConfidenceCount = mediumCount;
        stats.lowConfidenceCount = lowCount;
        stats.totalRecordsAffected = totalRecords;
        stats.averageConfidence = totalSets > 0 ? (totalConfidence / totalSets).setScale(2) : 0;

        return stats;
    }

    /**
     * @description Get configured objects list
     * @return List of object configuration info
     */
    @AuraEnabled(cacheable=true)
    public static List<ObjectConfig> getConfiguredObjects() {
        List<ObjectConfig> configs = new List<ObjectConfig>();

        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        Set<String> configuredObjects = configService.getConfiguredObjects();

        for (String objectName : configuredObjects) {
            Duplicate_Detection_Config__mdt config = configService.getConfig(objectName);

            ObjectConfig objConfig = new ObjectConfig();
            objConfig.objectName = objectName;
            objConfig.isActive = config.Is_Active__c;
            objConfig.confidenceThreshold = config.Confidence_Threshold__c;
            objConfig.enableRealTimePrevention = config.Enable_Real_Time_Prevention__c;
            objConfig.maxRecordsToScan = Integer.valueOf(config.Max_Records_To_Scan__c);

            // Get object label
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectName);
            if (sObjectType != null) {
                objConfig.objectLabel = sObjectType.getDescribe().getLabel();
            } else {
                objConfig.objectLabel = objectName;
            }

            configs.add(objConfig);
        }

        return configs;
    }

    /**
     * @description Object configuration wrapper
     */
    public class ObjectConfig {
        @AuraEnabled public String objectName { get; set; }
        @AuraEnabled public String objectLabel { get; set; }
        @AuraEnabled public Boolean isActive { get; set; }
        @AuraEnabled public Decimal confidenceThreshold { get; set; }
        @AuraEnabled public Boolean enableRealTimePrevention { get; set; }
        @AuraEnabled public Integer maxRecordsToScan { get; set; }
    }

    /**
     * @description Scan specific object for duplicates using Hybrid AI detection
     * @param objectName API name of object to scan
     * @return List of duplicate sets found
     */
    @AuraEnabled
    public static List<DuplicateDetectionEngine.DuplicateSet> scanObject(String objectName) {
        if (String.isBlank(objectName)) {
            throw new AuraHandledException('Object name is required');
        }

        try {
            // Use Hybrid detection: algorithmic pre-filter + AI verification
            AIDetectionEngine.AIAnalysisResult result =
                AIDetectionEngine.detectDuplicatesHybrid(objectName, null);
            return result.duplicateSets;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Merge selected duplicate records
     * @param masterId ID of master record
     * @param duplicateIds List of duplicate IDs to merge
     * @return MergeResult containing outcome
     */
    @AuraEnabled
    public static MergeEngine.MergeResult mergeSelected(Id masterId, List<Id> duplicateIds) {
        if (masterId == null) {
            throw new AuraHandledException('Master record ID is required');
        }
        if (duplicateIds == null || duplicateIds.isEmpty()) {
            throw new AuraHandledException('At least one duplicate record ID is required');
        }

        try {
            return MergeEngine.mergeRecords(masterId, duplicateIds, new Map<String, Object>());
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Get duplicate details for a specific record using Hybrid AI detection
     * @param recordId ID of the record to check
     * @return List of duplicate sets for the record
     */
    @AuraEnabled
    public static List<DuplicateDetectionEngine.DuplicateSet> getRecordDuplicates(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Record ID is required');
        }

        try {
            String objectName = recordId.getSobjectType().getDescribe().getName();
            // Use Hybrid detection: algorithmic pre-filter + AI verification
            AIDetectionEngine.AIAnalysisResult result =
                AIDetectionEngine.detectDuplicatesHybrid(objectName, new Set<Id>{recordId});
            return result.duplicateSets;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}

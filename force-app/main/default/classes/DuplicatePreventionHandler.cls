/**
 * @description Handler class for real-time duplicate prevention
 *              Called by triggers on configured objects
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class DuplicatePreventionHandler {

    // Recursion prevention
    private static Set<String> processedTriggerContexts = new Set<String>();

    /**
     * @description Check for duplicates on insert
     * @param newRecords List of records being inserted
     * @param objectName API name of the object
     */
    public static void checkDuplicatesOnInsert(List<SObject> newRecords, String objectName) {
        // Check if prevention is enabled
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        if (!configService.isPreventionEnabled(objectName)) {
            return;
        }

        // Prevent recursion
        String contextKey = 'INSERT_' + objectName + '_' + Trigger.operationType;
        if (processedTriggerContexts.contains(contextKey)) {
            return;
        }
        processedTriggerContexts.add(contextKey);

        try {
            checkForDuplicates(newRecords, objectName, true);
        } finally {
            processedTriggerContexts.remove(contextKey);
        }
    }

    /**
     * @description Check for duplicates on update
     * @param newRecords List of new record values
     * @param oldRecordsMap Map of old record values
     * @param objectName API name of the object
     */
    public static void checkDuplicatesOnUpdate(
        List<SObject> newRecords,
        Map<Id, SObject> oldRecordsMap,
        String objectName
    ) {
        // Check if prevention is enabled
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        if (!configService.isPreventionEnabled(objectName)) {
            return;
        }

        // Prevent recursion
        String contextKey = 'UPDATE_' + objectName + '_' + Trigger.operationType;
        if (processedTriggerContexts.contains(contextKey)) {
            return;
        }
        processedTriggerContexts.add(contextKey);

        try {
            // Filter to only records with changed key fields
            List<SObject> changedRecords = filterChangedRecords(newRecords, oldRecordsMap, objectName);
            if (!changedRecords.isEmpty()) {
                checkForDuplicates(changedRecords, objectName, false);
            }
        } finally {
            processedTriggerContexts.remove(contextKey);
        }
    }

    /**
     * @description Filter records where key fields have changed
     */
    private static List<SObject> filterChangedRecords(
        List<SObject> newRecords,
        Map<Id, SObject> oldRecordsMap,
        String objectName
    ) {
        List<SObject> changedRecords = new List<SObject>();

        // Get field mappings to check
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        List<Duplicate_Field_Mapping__mdt> fieldMappings = configService.getFieldMappings(objectName);

        for (SObject newRecord : newRecords) {
            SObject oldRecord = oldRecordsMap.get(newRecord.Id);

            for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
                String fieldName = mapping.Field_API_Name__c;
                Object newValue = newRecord.get(fieldName);
                Object oldValue = oldRecord.get(fieldName);

                if (newValue != oldValue) {
                    changedRecords.add(newRecord);
                    break;
                }
            }
        }

        return changedRecords;
    }

    /**
     * @description Main duplicate checking logic
     */
    private static void checkForDuplicates(List<SObject> records, String objectName, Boolean isInsert) {
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        Duplicate_Detection_Config__mdt config = configService.getConfig(objectName);
        List<Duplicate_Field_Mapping__mdt> fieldMappings = configService.getFieldMappings(objectName);

        if (config == null || fieldMappings.isEmpty()) {
            return;
        }

        Decimal threshold = config.Confidence_Threshold__c;

        // Get existing records to compare against
        Set<Id> recordIds = new Set<Id>();
        for (SObject record : records) {
            if (record.Id != null) {
                recordIds.add(record.Id);
            }
        }

        List<SObject> existingRecords = queryExistingRecords(objectName, recordIds, fieldMappings, config);

        // Check each incoming record against existing records
        for (SObject newRecord : records) {
            for (SObject existingRecord : existingRecords) {
                // Skip self-comparison
                if (newRecord.Id != null && newRecord.Id == existingRecord.Id) {
                    continue;
                }

                // Calculate match score
                Decimal matchScore = calculateMatchScore(newRecord, existingRecord, fieldMappings);

                if (matchScore >= threshold) {
                    String errorMsg = buildDuplicateErrorMessage(existingRecord, matchScore, objectName);
                    newRecord.addError(errorMsg);
                    break; // Stop checking after first duplicate found
                }
            }
        }
    }

    /**
     * @description Query existing records for comparison
     */
    private static List<SObject> queryExistingRecords(
        String objectName,
        Set<Id> excludeIds,
        List<Duplicate_Field_Mapping__mdt> fieldMappings,
        Duplicate_Detection_Config__mdt config
    ) {
        // Build field list
        Set<String> fields = new Set<String>{'Id', 'Name'};
        for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
            fields.add(String.escapeSingleQuotes(mapping.Field_API_Name__c));
        }

        // Build query - exclude current records to avoid self-match
        String query = 'SELECT ' + String.join(new List<String>(fields), ', ') +
                       ' FROM ' + String.escapeSingleQuotes(objectName);

        if (!excludeIds.isEmpty()) {
            query += ' WHERE Id NOT IN :excludeIds';
        }

        query += ' WITH SECURITY_ENFORCED';
        query += ' ORDER BY CreatedDate DESC';
        query += ' LIMIT ' + Integer.valueOf(config.Max_Records_To_Scan__c);

        return Database.query(query);
    }

    /**
     * @description Calculate match score between records
     */
    private static Decimal calculateMatchScore(
        SObject record1,
        SObject record2,
        List<Duplicate_Field_Mapping__mdt> fieldMappings
    ) {
        Decimal totalWeight = 0;
        Decimal weightedScore = 0;

        for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
            String fieldName = mapping.Field_API_Name__c;
            Object value1 = record1.get(fieldName);
            Object value2 = record2.get(fieldName);

            // Skip if both null
            if (value1 == null && value2 == null) {
                continue;
            }

            // If one is null, no match for this field
            if (value1 == null || value2 == null) {
                totalWeight += mapping.Weight__c;
                continue;
            }

            String strValue1 = String.valueOf(value1);
            String strValue2 = String.valueOf(value2);

            // Check for primary key exact match
            if (mapping.Is_Primary_Key__c &&
                strValue1.equalsIgnoreCase(strValue2)) {
                return 100; // Immediate match
            }

            // Calculate field score based on match type
            Decimal fieldScore = calculateFieldScore(strValue1, strValue2, mapping.Match_Type__c);
            weightedScore += fieldScore * mapping.Weight__c;
            totalWeight += mapping.Weight__c;
        }

        if (totalWeight > 0) {
            return (weightedScore / totalWeight).setScale(2);
        }

        return 0;
    }

    /**
     * @description Calculate score for individual field comparison
     */
    private static Decimal calculateFieldScore(String value1, String value2, String matchType) {
        if (String.isBlank(value1) || String.isBlank(value2)) {
            return 0;
        }

        // Normalize for comparison
        String norm1 = value1.toLowerCase().trim();
        String norm2 = value2.toLowerCase().trim();

        if (matchType == 'Exact') {
            return norm1.equals(norm2) ? 100 : 0;
        } else if (matchType == 'Fuzzy') {
            return DuplicateDetectionEngine.fuzzyMatch(norm1, norm2) ? 100 : 0;
        } else if (matchType == 'Normalized') {
            // Remove common variations
            norm1 = normalizeValue(norm1);
            norm2 = normalizeValue(norm2);
            return norm1.equals(norm2) ? 100 : (DuplicateDetectionEngine.fuzzyMatch(norm1, norm2) ? 85 : 0);
        }

        return norm1.equals(norm2) ? 100 : 0;
    }

    /**
     * @description Normalize value for comparison
     */
    private static String normalizeValue(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input.toLowerCase().trim();
        result = result.replaceAll('[^a-z0-9\\s]', '');
        result = result.replaceAll('\\s+', ' ').trim();

        return result;
    }

    /**
     * @description Build error message for duplicate detection
     */
    private static String buildDuplicateErrorMessage(
        SObject duplicateRecord,
        Decimal matchScore,
        String objectName
    ) {
        String recordName = '';
        if (duplicateRecord.get('Name') != null) {
            recordName = String.valueOf(duplicateRecord.get('Name'));
        }

        return 'Potential duplicate detected. A similar ' + objectName.toLowerCase() +
               ' record already exists' +
               (String.isNotBlank(recordName) ? ': "' + recordName + '"' : '') +
               ' (Match confidence: ' + matchScore.setScale(0) + '%). ' +
               'Record ID: ' + duplicateRecord.Id;
    }

    /**
     * @description Clear recursion prevention (for testing)
     */
    @TestVisible
    private static void clearProcessedContexts() {
        processedTriggerContexts.clear();
    }
}

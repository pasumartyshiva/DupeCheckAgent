/**
 * @description Engine for intelligently merging duplicate records
 *              Supports dynamic object types and configurable merge strategies
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class MergeEngine {

    // Supported standard objects for native merge
    private static final Set<String> MERGE_SUPPORTED_OBJECTS = new Set<String>{
        'Account', 'Contact', 'Lead', 'Case'
    };

    /**
     * @description Result wrapper for merge operations
     */
    public class MergeResult {
        @AuraEnabled public Id masterId { get; set; }
        @AuraEnabled public List<Id> duplicateIds { get; set; }
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String errorMessage { get; set; }
        @AuraEnabled public Integer relatedRecordsTransferred { get; set; }
        @AuraEnabled public Map<String, Object> mergedFieldValues { get; set; }

        public MergeResult() {
            this.duplicateIds = new List<Id>();
            this.success = false;
            this.relatedRecordsTransferred = 0;
            this.mergedFieldValues = new Map<String, Object>();
        }
    }

    /**
     * @description Options for controlling merge behavior
     */
    public class MergeOptions {
        public Boolean preserveOldestCreatedDate { get; set; }
        public Boolean transferRelatedRecords { get; set; }
        public Boolean createAuditLog { get; set; }
        public Map<String, String> fieldOverrides { get; set; }

        public MergeOptions() {
            this.preserveOldestCreatedDate = true;
            this.transferRelatedRecords = true;
            this.createAuditLog = true;
            this.fieldOverrides = new Map<String, String>();
        }
    }

    /**
     * @description Merge duplicate records into a master record
     * @param masterId ID of the record to keep as master
     * @param duplicateIds List of IDs to merge into master
     * @param options Map of merge options
     * @return MergeResult containing merge outcome
     */
    public static MergeResult mergeRecords(Id masterId, List<Id> duplicateIds, Map<String, Object> options) {
        MergeResult result = new MergeResult();
        result.masterId = masterId;
        result.duplicateIds = duplicateIds;

        try {
            // Validate inputs
            if (masterId == null) {
                throw new MergeException('Master record ID is required');
            }
            if (duplicateIds == null || duplicateIds.isEmpty()) {
                throw new MergeException('At least one duplicate record ID is required');
            }

            // Get object type
            String objectApiName = masterId.getSobjectType().getDescribe().getName();

            // Validate all IDs are of same type
            for (Id dupId : duplicateIds) {
                if (dupId.getSobjectType().getDescribe().getName() != objectApiName) {
                    throw new MergeException('All records must be of the same object type');
                }
            }

            // Parse merge options
            MergeOptions mergeOptions = parseMergeOptions(options);

            // Check if object supports native merge
            if (MERGE_SUPPORTED_OBJECTS.contains(objectApiName)) {
                result = performNativeMerge(masterId, duplicateIds, objectApiName, mergeOptions);
            } else {
                result = performCustomMerge(masterId, duplicateIds, objectApiName, mergeOptions);
            }

            result.success = true;

        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
        }

        return result;
    }

    /**
     * @description Parse merge options from generic map
     */
    private static MergeOptions parseMergeOptions(Map<String, Object> options) {
        MergeOptions mergeOptions = new MergeOptions();

        if (options == null) {
            return mergeOptions;
        }

        if (options.containsKey('preserveOldestCreatedDate')) {
            mergeOptions.preserveOldestCreatedDate = (Boolean)options.get('preserveOldestCreatedDate');
        }
        if (options.containsKey('transferRelatedRecords')) {
            mergeOptions.transferRelatedRecords = (Boolean)options.get('transferRelatedRecords');
        }
        if (options.containsKey('createAuditLog')) {
            mergeOptions.createAuditLog = (Boolean)options.get('createAuditLog');
        }
        if (options.containsKey('fieldOverrides')) {
            mergeOptions.fieldOverrides = (Map<String, String>)options.get('fieldOverrides');
        }

        return mergeOptions;
    }

    /**
     * @description Perform native Salesforce merge for supported objects
     */
    private static MergeResult performNativeMerge(
        Id masterId,
        List<Id> duplicateIds,
        String objectApiName,
        MergeOptions options
    ) {
        MergeResult result = new MergeResult();
        result.masterId = masterId;
        result.duplicateIds = duplicateIds;

        // Get field mappings for merge strategy
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        List<Duplicate_Field_Mapping__mdt> fieldMappings = configService.getFieldMappings(objectApiName);

        // Query all records
        Set<Id> allIds = new Set<Id>{masterId};
        allIds.addAll(duplicateIds);

        List<SObject> records = queryRecordsForMerge(objectApiName, allIds, fieldMappings);

        // Find master and duplicates
        SObject masterRecord = null;
        List<SObject> duplicateRecords = new List<SObject>();

        for (SObject record : records) {
            if (record.Id == masterId) {
                masterRecord = record;
            } else {
                duplicateRecords.add(record);
            }
        }

        if (masterRecord == null) {
            throw new MergeException('Master record not found');
        }

        // Apply intelligent field selection to master
        SObject mergedMaster = applyMergeStrategy(masterRecord, duplicateRecords, fieldMappings, options);

        // Perform merge based on object type
        switch on objectApiName {
            when 'Account' {
                mergeAccounts((Account)mergedMaster, duplicateRecords);
            }
            when 'Contact' {
                mergeContacts((Contact)mergedMaster, duplicateRecords);
            }
            when 'Lead' {
                mergeLeads((Lead)mergedMaster, duplicateRecords);
            }
            when 'Case' {
                mergeCases((Case)mergedMaster, duplicateRecords);
            }
            when else {
                throw new MergeException('Unsupported object type for native merge: ' + objectApiName);
            }
        }

        result.success = true;
        result.relatedRecordsTransferred = countRelatedRecords(objectApiName, allIds);
        result.mergedFieldValues = mergedMaster.getPopulatedFieldsAsMap();

        return result;
    }

    /**
     * @description Perform custom merge for non-standard objects
     */
    private static MergeResult performCustomMerge(
        Id masterId,
        List<Id> duplicateIds,
        String objectApiName,
        MergeOptions options
    ) {
        MergeResult result = new MergeResult();
        result.masterId = masterId;
        result.duplicateIds = duplicateIds;

        // Get field mappings
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        List<Duplicate_Field_Mapping__mdt> fieldMappings = configService.getFieldMappings(objectApiName);

        // Query all records
        Set<Id> allIds = new Set<Id>{masterId};
        allIds.addAll(duplicateIds);

        List<SObject> records = queryRecordsForMerge(objectApiName, allIds, fieldMappings);

        // Find master and duplicates
        SObject masterRecord = null;
        List<SObject> duplicateRecords = new List<SObject>();

        for (SObject record : records) {
            if (record.Id == masterId) {
                masterRecord = record;
            } else {
                duplicateRecords.add(record);
            }
        }

        if (masterRecord == null) {
            throw new MergeException('Master record not found');
        }

        // Apply intelligent field selection
        SObject mergedMaster = applyMergeStrategy(masterRecord, duplicateRecords, fieldMappings, options);

        // Use Savepoint for transaction safety
        Savepoint sp = Database.setSavepoint();

        try {
            // Update master with merged values
            update mergedMaster;

            // Transfer related records if configured
            Integer transferredCount = 0;
            if (options.transferRelatedRecords) {
                transferredCount = transferRelatedRecords(objectApiName, masterId, duplicateIds);
            }

            // Delete duplicate records
            delete duplicateRecords;

            result.success = true;
            result.relatedRecordsTransferred = transferredCount;
            result.mergedFieldValues = mergedMaster.getPopulatedFieldsAsMap();

        } catch (Exception e) {
            Database.rollback(sp);
            throw new MergeException('Merge failed: ' + e.getMessage());
        }

        return result;
    }

    /**
     * @description Apply merge strategy to combine field values
     */
    private static SObject applyMergeStrategy(
        SObject masterRecord,
        List<SObject> duplicateRecords,
        List<Duplicate_Field_Mapping__mdt> fieldMappings,
        MergeOptions options
    ) {
        // Clone master to avoid modifying original
        SObject result = masterRecord.clone(true, true, true, true);

        for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
            String fieldName = mapping.Field_API_Name__c;
            String strategy = mapping.Merge_Strategy__c;

            // Check for field override
            if (options.fieldOverrides != null && options.fieldOverrides.containsKey(fieldName)) {
                String overrideValue = options.fieldOverrides.get(fieldName);
                result.put(fieldName, overrideValue);
                continue;
            }

            // Apply strategy
            Object mergedValue = applyFieldStrategy(masterRecord, duplicateRecords, fieldName, strategy);
            if (mergedValue != null) {
                result.put(fieldName, mergedValue);
            }
        }

        return result;
    }

    /**
     * @description Apply specific merge strategy for a field
     */
    private static Object applyFieldStrategy(
        SObject masterRecord,
        List<SObject> duplicateRecords,
        String fieldName,
        String strategy
    ) {
        Object masterValue = masterRecord.get(fieldName);

        switch on strategy {
            when 'MasterWins' {
                return masterValue;
            }
            when 'MostRecent' {
                return getMostRecentValue(masterRecord, duplicateRecords, fieldName);
            }
            when 'MostComplete' {
                return getMostCompleteValue(masterRecord, duplicateRecords, fieldName);
            }
            when 'Concatenate' {
                return getConcatenatedValue(masterRecord, duplicateRecords, fieldName);
            }
            when else {
                return masterValue;
            }
        }
    }

    /**
     * @description Get value from most recently modified record
     */
    private static Object getMostRecentValue(
        SObject masterRecord,
        List<SObject> duplicateRecords,
        String fieldName
    ) {
        Datetime mostRecentDate = (Datetime)masterRecord.get('LastModifiedDate');
        Object mostRecentValue = masterRecord.get(fieldName);

        for (SObject record : duplicateRecords) {
            Datetime recordDate = (Datetime)record.get('LastModifiedDate');
            if (recordDate > mostRecentDate) {
                Object value = record.get(fieldName);
                if (value != null) {
                    mostRecentDate = recordDate;
                    mostRecentValue = value;
                }
            }
        }

        return mostRecentValue;
    }

    /**
     * @description Get most complete (longest/most filled) value
     */
    private static Object getMostCompleteValue(
        SObject masterRecord,
        List<SObject> duplicateRecords,
        String fieldName
    ) {
        Object bestValue = masterRecord.get(fieldName);
        Integer bestLength = getValueLength(bestValue);

        for (SObject record : duplicateRecords) {
            Object value = record.get(fieldName);
            Integer length = getValueLength(value);
            if (length > bestLength) {
                bestValue = value;
                bestLength = length;
            }
        }

        return bestValue;
    }

    /**
     * @description Get length/completeness of a value
     */
    private static Integer getValueLength(Object value) {
        if (value == null) {
            return 0;
        }
        return String.valueOf(value).length();
    }

    /**
     * @description Concatenate unique values from all records
     */
    private static Object getConcatenatedValue(
        SObject masterRecord,
        List<SObject> duplicateRecords,
        String fieldName
    ) {
        Set<String> uniqueValues = new Set<String>();

        Object masterValue = masterRecord.get(fieldName);
        if (masterValue != null) {
            uniqueValues.add(String.valueOf(masterValue));
        }

        for (SObject record : duplicateRecords) {
            Object value = record.get(fieldName);
            if (value != null) {
                uniqueValues.add(String.valueOf(value));
            }
        }

        return String.join(new List<String>(uniqueValues), '; ');
    }

    /**
     * @description Query records for merge with all necessary fields
     */
    private static List<SObject> queryRecordsForMerge(
        String objectApiName,
        Set<Id> recordIds,
        List<Duplicate_Field_Mapping__mdt> fieldMappings
    ) {
        // Build field list
        Set<String> fields = new Set<String>{'Id', 'CreatedDate', 'LastModifiedDate'};
        for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
            fields.add(String.escapeSingleQuotes(mapping.Field_API_Name__c));
        }

        // Build query
        String query = 'SELECT ' + String.join(new List<String>(fields), ', ') +
                       ' FROM ' + String.escapeSingleQuotes(objectApiName) +
                       ' WHERE Id IN :recordIds' +
                       ' WITH SECURITY_ENFORCED';

        return Database.query(query);
    }

    /**
     * @description Transfer related records to master (for custom objects)
     */
    private static Integer transferRelatedRecords(
        String objectApiName,
        Id masterId,
        List<Id> duplicateIds
    ) {
        Integer totalTransferred = 0;

        // Get child relationships
        Schema.DescribeSObjectResult describeResult = Schema.getGlobalDescribe()
            .get(objectApiName).getDescribe();

        for (Schema.ChildRelationship childRel : describeResult.getChildRelationships()) {
            String childField = childRel.getField().getDescribe().getName();
            String childObject = childRel.getChildSObject().getDescribe().getName();

            // Skip if not updateable
            if (!childRel.getField().getDescribe().isUpdateable()) {
                continue;
            }

            try {
                // Query child records
                String query = 'SELECT Id FROM ' + String.escapeSingleQuotes(childObject) +
                               ' WHERE ' + String.escapeSingleQuotes(childField) + ' IN :duplicateIds' +
                               ' WITH SECURITY_ENFORCED';

                List<SObject> childRecords = Database.query(query);

                // Update to point to master
                for (SObject child : childRecords) {
                    child.put(childField, masterId);
                }

                if (!childRecords.isEmpty()) {
                    update childRecords;
                    totalTransferred += childRecords.size();
                }
            } catch (Exception e) {
                // Log error but continue with other relationships
                System.debug(LoggingLevel.WARN, 'Failed to transfer ' + childObject + ': ' + e.getMessage());
            }
        }

        return totalTransferred;
    }

    /**
     * @description Count related records for result reporting
     */
    private static Integer countRelatedRecords(String objectApiName, Set<Id> recordIds) {
        // Simplified count - actual implementation would query child objects
        return 0;
    }

    // Native merge methods for supported objects

    private static void mergeAccounts(Account master, List<SObject> duplicates) {
        List<Account> accountDuplicates = new List<Account>();
        for (SObject dup : duplicates) {
            accountDuplicates.add((Account)dup);
        }
        Database.merge(master, accountDuplicates, false);
    }

    private static void mergeContacts(Contact master, List<SObject> duplicates) {
        List<Contact> contactDuplicates = new List<Contact>();
        for (SObject dup : duplicates) {
            contactDuplicates.add((Contact)dup);
        }
        Database.merge(master, contactDuplicates, false);
    }

    private static void mergeLeads(Lead master, List<SObject> duplicates) {
        List<Lead> leadDuplicates = new List<Lead>();
        for (SObject dup : duplicates) {
            leadDuplicates.add((Lead)dup);
        }
        Database.merge(master, leadDuplicates, false);
    }

    private static void mergeCases(Case master, List<SObject> duplicates) {
        List<Case> caseDuplicates = new List<Case>();
        for (SObject dup : duplicates) {
            caseDuplicates.add((Case)dup);
        }
        Database.merge(master, caseDuplicates, false);
    }

    /**
     * @description Custom exception for merge operations
     */
    public class MergeException extends Exception {}
}

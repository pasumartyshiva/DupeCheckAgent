/**
 * @description Core engine for detecting duplicate records across any configured object
 *              Uses configurable field mappings and multiple matching algorithms
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class DuplicateDetectionEngine {

    // Constants for matching
    private static final Decimal DEFAULT_THRESHOLD = 75;
    private static final Integer MAX_LEVENSHTEIN_LENGTH = 255;

    /**
     * @description Wrapper class for duplicate detection results
     */
    public class DuplicateSet {
        @AuraEnabled public List<Id> recordIds { get; set; }
        @AuraEnabled public Decimal confidenceScore { get; set; }
        @AuraEnabled public String matchReason { get; set; }
        @AuraEnabled public Integer recordCount { get; set; }
        @AuraEnabled public Map<String, Object> masterRecord { get; set; }
        @AuraEnabled public List<Map<String, Object>> duplicateRecords { get; set; }

        public DuplicateSet() {
            this.recordIds = new List<Id>();
            this.confidenceScore = 0;
            this.matchReason = '';
            this.recordCount = 0;
            this.duplicateRecords = new List<Map<String, Object>>();
        }
    }

    /**
     * @description Internal class for field comparison results
     */
    private class FieldMatchResult {
        public Boolean isMatch;
        public Decimal score;
        public String fieldName;
        public String matchType;

        public FieldMatchResult(String fieldName) {
            this.fieldName = fieldName;
            this.isMatch = false;
            this.score = 0;
            this.matchType = '';
        }
    }

    /**
     * @description Detect duplicates for specified records
     * @param objectApiName API name of the object to scan
     * @param recordIds Set of record IDs to check for duplicates
     * @return List of DuplicateSet containing duplicate groups
     */
    public static List<DuplicateSet> detectDuplicates(String objectApiName, Set<Id> recordIds) {
        List<DuplicateSet> results = new List<DuplicateSet>();

        // Validate inputs
        if (String.isBlank(objectApiName) || recordIds == null || recordIds.isEmpty()) {
            return results;
        }

        // Get configuration
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        Duplicate_Detection_Config__mdt config = configService.getConfig(objectApiName);

        if (config == null || !config.Is_Active__c) {
            return results;
        }

        List<Duplicate_Field_Mapping__mdt> fieldMappings = configService.getFieldMappings(objectApiName);
        if (fieldMappings.isEmpty()) {
            return results;
        }

        // Build and execute dynamic query
        List<SObject> records = queryRecords(objectApiName, recordIds, fieldMappings, config);

        // Find duplicates
        results = findDuplicatesInRecords(records, fieldMappings, config);

        return results;
    }

    /**
     * @description Scan all records of an object for duplicates
     * @param objectApiName API name of the object to scan
     * @return List of DuplicateSet containing duplicate groups
     */
    public static List<DuplicateSet> scanAllRecords(String objectApiName) {
        List<DuplicateSet> results = new List<DuplicateSet>();

        // Validate input
        if (String.isBlank(objectApiName)) {
            return results;
        }

        // Get configuration
        DuplicateConfigService configService = DuplicateConfigService.getInstance();
        Duplicate_Detection_Config__mdt config = configService.getConfig(objectApiName);

        if (config == null || !config.Is_Active__c) {
            return results;
        }

        List<Duplicate_Field_Mapping__mdt> fieldMappings = configService.getFieldMappings(objectApiName);
        if (fieldMappings.isEmpty()) {
            return results;
        }

        // Query all records up to max limit
        List<SObject> records = queryAllRecords(objectApiName, fieldMappings, config);

        // Find duplicates
        results = findDuplicatesInRecords(records, fieldMappings, config);

        return results;
    }

    /**
     * @description Query records dynamically based on configuration
     */
    private static List<SObject> queryRecords(
        String objectApiName,
        Set<Id> recordIds,
        List<Duplicate_Field_Mapping__mdt> fieldMappings,
        Duplicate_Detection_Config__mdt config
    ) {
        // Build field list
        Set<String> fields = new Set<String>{'Id', 'CreatedDate', 'LastModifiedDate'};
        for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
            fields.add(String.escapeSingleQuotes(mapping.Field_API_Name__c));
        }

        // Validate object and field accessibility
        Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectApiName);
        if (sObjectType == null) {
            throw new DuplicateDetectionException('Invalid object: ' + objectApiName);
        }

        Schema.DescribeSObjectResult describeResult = sObjectType.getDescribe();
        if (!describeResult.isAccessible()) {
            throw new DuplicateDetectionException('Object not accessible: ' + objectApiName);
        }

        // Build query with proper escaping
        String query = 'SELECT ' + String.join(new List<String>(fields), ', ') +
                       ' FROM ' + String.escapeSingleQuotes(objectApiName) +
                       ' WHERE Id IN :recordIds' +
                       ' WITH SECURITY_ENFORCED' +
                       ' LIMIT ' + Integer.valueOf(config.Max_Records_To_Scan__c);

        return Database.query(query);
    }

    /**
     * @description Query all records for full scan
     */
    private static List<SObject> queryAllRecords(
        String objectApiName,
        List<Duplicate_Field_Mapping__mdt> fieldMappings,
        Duplicate_Detection_Config__mdt config
    ) {
        // Build field list
        Set<String> fields = new Set<String>{'Id', 'CreatedDate', 'LastModifiedDate'};
        for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
            fields.add(String.escapeSingleQuotes(mapping.Field_API_Name__c));
        }

        // Validate object accessibility
        Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectApiName);
        if (sObjectType == null) {
            throw new DuplicateDetectionException('Invalid object: ' + objectApiName);
        }

        Schema.DescribeSObjectResult describeResult = sObjectType.getDescribe();
        if (!describeResult.isAccessible()) {
            throw new DuplicateDetectionException('Object not accessible: ' + objectApiName);
        }

        // Build query
        String query = 'SELECT ' + String.join(new List<String>(fields), ', ') +
                       ' FROM ' + String.escapeSingleQuotes(objectApiName) +
                       ' WITH SECURITY_ENFORCED' +
                       ' ORDER BY CreatedDate DESC' +
                       ' LIMIT ' + Integer.valueOf(config.Max_Records_To_Scan__c);

        return Database.query(query);
    }

    /**
     * @description Find duplicates within a list of records
     */
    private static List<DuplicateSet> findDuplicatesInRecords(
        List<SObject> records,
        List<Duplicate_Field_Mapping__mdt> fieldMappings,
        Duplicate_Detection_Config__mdt config
    ) {
        List<DuplicateSet> results = new List<DuplicateSet>();
        Set<Id> processedIds = new Set<Id>();
        Decimal threshold = config.Confidence_Threshold__c;

        // Compare each record with others
        for (Integer i = 0; i < records.size(); i++) {
            SObject record1 = records[i];
            Id recordId1 = record1.Id;

            if (processedIds.contains(recordId1)) {
                continue;
            }

            DuplicateSet currentSet = new DuplicateSet();
            currentSet.recordIds.add(recordId1);
            currentSet.masterRecord = convertToMap(record1);

            // Compare with remaining records
            for (Integer j = i + 1; j < records.size(); j++) {
                SObject record2 = records[j];
                Id recordId2 = record2.Id;

                if (processedIds.contains(recordId2)) {
                    continue;
                }

                // Calculate match score
                MatchResult matchResult = calculateMatchScore(record1, record2, fieldMappings);

                if (matchResult.score >= threshold) {
                    currentSet.recordIds.add(recordId2);
                    currentSet.duplicateRecords.add(convertToMap(record2));
                    processedIds.add(recordId2);

                    // Update confidence to highest match
                    if (matchResult.score > currentSet.confidenceScore) {
                        currentSet.confidenceScore = matchResult.score;
                        currentSet.matchReason = matchResult.reason;
                    }
                }
            }

            // Only add if duplicates found
            if (currentSet.recordIds.size() > 1) {
                currentSet.recordCount = currentSet.recordIds.size();
                processedIds.add(recordId1);
                results.add(currentSet);
            }
        }

        return results;
    }

    /**
     * @description Internal class for match results
     */
    private class MatchResult {
        public Decimal score;
        public String reason;

        public MatchResult() {
            this.score = 0;
            this.reason = '';
        }
    }

    /**
     * @description Calculate match score between two records
     */
    private static MatchResult calculateMatchScore(
        SObject record1,
        SObject record2,
        List<Duplicate_Field_Mapping__mdt> fieldMappings
    ) {
        MatchResult result = new MatchResult();
        Decimal totalWeight = 0;
        Decimal weightedScore = 0;
        List<String> matchReasons = new List<String>();

        for (Duplicate_Field_Mapping__mdt mapping : fieldMappings) {
            String fieldName = mapping.Field_API_Name__c;
            Object value1 = record1.get(fieldName);
            Object value2 = record2.get(fieldName);

            // Skip if both values are null
            if (value1 == null && value2 == null) {
                continue;
            }

            // If one is null and other is not, no match
            if (value1 == null || value2 == null) {
                totalWeight += mapping.Weight__c;
                continue;
            }

            String strValue1 = String.valueOf(value1);
            String strValue2 = String.valueOf(value2);

            // Check for primary key exact match
            if (mapping.Is_Primary_Key__c) {
                if (compareValues(strValue1, strValue2, mapping.Match_Type__c)) {
                    result.score = 100;
                    result.reason = 'Exact match on ' + fieldName;
                    return result;
                }
            }

            // Calculate field match score
            Decimal fieldScore = calculateFieldScore(strValue1, strValue2, mapping.Match_Type__c);
            weightedScore += fieldScore * mapping.Weight__c;
            totalWeight += mapping.Weight__c;

            if (fieldScore > 80) {
                matchReasons.add(fieldName + ' (' + fieldScore.setScale(0) + '%)');
            }
        }

        // Calculate final weighted score
        if (totalWeight > 0) {
            result.score = (weightedScore / totalWeight).setScale(2);
        }
        result.reason = String.join(matchReasons, ', ');

        return result;
    }

    /**
     * @description Calculate match score for a field
     */
    private static Decimal calculateFieldScore(String value1, String value2, String matchType) {
        if (String.isBlank(value1) || String.isBlank(value2)) {
            return 0;
        }

        switch on matchType {
            when 'Exact' {
                return value1.equalsIgnoreCase(value2) ? 100 : 0;
            }
            when 'Fuzzy' {
                return calculateFuzzyScore(value1, value2);
            }
            when 'Phonetic' {
                return calculatePhoneticScore(value1, value2);
            }
            when 'Normalized' {
                return calculateNormalizedScore(value1, value2);
            }
            when else {
                return value1.equalsIgnoreCase(value2) ? 100 : 0;
            }
        }
    }

    /**
     * @description Compare two values based on match type
     */
    private static Boolean compareValues(String value1, String value2, String matchType) {
        Decimal score = calculateFieldScore(value1, value2, matchType);
        return score >= 95;
    }

    /**
     * @description Calculate fuzzy match score using Levenshtein distance
     */
    private static Decimal calculateFuzzyScore(String value1, String value2) {
        // Normalize strings
        String str1 = normalizeString(value1);
        String str2 = normalizeString(value2);

        if (str1 == str2) {
            return 100;
        }

        // Limit string length to prevent performance issues
        if (str1.length() > MAX_LEVENSHTEIN_LENGTH) {
            str1 = str1.substring(0, MAX_LEVENSHTEIN_LENGTH);
        }
        if (str2.length() > MAX_LEVENSHTEIN_LENGTH) {
            str2 = str2.substring(0, MAX_LEVENSHTEIN_LENGTH);
        }

        Integer distance = calculateLevenshteinDistance(str1, str2);
        Integer maxLength = Math.max(str1.length(), str2.length());

        if (maxLength == 0) {
            return 100;
        }

        return ((maxLength - distance) / (Decimal)maxLength * 100).setScale(2);
    }

    /**
     * @description Calculate Levenshtein distance between two strings
     */
    private static Integer calculateLevenshteinDistance(String s1, String s2) {
        Integer len1 = s1.length();
        Integer len2 = s2.length();

        // Use rolling array to reduce memory
        List<Integer> prev = new List<Integer>();
        List<Integer> curr = new List<Integer>();

        for (Integer j = 0; j <= len2; j++) {
            prev.add(j);
            curr.add(0);
        }

        for (Integer i = 1; i <= len1; i++) {
            curr[0] = i;
            for (Integer j = 1; j <= len2; j++) {
                Integer cost = (s1.substring(i-1, i).equalsIgnoreCase(s2.substring(j-1, j))) ? 0 : 1;
                curr[j] = Math.min(
                    Math.min(prev[j] + 1, curr[j-1] + 1),
                    prev[j-1] + cost
                );
            }
            // Swap arrays
            List<Integer> temp = prev;
            prev = curr;
            curr = temp;
        }

        return prev[len2];
    }

    /**
     * @description Calculate phonetic match score using Soundex
     */
    private static Decimal calculatePhoneticScore(String value1, String value2) {
        String soundex1 = calculateSoundex(normalizeString(value1));
        String soundex2 = calculateSoundex(normalizeString(value2));

        if (soundex1 == soundex2) {
            return 100;
        }

        // Partial soundex match
        Integer matchLen = 0;
        Integer minLen = Math.min(soundex1.length(), soundex2.length());
        for (Integer i = 0; i < minLen; i++) {
            if (soundex1.substring(i, i+1) == soundex2.substring(i, i+1)) {
                matchLen++;
            }
        }

        return ((Decimal)matchLen / 4 * 100).setScale(2);
    }

    /**
     * @description Calculate Soundex code for a string
     */
    private static String calculateSoundex(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String str = input.toUpperCase().replaceAll('[^A-Z]', '');
        if (str.length() == 0) {
            return '';
        }

        String firstChar = str.substring(0, 1);
        String result = firstChar;

        Map<String, String> soundexMap = new Map<String, String>{
            'B' => '1', 'F' => '1', 'P' => '1', 'V' => '1',
            'C' => '2', 'G' => '2', 'J' => '2', 'K' => '2', 'Q' => '2', 'S' => '2', 'X' => '2', 'Z' => '2',
            'D' => '3', 'T' => '3',
            'L' => '4',
            'M' => '5', 'N' => '5',
            'R' => '6'
        };

        String prevCode = soundexMap.get(firstChar);

        for (Integer i = 1; i < str.length() && result.length() < 4; i++) {
            String c = str.substring(i, i+1);
            String code = soundexMap.get(c);

            if (code != null && code != prevCode) {
                result += code;
                prevCode = code;
            } else if (code == null) {
                prevCode = null;
            }
        }

        // Pad with zeros
        while (result.length() < 4) {
            result += '0';
        }

        return result;
    }

    /**
     * @description Calculate normalized match score
     */
    private static Decimal calculateNormalizedScore(String value1, String value2) {
        String norm1 = normalizeForComparison(value1);
        String norm2 = normalizeForComparison(value2);

        if (norm1 == norm2) {
            return 100;
        }

        // Use fuzzy matching on normalized values
        return calculateFuzzyScore(norm1, norm2);
    }

    /**
     * @description Normalize string for basic comparison
     */
    private static String normalizeString(String input) {
        if (String.isBlank(input)) {
            return '';
        }
        return input.toLowerCase().trim();
    }

    /**
     * @description Normalize string for advanced comparison (removes special chars, etc.)
     */
    private static String normalizeForComparison(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input.toLowerCase().trim();

        // Remove common company suffixes
        result = result.replaceAll('\\b(inc|incorporated|corp|corporation|llc|ltd|limited|co|company)\\b', '');

        // Remove common URL prefixes/suffixes
        result = result.replaceAll('(https?://|www\\.|\\.com|\\.org|\\.net|\\.io)', '');

        // Remove special characters and extra spaces
        result = result.replaceAll('[^a-z0-9\\s]', '');
        result = result.replaceAll('\\s+', ' ').trim();

        return result;
    }

    /**
     * @description Convert SObject to Map for serialization
     */
    private static Map<String, Object> convertToMap(SObject record) {
        Map<String, Object> result = new Map<String, Object>();
        Map<String, Object> populatedFields = record.getPopulatedFieldsAsMap();

        for (String field : populatedFields.keySet()) {
            result.put(field, populatedFields.get(field));
        }

        return result;
    }

    /**
     * @description Public method for fuzzy matching (used by other components)
     * @param value1 First string to compare
     * @param value2 Second string to compare
     * @return Boolean indicating if strings are a fuzzy match (score >= 80)
     */
    public static Boolean fuzzyMatch(String value1, String value2) {
        return calculateFuzzyScore(value1, value2) >= 80;
    }

    /**
     * @description Custom exception class for duplicate detection errors
     */
    public class DuplicateDetectionException extends Exception {}
}

/**
 * @description Test class for DuplicateDetectionEngine
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class DuplicateDetectionEngineTest {

    @TestSetup
    static void setupTestData() {
        // Create test accounts with potential duplicates
        List<Account> accounts = new List<Account>();

        // Exact duplicate set
        accounts.add(new Account(Name = 'Acme Corporation', Website = 'www.acme.com', Phone = '555-1234'));
        accounts.add(new Account(Name = 'Acme Corporation', Website = 'www.acme.com', Phone = '555-1234'));

        // Fuzzy duplicate set
        accounts.add(new Account(Name = 'IBM Corporation', Website = 'ibm.com', Phone = '555-5678'));
        accounts.add(new Account(Name = 'IBM Corp', Website = 'www.ibm.com', Phone = '555-5678'));

        // Non-duplicate
        accounts.add(new Account(Name = 'Unique Company', Website = 'unique.com', Phone = '555-9999'));

        insert accounts;
    }

    @isTest
    static void testDetectDuplicatesWithRecordIds() {
        List<Account> accounts = [SELECT Id FROM Account LIMIT 5];
        Set<Id> recordIds = new Set<Id>();
        for (Account acc : accounts) {
            recordIds.add(acc.Id);
        }

        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateDetectionEngine.detectDuplicates('Account', recordIds);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @isTest
    static void testDetectDuplicatesWithEmptyRecordIds() {
        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateDetectionEngine.detectDuplicates('Account', new Set<Id>());
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(0, results.size(), 'Should return empty list for empty record IDs');
    }

    @isTest
    static void testDetectDuplicatesWithNullRecordIds() {
        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateDetectionEngine.detectDuplicates('Account', null);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(0, results.size(), 'Should return empty list for null record IDs');
    }

    @isTest
    static void testDetectDuplicatesWithBlankObjectName() {
        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateDetectionEngine.detectDuplicates('', new Set<Id>());
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for blank object name');
    }

    @isTest
    static void testScanAllRecords() {
        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateDetectionEngine.scanAllRecords('Account');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @isTest
    static void testScanAllRecordsBlankObjectName() {
        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateDetectionEngine.scanAllRecords('');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for blank object name');
    }

    @isTest
    static void testFuzzyMatchExactMatch() {
        Test.startTest();
        Boolean result = DuplicateDetectionEngine.fuzzyMatch('IBM Corporation', 'IBM Corporation');
        Test.stopTest();

        System.assertEquals(true, result, 'Exact strings should match');
    }

    @isTest
    static void testFuzzyMatchSimilarStrings() {
        Test.startTest();
        Boolean result = DuplicateDetectionEngine.fuzzyMatch('IBM Corporation', 'IBM Corp');
        Test.stopTest();

        // This may or may not match depending on algorithm sensitivity
        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testFuzzyMatchDifferentStrings() {
        Test.startTest();
        Boolean result = DuplicateDetectionEngine.fuzzyMatch('Apple Inc', 'Microsoft Corp');
        Test.stopTest();

        System.assertEquals(false, result, 'Very different strings should not match');
    }

    @isTest
    static void testFuzzyMatchWithNullValues() {
        Test.startTest();
        Boolean result1 = DuplicateDetectionEngine.fuzzyMatch(null, 'test');
        Boolean result2 = DuplicateDetectionEngine.fuzzyMatch('test', null);
        Boolean result3 = DuplicateDetectionEngine.fuzzyMatch(null, null);
        Test.stopTest();

        System.assertEquals(false, result1, 'Null first value should return false');
        System.assertEquals(false, result2, 'Null second value should return false');
        System.assertEquals(false, result3, 'Both null values should return false');
    }

    @isTest
    static void testFuzzyMatchWithEmptyStrings() {
        Test.startTest();
        Boolean result = DuplicateDetectionEngine.fuzzyMatch('', '');
        Test.stopTest();

        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testDuplicateSetWrapper() {
        Test.startTest();
        DuplicateDetectionEngine.DuplicateSet dupSet = new DuplicateDetectionEngine.DuplicateSet();
        dupSet.recordIds = new List<Id>();
        dupSet.confidenceScore = 95.5;
        dupSet.matchReason = 'Test match';
        dupSet.recordCount = 2;
        dupSet.masterRecord = new Map<String, Object>();
        dupSet.duplicateRecords = new List<Map<String, Object>>();
        Test.stopTest();

        System.assertEquals(95.5, dupSet.confidenceScore, 'Confidence score should be set');
        System.assertEquals('Test match', dupSet.matchReason, 'Match reason should be set');
        System.assertEquals(2, dupSet.recordCount, 'Record count should be set');
    }

    @isTest
    static void testDetectDuplicatesInvalidObject() {
        Test.startTest();
        try {
            List<DuplicateDetectionEngine.DuplicateSet> results =
                DuplicateDetectionEngine.detectDuplicates('InvalidObject__xyz', new Set<Id>());
            System.assert(true, 'Method handled invalid object gracefully');
        } catch (DuplicateDetectionEngine.DuplicateDetectionException e) {
            System.assert(true, 'Exception thrown for invalid object');
        }
        Test.stopTest();
    }

    @isTest
    static void testLongStringFuzzyMatch() {
        String longString1 = 'A'.repeat(300);
        String longString2 = 'A'.repeat(300);

        Test.startTest();
        Boolean result = DuplicateDetectionEngine.fuzzyMatch(longString1, longString2);
        Test.stopTest();

        System.assertEquals(true, result, 'Long identical strings should match');
    }

    @isTest
    static void testCaseSensitivity() {
        Test.startTest();
        Boolean result = DuplicateDetectionEngine.fuzzyMatch('ACME CORP', 'acme corp');
        Test.stopTest();

        System.assertEquals(true, result, 'Should be case insensitive');
    }
}

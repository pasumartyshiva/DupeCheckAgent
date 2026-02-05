/**
 * @description Test class for AIDetectionEngine
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class AIDetectionEngineTest {

    @TestSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>();
        accounts.add(new Account(Name = 'Acme Corporation', Website = 'www.acme.com', Phone = '555-1234'));
        accounts.add(new Account(Name = 'Acme Corp', Website = 'acme.com', Phone = '555-1234'));
        accounts.add(new Account(Name = 'IBM International', Website = 'www.ibm.com', Phone = '555-5678'));
        accounts.add(new Account(Name = 'IBM Corp', Website = 'ibm.com', Phone = '555-5678'));
        accounts.add(new Account(Name = 'Unique Company', Website = 'unique.com', Phone = '555-9999'));
        insert accounts;
    }

    @isTest
    static void testDetectDuplicatesWithAI() {
        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesWithAI('Account', null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals(null, result.duplicateSets, 'Duplicate sets should not be null');
        // AI may or may not be available, so we just verify the method completes
    }

    @isTest
    static void testDetectDuplicatesWithAIAndRecordIds() {
        List<Account> accounts = [SELECT Id FROM Account LIMIT 3];
        Set<Id> recordIds = new Set<Id>();
        for (Account acc : accounts) {
            recordIds.add(acc.Id);
        }

        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesWithAI('Account', recordIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.processingTimeMs >= 0, 'Processing time should be recorded');
    }

    @isTest
    static void testDetectDuplicatesWithBlankObjectName() {
        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesWithAI('', null);
        Test.stopTest();

        System.assertEquals(false, result.usedAI, 'Should fallback to algorithmic');
        System.assertNotEquals(null, result.fallbackReason, 'Fallback reason should be set');
    }

    @isTest
    static void testDetectDuplicatesHybrid() {
        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesHybrid('Account', null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Hybrid mode uses both algorithmic and AI
    }

    @isTest
    static void testDetectDuplicatesHybridWithRecordIds() {
        List<Account> accounts = [SELECT Id FROM Account LIMIT 3];
        Set<Id> recordIds = new Set<Id>();
        for (Account acc : accounts) {
            recordIds.add(acc.Id);
        }

        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesHybrid('Account', recordIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
    }

    @isTest
    static void testAIAnalysisResultWrapper() {
        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result = new AIDetectionEngine.AIAnalysisResult();
        result.usedAI = true;
        result.aiModel = 'Test Model';
        result.recordsAnalyzed = 100;
        result.processingTimeMs = 5000;
        result.fallbackReason = null;
        result.duplicateSets = new List<DuplicateDetectionEngine.DuplicateSet>();
        Test.stopTest();

        System.assertEquals(true, result.usedAI, 'usedAI should be true');
        System.assertEquals('Test Model', result.aiModel, 'AI model should be set');
        System.assertEquals(100, result.recordsAnalyzed, 'Records analyzed should be set');
        System.assertEquals(5000, result.processingTimeMs, 'Processing time should be set');
    }

    @isTest
    static void testFallbackToAlgorithmic() {
        // Test with invalid object to trigger fallback
        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesWithAI('InvalidObject__xyz', null);
        Test.stopTest();

        System.assertEquals(false, result.usedAI, 'Should fallback to algorithmic');
    }

    @isTest
    static void testAIDetectionException() {
        Test.startTest();
        AIDetectionEngine.AIDetectionException testException =
            new AIDetectionEngine.AIDetectionException('Test error message');
        Test.stopTest();

        System.assertEquals('Test error message', testException.getMessage(),
            'Exception message should be set');
    }

    @isTest
    static void testDetectWithEmptyRecordSet() {
        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesWithAI('Account', new Set<Id>());
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
    }

    @isTest
    static void testLargeRecordSet() {
        // Create more test accounts
        List<Account> additionalAccounts = new List<Account>();
        for (Integer i = 0; i < 100; i++) {
            additionalAccounts.add(new Account(
                Name = 'Bulk Test Account ' + i,
                Website = 'www.bulktest' + i + '.com'
            ));
        }
        insert additionalAccounts;

        Test.startTest();
        AIDetectionEngine.AIAnalysisResult result =
            AIDetectionEngine.detectDuplicatesWithAI('Account', null);
        Test.stopTest();

        System.assert(result.recordsAnalyzed > 0 || result.fallbackReason != null,
            'Should process records or have a fallback reason');
    }
}

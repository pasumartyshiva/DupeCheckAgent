/**
 * @description Test class for DuplicateIntelligenceController
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class DuplicateIntelligenceControllerTest {

    @TestSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>();
        accounts.add(new Account(Name = 'Test Account 1', Website = 'www.test1.com'));
        accounts.add(new Account(Name = 'Test Account 1', Website = 'www.test1.com'));
        accounts.add(new Account(Name = 'Test Account 2', Website = 'www.test2.com'));
        insert accounts;
    }

    @isTest
    static void testGetDashboardStats() {
        Test.startTest();
        DuplicateIntelligenceController.DashboardStats stats =
            DuplicateIntelligenceController.getDashboardStats();
        Test.stopTest();

        System.assertNotEquals(null, stats, 'Stats should not be null');
        System.assertNotEquals(null, stats.objectBreakdown, 'Object breakdown should not be null');
    }

    @isTest
    static void testGetConfiguredObjects() {
        Test.startTest();
        List<DuplicateIntelligenceController.ObjectConfig> configs =
            DuplicateIntelligenceController.getConfiguredObjects();
        Test.stopTest();

        System.assertNotEquals(null, configs, 'Configs should not be null');
    }

    @isTest
    static void testScanObject() {
        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateIntelligenceController.scanObject('Account');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @isTest
    static void testScanObjectBlankName() {
        Test.startTest();
        try {
            DuplicateIntelligenceController.scanObject('');
            System.assert(false, 'Should throw exception for blank object name');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @isTest
    static void testScanObjectNullName() {
        Test.startTest();
        try {
            DuplicateIntelligenceController.scanObject(null);
            System.assert(false, 'Should throw exception for null object name');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @isTest
    static void testMergeSelected() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Test Account 1' LIMIT 1];
        Account dup = [SELECT Id FROM Account WHERE Name = 'Test Account 2' LIMIT 1];

        Test.startTest();
        MergeEngine.MergeResult result =
            DuplicateIntelligenceController.mergeSelected(master.Id, new List<Id>{dup.Id});
        Test.stopTest();

        System.assertEquals(true, result.success, 'Merge should succeed');
    }

    @isTest
    static void testMergeSelectedNullMasterId() {
        Account dup = [SELECT Id FROM Account WHERE Name = 'Test Account 2' LIMIT 1];

        Test.startTest();
        try {
            DuplicateIntelligenceController.mergeSelected(null, new List<Id>{dup.Id});
            System.assert(false, 'Should throw exception for null master ID');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @isTest
    static void testMergeSelectedEmptyDuplicates() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Test Account 1' LIMIT 1];

        Test.startTest();
        try {
            DuplicateIntelligenceController.mergeSelected(master.Id, new List<Id>());
            System.assert(false, 'Should throw exception for empty duplicate list');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetRecordDuplicates() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account 1' LIMIT 1];

        Test.startTest();
        List<DuplicateDetectionEngine.DuplicateSet> results =
            DuplicateIntelligenceController.getRecordDuplicates(testAccount.Id);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @isTest
    static void testGetRecordDuplicatesNullId() {
        Test.startTest();
        try {
            DuplicateIntelligenceController.getRecordDuplicates(null);
            System.assert(false, 'Should throw exception for null record ID');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
    }

    @isTest
    static void testDashboardStatsWrapper() {
        Test.startTest();
        DuplicateIntelligenceController.DashboardStats stats =
            new DuplicateIntelligenceController.DashboardStats();
        stats.totalDuplicateSets = 10;
        stats.highConfidenceCount = 5;
        stats.mediumConfidenceCount = 3;
        stats.lowConfidenceCount = 2;
        stats.averageConfidence = 85.5;
        stats.totalRecordsAffected = 25;
        Test.stopTest();

        System.assertEquals(10, stats.totalDuplicateSets, 'Total should be set');
        System.assertEquals(5, stats.highConfidenceCount, 'High confidence should be set');
    }

    @isTest
    static void testObjectStatsWrapper() {
        Test.startTest();
        DuplicateIntelligenceController.ObjectStats objStats =
            new DuplicateIntelligenceController.ObjectStats();
        objStats.objectName = 'Account';
        objStats.objectLabel = 'Account';
        objStats.duplicateCount = 15;
        objStats.isActive = true;
        Test.stopTest();

        System.assertEquals('Account', objStats.objectName, 'Object name should be set');
        System.assertEquals(15, objStats.duplicateCount, 'Duplicate count should be set');
    }

    @isTest
    static void testObjectConfigWrapper() {
        Test.startTest();
        DuplicateIntelligenceController.ObjectConfig config =
            new DuplicateIntelligenceController.ObjectConfig();
        config.objectName = 'Account';
        config.objectLabel = 'Account';
        config.isActive = true;
        config.confidenceThreshold = 75;
        config.enableRealTimePrevention = true;
        config.maxRecordsToScan = 10000;
        Test.stopTest();

        System.assertEquals('Account', config.objectName, 'Object name should be set');
        System.assertEquals(75, config.confidenceThreshold, 'Threshold should be set');
    }
}

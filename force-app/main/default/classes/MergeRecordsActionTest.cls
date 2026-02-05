/**
 * @description Test class for MergeRecordsAction
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class MergeRecordsActionTest {

    @TestSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>();
        accounts.add(new Account(Name = 'Master Account', Website = 'www.master.com'));
        accounts.add(new Account(Name = 'Duplicate Account', Website = 'www.duplicate.com'));
        insert accounts;
    }

    @isTest
    static void testMergeRecordsSuccess() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];
        Account dup = [SELECT Id FROM Account WHERE Name = 'Duplicate Account' LIMIT 1];

        MergeRecordsAction.Request request = new MergeRecordsAction.Request();
        request.masterId = master.Id;
        request.duplicateIds = new List<Id>{dup.Id};

        Test.startTest();
        List<MergeRecordsAction.Result> results =
            MergeRecordsAction.mergeRecords(new List<MergeRecordsAction.Request>{request});
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one result');
        System.assertEquals(true, results[0].success, 'Merge should succeed');
    }

    @isTest
    static void testMergeRecordsWithOptions() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];
        Account dup = [SELECT Id FROM Account WHERE Name = 'Duplicate Account' LIMIT 1];

        MergeRecordsAction.Request request = new MergeRecordsAction.Request();
        request.masterId = master.Id;
        request.duplicateIds = new List<Id>{dup.Id};
        request.preserveOldestCreatedDate = true;
        request.transferRelatedRecords = true;
        request.createAuditLog = true;

        Test.startTest();
        List<MergeRecordsAction.Result> results =
            MergeRecordsAction.mergeRecords(new List<MergeRecordsAction.Request>{request});
        Test.stopTest();

        System.assertEquals(true, results[0].success, 'Merge with options should succeed');
    }

    @isTest
    static void testMergeRecordsNullMasterId() {
        Account dup = [SELECT Id FROM Account WHERE Name = 'Duplicate Account' LIMIT 1];

        MergeRecordsAction.Request request = new MergeRecordsAction.Request();
        request.masterId = null;
        request.duplicateIds = new List<Id>{dup.Id};

        Test.startTest();
        List<MergeRecordsAction.Result> results =
            MergeRecordsAction.mergeRecords(new List<MergeRecordsAction.Request>{request});
        Test.stopTest();

        System.assertEquals(false, results[0].success, 'Should fail with null master ID');
        System.assertNotEquals(null, results[0].errorMessage, 'Error message should be set');
    }

    @isTest
    static void testMergeRecordsEmptyDuplicates() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];

        MergeRecordsAction.Request request = new MergeRecordsAction.Request();
        request.masterId = master.Id;
        request.duplicateIds = new List<Id>();

        Test.startTest();
        List<MergeRecordsAction.Result> results =
            MergeRecordsAction.mergeRecords(new List<MergeRecordsAction.Request>{request});
        Test.stopTest();

        System.assertEquals(false, results[0].success, 'Should fail with empty duplicate list');
    }

    @isTest
    static void testMergeRecordsNullDuplicates() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];

        MergeRecordsAction.Request request = new MergeRecordsAction.Request();
        request.masterId = master.Id;
        request.duplicateIds = null;

        Test.startTest();
        List<MergeRecordsAction.Result> results =
            MergeRecordsAction.mergeRecords(new List<MergeRecordsAction.Request>{request});
        Test.stopTest();

        System.assertEquals(false, results[0].success, 'Should fail with null duplicate list');
    }

    @isTest
    static void testResultWrapper() {
        Test.startTest();
        MergeRecordsAction.Result result = new MergeRecordsAction.Result();
        result.success = true;
        result.masterId = null;
        result.mergedCount = 3;
        result.relatedRecordsTransferred = 5;
        result.message = 'Test message';
        Test.stopTest();

        System.assertEquals(true, result.success, 'Success should be set');
        System.assertEquals(3, result.mergedCount, 'Merged count should be set');
        System.assertEquals(5, result.relatedRecordsTransferred, 'Related records should be set');
    }

    @isTest
    static void testRequestWrapper() {
        Test.startTest();
        MergeRecordsAction.Request request = new MergeRecordsAction.Request();
        request.masterId = null;
        request.duplicateIds = new List<Id>();
        request.preserveOldestCreatedDate = true;
        request.transferRelatedRecords = false;
        request.createAuditLog = true;
        Test.stopTest();

        System.assertEquals(true, request.preserveOldestCreatedDate, 'Option should be set');
        System.assertEquals(false, request.transferRelatedRecords, 'Option should be set');
    }
}

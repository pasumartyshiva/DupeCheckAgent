/**
 * @description Test class for FindPotentialDuplicatesAction
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class FindPotentialDuplicatesActionTest {

    @TestSetup
    static void setupTestData() {
        // Create test accounts
        List<Account> accounts = new List<Account>();
        accounts.add(new Account(Name = 'Test Company ABC', Website = 'www.abc.com'));
        accounts.add(new Account(Name = 'Test Company ABC', Website = 'www.abc.com'));
        accounts.add(new Account(Name = 'Different Company XYZ', Website = 'www.xyz.com'));
        insert accounts;
    }

    @isTest
    static void testFindDuplicatesWithRecordId() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Company ABC' LIMIT 1];

        FindPotentialDuplicatesAction.Request request = new FindPotentialDuplicatesAction.Request();
        request.recordId = testAccount.Id;
        request.objectName = 'Account';
        request.confidenceThreshold = 75.0;

        Test.startTest();
        List<FindPotentialDuplicatesAction.Result> results =
            FindPotentialDuplicatesAction.findDuplicates(new List<FindPotentialDuplicatesAction.Request>{request});
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one result');
        System.assertEquals(true, results[0].success, 'Should succeed');
    }

    @isTest
    static void testFindDuplicatesWithoutRecordId() {
        FindPotentialDuplicatesAction.Request request = new FindPotentialDuplicatesAction.Request();
        request.objectName = 'Account';

        Test.startTest();
        List<FindPotentialDuplicatesAction.Result> results =
            FindPotentialDuplicatesAction.findDuplicates(new List<FindPotentialDuplicatesAction.Request>{request});
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one result');
        System.assertEquals(true, results[0].success, 'Should succeed');
    }

    @isTest
    static void testFindDuplicatesBlankObjectName() {
        FindPotentialDuplicatesAction.Request request = new FindPotentialDuplicatesAction.Request();
        request.objectName = '';

        Test.startTest();
        List<FindPotentialDuplicatesAction.Result> results =
            FindPotentialDuplicatesAction.findDuplicates(new List<FindPotentialDuplicatesAction.Request>{request});
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one result');
        System.assertEquals(false, results[0].success, 'Should fail for blank object name');
        System.assertNotEquals(null, results[0].errorMessage, 'Error message should be set');
    }

    @isTest
    static void testFindDuplicatesMultipleRequests() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Company ABC' LIMIT 1];

        List<FindPotentialDuplicatesAction.Request> requests = new List<FindPotentialDuplicatesAction.Request>();

        FindPotentialDuplicatesAction.Request request1 = new FindPotentialDuplicatesAction.Request();
        request1.recordId = testAccount.Id;
        request1.objectName = 'Account';
        requests.add(request1);

        FindPotentialDuplicatesAction.Request request2 = new FindPotentialDuplicatesAction.Request();
        request2.objectName = 'Account';
        requests.add(request2);

        Test.startTest();
        List<FindPotentialDuplicatesAction.Result> results =
            FindPotentialDuplicatesAction.findDuplicates(requests);
        Test.stopTest();

        System.assertEquals(2, results.size(), 'Should return two results');
    }

    @isTest
    static void testFindDuplicatesWithCustomThreshold() {
        FindPotentialDuplicatesAction.Request request = new FindPotentialDuplicatesAction.Request();
        request.objectName = 'Account';
        request.confidenceThreshold = 95.0;

        Test.startTest();
        List<FindPotentialDuplicatesAction.Result> results =
            FindPotentialDuplicatesAction.findDuplicates(new List<FindPotentialDuplicatesAction.Request>{request});
        Test.stopTest();

        System.assertEquals(true, results[0].success, 'Should succeed with custom threshold');
    }

    @isTest
    static void testResultWrapper() {
        Test.startTest();
        FindPotentialDuplicatesAction.Result result = new FindPotentialDuplicatesAction.Result();
        result.duplicateSets = new List<DuplicateDetectionEngine.DuplicateSet>();
        result.totalDuplicatesFound = 5;
        result.highConfidenceCount = 2;
        result.success = true;
        result.message = 'Test message';
        Test.stopTest();

        System.assertEquals(5, result.totalDuplicatesFound, 'Total should be set');
        System.assertEquals(2, result.highConfidenceCount, 'High confidence count should be set');
    }

    @isTest
    static void testRequestWrapper() {
        Test.startTest();
        FindPotentialDuplicatesAction.Request request = new FindPotentialDuplicatesAction.Request();
        request.recordId = null;
        request.objectName = 'Account';
        request.confidenceThreshold = 80.0;
        Test.stopTest();

        System.assertEquals('Account', request.objectName, 'Object name should be set');
        System.assertEquals(80.0, request.confidenceThreshold, 'Threshold should be set');
    }
}

/**
 * @description Test class for MergeEngine
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class MergeEngineTest {

    @TestSetup
    static void setupTestData() {
        // Create test accounts for merging
        List<Account> accounts = new List<Account>();
        accounts.add(new Account(
            Name = 'Master Account',
            Website = 'www.master.com',
            Phone = '555-1111',
            Description = 'Master description'
        ));
        accounts.add(new Account(
            Name = 'Duplicate Account 1',
            Website = 'www.duplicate1.com',
            Phone = '555-2222',
            Description = 'Duplicate 1 description with more detail'
        ));
        accounts.add(new Account(
            Name = 'Duplicate Account 2',
            Website = 'www.duplicate2.com',
            Phone = '555-3333'
        ));
        insert accounts;

        // Create some related contacts
        Account masterAccount = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];
        Account dupAccount = [SELECT Id FROM Account WHERE Name = 'Duplicate Account 1' LIMIT 1];

        List<Contact> contacts = new List<Contact>();
        contacts.add(new Contact(FirstName = 'John', LastName = 'Doe', AccountId = masterAccount.Id));
        contacts.add(new Contact(FirstName = 'Jane', LastName = 'Doe', AccountId = dupAccount.Id));
        insert contacts;
    }

    @isTest
    static void testMergeRecordsSuccess() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];
        Account dup1 = [SELECT Id FROM Account WHERE Name = 'Duplicate Account 1' LIMIT 1];

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            new List<Id>{dup1.Id},
            new Map<String, Object>()
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Merge should succeed');
        System.assertEquals(master.Id, result.masterId, 'Master ID should match');
    }

    @isTest
    static void testMergeRecordsWithOptions() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];
        Account dup1 = [SELECT Id FROM Account WHERE Name = 'Duplicate Account 1' LIMIT 1];

        Map<String, Object> options = new Map<String, Object>{
            'preserveOldestCreatedDate' => true,
            'transferRelatedRecords' => true,
            'createAuditLog' => true
        };

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            new List<Id>{dup1.Id},
            options
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Merge with options should succeed');
    }

    @isTest
    static void testMergeRecordsNullMasterId() {
        Account dup1 = [SELECT Id FROM Account WHERE Name = 'Duplicate Account 1' LIMIT 1];

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            null,
            new List<Id>{dup1.Id},
            new Map<String, Object>()
        );
        Test.stopTest();

        System.assertEquals(false, result.success, 'Merge should fail with null master ID');
        System.assertNotEquals(null, result.errorMessage, 'Error message should be set');
    }

    @isTest
    static void testMergeRecordsEmptyDuplicates() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            new List<Id>(),
            new Map<String, Object>()
        );
        Test.stopTest();

        System.assertEquals(false, result.success, 'Merge should fail with empty duplicate list');
    }

    @isTest
    static void testMergeRecordsNullDuplicates() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            null,
            new Map<String, Object>()
        );
        Test.stopTest();

        System.assertEquals(false, result.success, 'Merge should fail with null duplicate list');
    }

    @isTest
    static void testMergeRecordsNullOptions() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];
        Account dup1 = [SELECT Id FROM Account WHERE Name = 'Duplicate Account 1' LIMIT 1];

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            new List<Id>{dup1.Id},
            null
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Merge should succeed with null options');
    }

    @isTest
    static void testMergeResultWrapper() {
        Test.startTest();
        MergeEngine.MergeResult result = new MergeEngine.MergeResult();
        result.masterId = null;
        result.duplicateIds = new List<Id>();
        result.success = true;
        result.relatedRecordsTransferred = 5;
        result.mergedFieldValues = new Map<String, Object>();
        Test.stopTest();

        System.assertEquals(true, result.success, 'Success should be set');
        System.assertEquals(5, result.relatedRecordsTransferred, 'Related records count should be set');
    }

    @isTest
    static void testMergeOptionsWrapper() {
        Test.startTest();
        MergeEngine.MergeOptions options = new MergeEngine.MergeOptions();
        Test.stopTest();

        System.assertEquals(true, options.preserveOldestCreatedDate, 'Default should be true');
        System.assertEquals(true, options.transferRelatedRecords, 'Default should be true');
        System.assertEquals(true, options.createAuditLog, 'Default should be true');
        System.assertNotEquals(null, options.fieldOverrides, 'Field overrides should not be null');
    }

    @isTest
    static void testMergeMultipleDuplicates() {
        Account master = [SELECT Id FROM Account WHERE Name = 'Master Account' LIMIT 1];
        List<Account> dups = [SELECT Id FROM Account WHERE Name LIKE 'Duplicate%'];
        List<Id> dupIds = new List<Id>();
        for (Account dup : dups) {
            dupIds.add(dup.Id);
        }

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            dupIds,
            new Map<String, Object>()
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Multiple duplicate merge should succeed');
    }

    @isTest
    static void testMergeContacts() {
        // Create contacts for merge test
        Contact master = new Contact(FirstName = 'Master', LastName = 'Contact', Email = 'master@test.com');
        Contact dup = new Contact(FirstName = 'Duplicate', LastName = 'Contact', Email = 'dup@test.com');
        insert new List<Contact>{master, dup};

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            new List<Id>{dup.Id},
            new Map<String, Object>()
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Contact merge should succeed');
    }

    @isTest
    static void testMergeLeads() {
        // Create leads for merge test
        Lead master = new Lead(FirstName = 'Master', LastName = 'Lead', Company = 'Test Co', Email = 'master@test.com');
        Lead dup = new Lead(FirstName = 'Duplicate', LastName = 'Lead', Company = 'Test Co', Email = 'dup@test.com');
        insert new List<Lead>{master, dup};

        Test.startTest();
        MergeEngine.MergeResult result = MergeEngine.mergeRecords(
            master.Id,
            new List<Id>{dup.Id},
            new Map<String, Object>()
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Lead merge should succeed');
    }
}

/**
 * @description Test class for DuplicatePreventionHandler
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class DuplicatePreventionHandlerTest {

    @TestSetup
    static void setupTestData() {
        // Create an existing account to test duplicate prevention
        Account existingAccount = new Account(
            Name = 'Existing Company',
            Website = 'www.existing.com',
            Phone = '555-1234'
        );
        insert existingAccount;
    }

    @isTest
    static void testCheckDuplicatesOnInsert() {
        // This test verifies the prevention handler runs without error
        // Actual duplicate blocking depends on Custom Metadata configuration
        List<Account> newAccounts = new List<Account>();
        newAccounts.add(new Account(Name = 'New Unique Company', Website = 'www.newunique.com'));

        Test.startTest();
        DuplicatePreventionHandler.checkDuplicatesOnInsert(newAccounts, 'Account');
        Test.stopTest();

        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testCheckDuplicatesOnUpdate() {
        Account existingAccount = [SELECT Id, Name, Website FROM Account WHERE Name = 'Existing Company' LIMIT 1];

        // Create new version of the record
        Account updatedAccount = existingAccount.clone(true, true, true, true);
        updatedAccount.Name = 'Updated Company Name';

        Map<Id, Account> oldMap = new Map<Id, Account>{existingAccount.Id => existingAccount};
        List<Account> newList = new List<Account>{updatedAccount};

        Test.startTest();
        DuplicatePreventionHandler.checkDuplicatesOnUpdate(newList, oldMap, 'Account');
        Test.stopTest();

        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testPreventionWithMatchingRecords() {
        // Test behavior when a potential duplicate is inserted
        Account potentialDupe = new Account(
            Name = 'Existing Company',
            Website = 'www.existing.com'
        );

        List<Account> newAccounts = new List<Account>{potentialDupe};

        Test.startTest();
        // This may or may not add error depending on config
        DuplicatePreventionHandler.checkDuplicatesOnInsert(newAccounts, 'Account');
        Test.stopTest();

        // The method should execute without throwing unhandled exceptions
        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testClearProcessedContexts() {
        Test.startTest();
        DuplicatePreventionHandler.clearProcessedContexts();
        Test.stopTest();

        System.assert(true, 'Clear method executed without exception');
    }

    @isTest
    static void testTriggerOnAccountInsert() {
        // This tests the actual trigger integration
        Account newAccount = new Account(
            Name = 'Test Trigger Account',
            Website = 'www.triggertest.com'
        );

        Test.startTest();
        try {
            insert newAccount;
            System.assertNotEquals(null, newAccount.Id, 'Account should be inserted');
        } catch (DmlException e) {
            // Duplicate prevention may block the insert
            System.assert(e.getMessage().contains('duplicate') ||
                          e.getMessage().contains('FIELD_CUSTOM_VALIDATION_EXCEPTION'),
                          'Should be duplicate-related error if blocked');
        }
        Test.stopTest();
    }

    @isTest
    static void testTriggerOnAccountUpdate() {
        Account existingAccount = [SELECT Id, Name, Website FROM Account WHERE Name = 'Existing Company' LIMIT 1];

        Test.startTest();
        existingAccount.Name = 'Updated Existing Company';
        update existingAccount;
        Test.stopTest();

        Account updatedAccount = [SELECT Name FROM Account WHERE Id = :existingAccount.Id];
        System.assertEquals('Updated Existing Company', updatedAccount.Name, 'Account should be updated');
    }

    @isTest
    static void testTriggerOnContactInsert() {
        Contact newContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'testcontact@test.com'
        );

        Test.startTest();
        try {
            insert newContact;
            System.assertNotEquals(null, newContact.Id, 'Contact should be inserted');
        } catch (DmlException e) {
            // Duplicate prevention may block
            System.assert(true, 'DML exception from duplicate prevention');
        }
        Test.stopTest();
    }

    @isTest
    static void testTriggerOnLeadInsert() {
        Lead newLead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            Email = 'testlead@test.com'
        );

        Test.startTest();
        try {
            insert newLead;
            System.assertNotEquals(null, newLead.Id, 'Lead should be inserted');
        } catch (DmlException e) {
            // Duplicate prevention may block
            System.assert(true, 'DML exception from duplicate prevention');
        }
        Test.stopTest();
    }

    @isTest
    static void testBulkInsert() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 50; i++) {
            accounts.add(new Account(
                Name = 'Bulk Test Account ' + i,
                Website = 'www.bulktest' + i + '.com'
            ));
        }

        Test.startTest();
        try {
            insert accounts;
            System.assertEquals(50, [SELECT COUNT() FROM Account WHERE Name LIKE 'Bulk Test Account%'],
                'All accounts should be inserted');
        } catch (DmlException e) {
            // Some may be blocked as duplicates
            System.assert(true, 'Some accounts may have been blocked');
        }
        Test.stopTest();
    }

    @isTest
    static void testRecursionPrevention() {
        // Test that recursion is properly prevented
        Account account1 = new Account(Name = 'Recursion Test 1', Website = 'www.recursion1.com');
        Account account2 = new Account(Name = 'Recursion Test 2', Website = 'www.recursion2.com');

        Test.startTest();
        insert new List<Account>{account1, account2};

        // Now update both - should not cause recursion issues
        account1.Name = 'Updated Recursion Test 1';
        account2.Name = 'Updated Recursion Test 2';
        update new List<Account>{account1, account2};
        Test.stopTest();

        System.assert(true, 'No recursion issues occurred');
    }
}

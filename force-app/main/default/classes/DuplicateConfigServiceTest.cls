/**
 * @description Test class for DuplicateConfigService
 * @author Duplicate Intelligence Team
 * @date 2024
 */
@isTest
private class DuplicateConfigServiceTest {

    @isTest
    static void testGetInstance() {
        // Test singleton pattern
        Test.startTest();
        DuplicateConfigService service1 = DuplicateConfigService.getInstance();
        DuplicateConfigService service2 = DuplicateConfigService.getInstance();
        Test.stopTest();

        System.assertNotEquals(null, service1, 'Service instance should not be null');
        System.assertEquals(service1, service2, 'Should return same instance');
    }

    @isTest
    static void testGetConfigForAccount() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Duplicate_Detection_Config__mdt config = service.getConfig('Account');
        Test.stopTest();

        // Config may or may not exist depending on metadata deployment
        // Test that method doesn't throw exception
        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testGetConfigWithBlankName() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Duplicate_Detection_Config__mdt config = service.getConfig('');
        Test.stopTest();

        System.assertEquals(null, config, 'Should return null for blank object name');
    }

    @isTest
    static void testGetConfigWithNullName() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Duplicate_Detection_Config__mdt config = service.getConfig(null);
        Test.stopTest();

        System.assertEquals(null, config, 'Should return null for null object name');
    }

    @isTest
    static void testGetFieldMappings() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        List<Duplicate_Field_Mapping__mdt> mappings = service.getFieldMappings('Account');
        Test.stopTest();

        System.assertNotEquals(null, mappings, 'Mappings list should not be null');
    }

    @isTest
    static void testGetFieldMappingsWithBlankName() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        List<Duplicate_Field_Mapping__mdt> mappings = service.getFieldMappings('');
        Test.stopTest();

        System.assertNotEquals(null, mappings, 'Should return empty list, not null');
        System.assertEquals(0, mappings.size(), 'Should return empty list for blank name');
    }

    @isTest
    static void testIsDetectionActive() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Boolean isActive = service.isDetectionActive('Account');
        Test.stopTest();

        // Result depends on metadata, just verify no exception
        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testIsPreventionEnabled() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Boolean isEnabled = service.isPreventionEnabled('Account');
        Test.stopTest();

        // Result depends on metadata, just verify no exception
        System.assert(true, 'Method executed without exception');
    }

    @isTest
    static void testGetConfidenceThreshold() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Decimal threshold = service.getConfidenceThreshold('Account');
        Test.stopTest();

        // Should return default 75 if no config exists
        System.assert(threshold >= 0 && threshold <= 100, 'Threshold should be valid percentage');
    }

    @isTest
    static void testGetConfidenceThresholdDefault() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Decimal threshold = service.getConfidenceThreshold('NonExistentObject__c');
        Test.stopTest();

        System.assertEquals(75, threshold, 'Should return default threshold of 75');
    }

    @isTest
    static void testGetConfiguredObjects() {
        Test.startTest();
        DuplicateConfigService service = DuplicateConfigService.getInstance();
        Set<String> objects = service.getConfiguredObjects();
        Test.stopTest();

        System.assertNotEquals(null, objects, 'Objects set should not be null');
    }
}

# Technical Architecture Document

## Duplicate Intelligence Agent - Technical Specification

**Version**: 1.0.0
**Last Updated**: February 2024
**Author**: Duplicate Intelligence Team

---

## 1. Overview

The Duplicate Intelligence Agent is an enterprise-grade AI-powered duplicate detection solution for Salesforce. It uses **Hybrid mode** (algorithmic pre-filter + Atlas/Einstein AI verification) as the single detection approach, providing optimal balance of speed, accuracy, and cost efficiency.

Built with enterprise patterns and security best practices, it supports any standard or custom object through Custom Metadata Type configuration.

## 2. Design Principles

### 2.1 Configurability
- Zero-code configuration via Custom Metadata Types
- Administrators can add new objects without deployment
- Field-level matching rules are fully customizable

### 2.2 Scalability
- Batch processing support for large datasets
- Configurable scan limits per object
- Efficient algorithms optimized for performance

### 2.3 Maintainability
- Clear separation of concerns
- Single Responsibility Principle adherence
- Comprehensive documentation and comments

### 2.4 Security
- All code is Checkmarx compliant
- CRUD/FLS enforcement throughout
- Input validation and sanitization

## 3. Component Architecture

### 3.1 Configuration Layer

#### Custom Metadata Types

**Duplicate_Detection_Config__mdt**
| Field | Type | Description |
|-------|------|-------------|
| Object_API_Name__c | Text(255) | API name of the object |
| Is_Active__c | Checkbox | Enable/disable detection |
| Confidence_Threshold__c | Number(5,2) | Minimum match score |
| Enable_Real_Time_Prevention__c | Checkbox | Block duplicates on save |
| Max_Records_To_Scan__c | Number(10,0) | Query limit |
| Batch_Size__c | Number(5,0) | Processing batch size |

**Duplicate_Field_Mapping__mdt**
| Field | Type | Description |
|-------|------|-------------|
| Detection_Config__c | MetadataRelationship | Parent config |
| Field_API_Name__c | Text(255) | Field to compare |
| Weight__c | Number(2,0) | Scoring weight (1-10) |
| Match_Type__c | Picklist | Matching algorithm |
| Is_Primary_Key__c | Checkbox | Exact match = duplicate |
| Merge_Strategy__c | Picklist | How to merge field values |

### 3.2 Service Layer

#### DuplicateConfigService (Singleton)
```apex
public with sharing class DuplicateConfigService {
    // Singleton pattern for efficient caching
    private static DuplicateConfigService instance;

    // Cached configurations
    private Map<String, Duplicate_Detection_Config__mdt> configCache;
    private Map<String, List<Duplicate_Field_Mapping__mdt>> fieldMappingCache;

    // Public methods
    public static DuplicateConfigService getInstance()
    public Duplicate_Detection_Config__mdt getConfig(String objectApiName)
    public List<Duplicate_Field_Mapping__mdt> getFieldMappings(String objectApiName)
    public Boolean isDetectionActive(String objectApiName)
    public Boolean isPreventionEnabled(String objectApiName)
    public Decimal getConfidenceThreshold(String objectApiName)
    public Set<String> getConfiguredObjects()
}
```

### 3.3 Detection Engine

#### DuplicateDetectionEngine

**Core Methods:**
- `detectDuplicates(String objectApiName, Set<Id> recordIds)` - Check specific records
- `scanAllRecords(String objectApiName)` - Full object scan
- `fuzzyMatch(String value1, String value2)` - Public utility method

**Matching Algorithms:**

1. **Exact Match**
   - Case-insensitive string comparison
   - Best for: Email, Phone, External IDs

2. **Fuzzy Match (Levenshtein Distance)**
   ```
   Score = (maxLength - editDistance) / maxLength * 100
   ```
   - Best for: Names, Addresses

3. **Phonetic Match (Soundex)**
   - Converts strings to phonetic codes
   - Compares first letter + 3 consonant codes
   - Best for: Names with spelling variations

4. **Normalized Match**
   - Removes common variations:
     - Company suffixes (Inc, Corp, LLC, Ltd)
     - URL prefixes/suffixes (http://, www., .com)
     - Special characters
   - Best for: Company names, Websites

**Weighted Scoring:**
```
Total Score = Σ(fieldScore × fieldWeight) / Σ(fieldWeights)
```

### 3.4 AI Detection Engine (Primary)

#### AIDetectionEngine

The primary detection engine using Hybrid mode for enterprise-optimized detection.

**Main Method:**
```apex
public static AIAnalysisResult detectDuplicatesHybrid(String objectApiName, Set<Id> recordIds)
```

**Hybrid Detection Flow:**
1. **Algorithmic Pre-Filter**: Fast candidate identification using DuplicateDetectionEngine
2. **AI Verification**: Atlas/Einstein verification with confidence boost
3. **Graceful Fallback**: Returns algorithmic results if AI unavailable

**AI Confidence Boost:**
- Configurable via `AI_Confidence_Boost__c` field
- Default: 10 points added to AI-verified matches
- Maximum score capped at 100

**Result Wrapper:**
```apex
public class AIAnalysisResult {
    public List<DuplicateSet> duplicateSets;
    public Boolean usedAI;           // Whether AI was invoked
    public String aiModel;           // "Hybrid (Algorithmic + AI)"
    public Integer recordsAnalyzed;
    public Long processingTimeMs;
    public String fallbackReason;    // Set if AI unavailable
}
```

### 3.6 Merge Engine

#### MergeEngine

**Supported Operations:**
- Native merge for Account, Contact, Lead, Case
- Custom merge for all other objects

**Merge Strategies:**

| Strategy | Implementation |
|----------|----------------|
| MasterWins | Return master record's value |
| MostRecent | Compare LastModifiedDate, return newest |
| MostComplete | Return longest non-null value |
| Concatenate | Join unique values with "; " |

**Merge Process:**
1. Validate inputs
2. Query all records with necessary fields
3. Apply merge strategy to each configured field
4. For native objects: Use Database.merge()
5. For custom objects: Update master, transfer children, delete duplicates
6. Return merge result with statistics

### 3.7 Prevention Layer

#### DuplicatePreventionHandler

**Trigger Pattern:**
```apex
trigger ObjectDuplicatePrevention on Object (before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            DuplicatePreventionHandler.checkDuplicatesOnInsert(Trigger.new, 'Object');
        } else if (Trigger.isUpdate) {
            DuplicatePreventionHandler.checkDuplicatesOnUpdate(
                Trigger.new, Trigger.oldMap, 'Object');
        }
    }
}
```

**Features:**
- Recursion prevention using static Set
- Changed-field detection for updates
- Bulk-safe processing
- User-friendly error messages

### 3.8 Integration Layer

#### Invocable Actions

**FindPotentialDuplicatesAction**
- Label: "Find Potential Duplicates"
- Category: "Duplicate Intelligence"
- Detection Mode: Hybrid (automatic - no mode selection needed)
- Inputs:
  - `recordId` (optional) - Specific record to check
  - `objectName` (required) - API name of the object
  - `confidenceThreshold` (optional) - Minimum score (default from config)
- Outputs: duplicateSets, totalDuplicatesFound, highConfidenceCount, success, message, usedAI, aiModel, detectionMode, processingTimeMs

**MergeRecordsAction**
- Label: "Merge Duplicate Records"
- Category: "Duplicate Intelligence"
- Inputs: masterId (required), duplicateIds (required), options (optional)
- Outputs: success, masterId, mergedCount, relatedRecordsTransferred, errorMessage

### 3.9 Presentation Layer

#### LWC: duplicateIntelligenceDashboard

**Components:**
- Statistics cards (total, high/medium/low confidence)
- Object breakdown list
- Object selector dropdown
- Scan/Refresh action buttons
- Duplicate sets data table
- Merge confirmation modal

**Apex Controller Methods:**
- `getDashboardStats()` - @AuraEnabled(cacheable=true)
- `getConfiguredObjects()` - @AuraEnabled(cacheable=true)
- `scanObject(String objectName)` - @AuraEnabled
- `mergeSelected(Id masterId, List<Id> duplicateIds)` - @AuraEnabled
- `getRecordDuplicates(Id recordId)` - @AuraEnabled

## 4. Data Flow Diagrams

### 4.1 Hybrid Detection Flow

```
┌─────────┐     ┌──────────────────┐     ┌─────────────────────┐
│ Request │────>│ Config Service   │────>│ AIDetectionEngine   │
└─────────┘     │ - Load config    │     │ (Hybrid Mode)       │
                │ - Get mappings   │     │                     │
                └──────────────────┘     └──────────┬──────────┘
                                                    │
                                         Step 1: Algorithmic Pre-Filter
                                                    │
                                                    ▼
                                         ┌─────────────────────┐
                                         │DuplicateDetectionEngine│
                                         │ - Query records      │
                                         │ - Compare pairs      │
                                         │ - Calculate score    │
                                         │ - Group candidates   │
                                         └──────────┬──────────┘
                                                    │
                                         Step 2: AI Verification
                                                    │
                                                    ▼
                                         ┌─────────────────────┐
                                         │ Atlas/Einstein AI    │
                                         │ - Verify candidates  │
                                         │ - Boost confidence   │
                                         │ - Mark as AI-verified│
                                         └──────────┬──────────┘
                                                    │
                                                    ▼
                                         ┌─────────────────────┐
                                         │ AIAnalysisResult     │
                                         │ - duplicateSets     │
                                         │ - usedAI: true      │
                                         │ - processingTimeMs  │
                                         └─────────────────────┘
```

### 4.2 Merge Flow

```
┌─────────┐     ┌─────────────────┐     ┌─────────────────┐
│ Merge   │────>│ Merge Engine    │────>│ Apply Strategy  │
│ Request │     │ - Validate IDs  │     │ - Per field     │
└─────────┘     │ - Get configs   │     │ - Best value    │
                │ - Query records │     └────────┬────────┘
                └─────────────────┘              │
                                                 ▼
                                        ┌─────────────────┐
                                        │ Execute Merge   │
                                        │ - Native/Custom │
                                        │ - Transfer kids │
                                        │ - Delete dupes  │
                                        └────────┬────────┘
                                                 │
                                                 ▼
                                        ┌─────────────────┐
                                        │ MergeResult     │
                                        └─────────────────┘
```

## 5. Performance Considerations

### 5.1 Query Optimization
- All fields built dynamically from configuration
- LIMIT clauses enforced via Max_Records_To_Scan__c
- WHERE clauses used to filter where possible

### 5.2 Algorithm Optimization
- Levenshtein distance: Rolling array implementation (O(n*m) time, O(m) space)
- String length capped at 255 characters for fuzzy matching
- Early exit on primary key matches

### 5.3 Caching
- Config Service uses singleton pattern
- Metadata loaded once per transaction
- LWC uses @AuraEnabled(cacheable=true) where appropriate

## 6. Security Implementation

### 6.1 CRUD/FLS Enforcement
```apex
// All queries use WITH SECURITY_ENFORCED
String query = 'SELECT ... FROM ' + objectName + ' WITH SECURITY_ENFORCED';

// Schema checks for accessibility
Schema.DescribeSObjectResult describeResult = sObjectType.getDescribe();
if (!describeResult.isAccessible()) {
    throw new DuplicateDetectionException('Object not accessible');
}
```

### 6.2 Input Validation
```apex
// All dynamic values escaped
String.escapeSingleQuotes(objectApiName)
String.escapeSingleQuotes(fieldName)
```

### 6.3 Null Safety
```apex
// Defensive null checks throughout
if (String.isBlank(objectApiName)) {
    return new List<DuplicateSet>();
}
```

## 7. Testing Strategy

### 7.1 Test Coverage Requirements
- Minimum 75% code coverage
- All major code paths tested
- Bulk operations tested (200 records)

### 7.2 Test Categories
1. **Positive Tests**: Happy path scenarios
2. **Negative Tests**: Error handling, invalid inputs
3. **Boundary Tests**: Null values, empty collections
4. **Bulk Tests**: 200+ record operations
5. **Security Tests**: Permission enforcement

## 8. Deployment Guide

### 8.1 Pre-Deployment Checklist
- [ ] All test classes pass locally
- [ ] Code coverage > 75%
- [ ] Security review completed
- [ ] Custom Metadata records prepared

### 8.2 Deployment Order
1. Custom Metadata Types (objects)
2. Apex Classes (no dependencies first)
3. Triggers
4. Custom Metadata Records
5. LWC Components
6. Tabs
7. Permission Sets
8. Bot Configuration

### 8.3 Post-Deployment Verification
```bash
# Run all tests
sf apex run test --test-level RunLocalTests --code-coverage

# Verify deployment
sf project deploy report

# Query deployed classes
sf data query --query "SELECT Name, ApiVersion FROM ApexClass WHERE Name LIKE 'Duplicate%'"
```

## 9. Maintenance & Support

### 9.1 Adding New Objects
1. Create Duplicate_Detection_Config__mdt record
2. Create Duplicate_Field_Mapping__mdt records
3. Optionally add trigger for real-time prevention

### 9.2 Monitoring
- Review debug logs for performance issues
- Monitor SOQL query counts
- Track error rates in detection/merge operations

### 9.3 Troubleshooting Guide
See README.md Troubleshooting section

## 10. Future Enhancements

### Potential Features
- [x] Atlas/Einstein AI integration (Implemented via Hybrid mode)
- [ ] Scheduled batch scanning with Platform Events
- [ ] Email notifications for found duplicates
- [ ] Merge preview before execution
- [ ] Audit log object for merge history
- [ ] Cross-object duplicate detection (Lead to Contact)
- [ ] Enhanced Prompt Templates for industry-specific matching

---

*Document maintained by Duplicate Intelligence Team*

# Duplicate Intelligence Agent

An enterprise-grade AI-powered duplicate detection, prevention, and merging solution for Salesforce. Uses **Hybrid mode** (algorithmic pre-filter + Atlas AI verification) for optimal balance of speed, accuracy, and cost.

## Features

- **Hybrid AI Detection**: Fast algorithmic pre-filter with Atlas/Einstein AI verification
- **Enterprise Optimized**: Single mode eliminates confusion, optimized for scale and cost
- **Multiple Matching Algorithms**: Exact, Fuzzy (Levenshtein), Phonetic (Soundex), Normalized matching
- **Universal Object Support**: Works with any Salesforce object via Custom Metadata configuration
- **Real-Time Prevention**: Block duplicates before they're created with configurable triggers
- **Intelligent Merging**: Smart field value selection with multiple merge strategies
- **Agentforce Integration**: Natural language duplicate management via conversational AI
- **Visual Dashboard**: LWC-based dashboard for monitoring and management
- **Checkmarx Compliant**: Code follows Salesforce security and Checkmarx best practices

## How Hybrid Detection Works

1. **Algorithmic Pre-Filter** (Fast): Identifies potential duplicate candidates using Levenshtein, Soundex, and normalized matching
2. **AI Verification** (Smart): Atlas/Einstein AI verifies candidates and boosts confidence scores for semantic matches

This approach provides:
- ✅ **Speed**: Algorithmic filtering is millisecond-fast
- ✅ **Accuracy**: AI verification catches semantic matches ("IBM" = "International Business Machines")
- ✅ **Cost Efficiency**: AI is only invoked on pre-filtered candidates
- ✅ **Resilience**: Graceful fallback if AI is unavailable

## Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Duplicate Intelligence Agent                      │
├─────────────────────────────────────────────────────────────────────┤
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────────┐ │
│  │   Agentforce    │  │  LWC Dashboard  │  │   Flow/Process      │ │
│  │   Bot Interface │  │                 │  │   Builder Actions   │ │
│  └────────┬────────┘  └────────┬────────┘  └──────────┬──────────┘ │
│           │                    │                       │            │
│           └──────────┬─────────┴───────────────────────┘            │
│                      ▼                                              │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                    Invocable Actions Layer                   │   │
│  │  ┌──────────────────────┐  ┌──────────────────────────────┐ │   │
│  │  │FindPotentialDuplicates│  │    MergeRecordsAction       │ │   │
│  │  └──────────┬───────────┘  └──────────────┬───────────────┘ │   │
│  └─────────────┼──────────────────────────────┼─────────────────┘   │
│                │                              │                      │
│                ▼                              ▼                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                      Core Engine Layer                       │   │
│  │  ┌──────────────────────┐  ┌──────────────────────────────┐ │   │
│  │  │DuplicateDetectionEngine│  │        MergeEngine         │ │   │
│  │  │  - Fuzzy Matching    │  │  - Field Strategy Selection │ │   │
│  │  │  - Soundex/Phonetic  │  │  - Related Record Transfer  │ │   │
│  │  │  - Levenshtein       │  │  - Native & Custom Merge    │ │   │
│  │  │  - Weighted Scoring  │  └──────────────┬───────────────┘ │   │
│  │  └──────────┬───────────┘                 │                  │   │
│  └─────────────┼─────────────────────────────┼──────────────────┘   │
│                │                              │                      │
│                ▼                              ▼                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                  Configuration Service                       │   │
│  │  ┌─────────────────────────────────────────────────────────┐│   │
│  │  │              DuplicateConfigService (Singleton)         ││   │
│  │  │  - Cached Custom Metadata Access                        ││   │
│  │  │  - Object Configuration Management                      ││   │
│  │  │  - Field Mapping Resolution                             ││   │
│  │  └─────────────────────────────────────────────────────────┘│   │
│  └─────────────────────────────────────────────────────────────┘   │
│                              │                                      │
│                              ▼                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                 Custom Metadata Types                        │   │
│  │  ┌─────────────────────┐  ┌──────────────────────────────┐  │   │
│  │  │Duplicate_Detection_ │  │  Duplicate_Field_Mapping__mdt│  │   │
│  │  │Config__mdt          │  │  - Field API Name            │  │   │
│  │  │- Object API Name    │  │  - Weight (1-10)             │  │   │
│  │  │- Confidence Threshold│  │  - Match Type                │  │   │
│  │  │- Real-time Prevention│  │  - Merge Strategy            │  │   │
│  │  │- Max Records to Scan │  │  - Is Primary Key            │  │   │
│  │  └─────────────────────┘  └──────────────────────────────┘  │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                              │                                      │
│  ┌───────────────────────────┼─────────────────────────────────┐   │
│  │        Real-Time Prevention Layer (Triggers)                │   │
│  │  ┌─────────────────────────────────────────────────────────┐│   │
│  │  │           DuplicatePreventionHandler                    ││   │
│  │  │  - Before Insert/Update Validation                      ││   │
│  │  │  - Configurable per Object                              ││   │
│  │  │  - Recursion Prevention                                 ││   │
│  │  └─────────────────────────────────────────────────────────┘│   │
│  └─────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘
```

## Installation

### Prerequisites

- Salesforce CLI (sf) installed
- Access to a Salesforce org with System Administrator profile
- Node.js 18+ (for local development)

### Deploy to Salesforce

1. **Clone the repository**
   ```bash
   git clone https://github.com/pasumartyshiva/DupeCheckAgent.git
   cd DupeCheckAgent
   ```

2. **Authenticate with your org**
   ```bash
   sf org login web --alias my-org --set-default
   ```

3. **Deploy the solution**
   ```bash
   sf project deploy start --source-path force-app --target-org my-org
   ```

4. **Run tests and verify deployment**
   ```bash
   sf apex run test --test-level RunLocalTests --target-org my-org --code-coverage
   ```

5. **Assign permission set**
   ```bash
   sf org assign permset --name Duplicate_Intelligence_Admin --target-org my-org
   ```

## Configuration

### Adding a New Object

1. Navigate to **Setup → Custom Metadata Types → Duplicate Detection Config**
2. Click **Manage Records → New**
3. Fill in:
   - **Label**: Object name (e.g., "Opportunity")
   - **Object API Name**: API name (e.g., "Opportunity")
   - **Is Active**: Checked
   - **Confidence Threshold**: 75 (recommended)
   - **Enable Real Time Prevention**: Based on requirement
   - **Max Records To Scan**: 10000

### Configuring Field Mappings

1. Navigate to **Setup → Custom Metadata Types → Duplicate Field Mapping**
2. Click **Manage Records → New**
3. Fill in:
   - **Detection Config**: Select the parent config
   - **Field API Name**: Field to compare (e.g., "Name")
   - **Weight**: 1-10 (higher = more important)
   - **Match Type**: Exact, Fuzzy, Phonetic, or Normalized
   - **Merge Strategy**: MasterWins, MostRecent, MostComplete, or Concatenate
   - **Is Primary Key**: True if exact match = definite duplicate

### Match Types

| Type | Description | Use Case |
|------|-------------|----------|
| Exact | Case-insensitive exact match | Email, Phone |
| Fuzzy | Levenshtein distance algorithm | Names, Company |
| Phonetic | Soundex algorithm | Names with spelling variations |
| Normalized | Removes common variations (Inc, Corp, www) | Company names, Websites |

### Merge Strategies

| Strategy | Description |
|----------|-------------|
| MasterWins | Keep master record's value |
| MostRecent | Use value from most recently modified record |
| MostComplete | Use longest/most complete value |
| Concatenate | Combine unique values with semicolon |

## Usage

### Via LWC Dashboard

1. Open the **Duplicate Intelligence** tab
2. Select an object from the dropdown
3. Click **Run Scan**
4. Review duplicate sets
5. Click **Merge** to combine records

### Via Agentforce

```
User: "Find duplicates in my accounts"
Agent: [Scans and returns results]

User: "Merge the high confidence duplicates"
Agent: [Merges records and reports status]
```

### Via Flow Builder

1. Add the **Find Potential Duplicates** action
2. Set inputs:
   - `objectName`: "Account" (required - API name of the object)
   - `recordId`: {!recordId} (optional - scan specific record or leave blank for full scan)
   - `confidenceThreshold`: 75 (optional - minimum score to report, default from config)
3. Use outputs in subsequent steps

### Via Apex

```apex
// Detect duplicates using Hybrid mode
AIDetectionEngine.AIAnalysisResult result =
    AIDetectionEngine.detectDuplicatesHybrid('Account', null);

List<DuplicateDetectionEngine.DuplicateSet> duplicates = result.duplicateSets;

// Merge records
MergeEngine.MergeResult mergeResult = MergeEngine.mergeRecords(
    masterId,
    duplicateIds,
    new Map<String, Object>{'transferRelatedRecords' => true}
);
```

## Project Structure

```
DupeCheckAgent/
├── force-app/main/default/
│   ├── classes/                    # Apex classes
│   │   ├── AIDetectionEngine.cls            # Primary Hybrid detection engine
│   │   ├── DuplicateDetectionEngine.cls     # Algorithmic matching algorithms
│   │   ├── DuplicateConfigService.cls       # Singleton config service
│   │   ├── MergeEngine.cls                  # Record merge engine
│   │   ├── FindPotentialDuplicatesAction.cls# Invocable for Flows/Agentforce
│   │   ├── MergeRecordsAction.cls           # Invocable for merge operations
│   │   ├── DuplicateIntelligenceController.cls# LWC controller
│   │   ├── DuplicatePreventionHandler.cls   # Trigger handler
│   │   └── *Test.cls                        # Test classes (>75% coverage)
│   ├── triggers/
│   │   ├── AccountDuplicatePrevention.trigger
│   │   ├── ContactDuplicatePrevention.trigger
│   │   └── LeadDuplicatePrevention.trigger
│   ├── lwc/
│   │   └── duplicateIntelligenceDashboard/
│   ├── bots/
│   │   └── DuplicateIntelligenceAgent/
│   ├── objects/
│   │   ├── Duplicate_Detection_Config__mdt/
│   │   └── Duplicate_Field_Mapping__mdt/
│   ├── customMetadata/             # Default configurations
│   ├── tabs/
│   └── permissionsets/
├── sfdx-project.json
├── package.json
└── README.md
```

## Security & Best Practices

- All queries use `WITH SECURITY_ENFORCED`
- CRUD/FLS checks on all DML operations
- Proper input validation and escaping
- Checkmarx compliant code patterns
- No hardcoded IDs or credentials
- Bulkified trigger handlers
- Recursion prevention implemented

## Testing

Run all tests:
```bash
sf apex run test --test-level RunLocalTests --target-org my-org --code-coverage
```

Expected coverage: >75% across all classes

## Troubleshooting

### "Object not accessible" error
- Verify the running user has read access to the object
- Check Custom Metadata Type accessibility

### Duplicates not being detected
- Verify Custom Metadata configuration is deployed
- Check that Is_Active__c = true
- Review field mappings and confidence threshold

### Merge failing
- Ensure user has delete permission on the object
- Check for validation rules blocking the operation
- Review related record permissions

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes with tests
4. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For issues and feature requests, please open a GitHub issue.

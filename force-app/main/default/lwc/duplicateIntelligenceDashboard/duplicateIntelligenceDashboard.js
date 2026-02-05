import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getDashboardStats from '@salesforce/apex/DuplicateIntelligenceController.getDashboardStats';
import getConfiguredObjects from '@salesforce/apex/DuplicateIntelligenceController.getConfiguredObjects';
import scanObject from '@salesforce/apex/DuplicateIntelligenceController.scanObject';
import mergeSelected from '@salesforce/apex/DuplicateIntelligenceController.mergeSelected';

const COLUMNS = [
    {
        label: 'Records',
        fieldName: 'recordCount',
        type: 'number',
        initialWidth: 100
    },
    {
        label: 'Confidence',
        fieldName: 'confidenceScoreFormatted',
        type: 'text',
        initialWidth: 120,
        cellAttributes: {
            class: { fieldName: 'confidenceClass' }
        }
    },
    {
        label: 'Match Reason',
        fieldName: 'matchReason',
        type: 'text'
    },
    {
        label: 'Record IDs',
        fieldName: 'recordIdList',
        type: 'text',
        wrapText: true
    },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [
                { label: 'View Details', name: 'view' },
                { label: 'Merge', name: 'merge' }
            ]
        }
    }
];

export default class DuplicateIntelligenceDashboard extends LightningElement {
    @track stats = {
        totalDuplicateSets: 0,
        highConfidenceCount: 0,
        mediumConfidenceCount: 0,
        lowConfidenceCount: 0,
        averageConfidence: 0,
        totalRecordsAffected: 0,
        objectBreakdown: []
    };

    @track configuredObjects = [];
    @track duplicateSets = [];
    @track selectedObject = '';
    @track selectedObjectLabel = '';
    @track isLoading = true;
    @track error = '';
    @track showMergeModal = false;
    @track selectedDuplicateSet = null;
    @track selectedMasterRecordName = '';

    columns = COLUMNS;

    // Wire adapters
    @wire(getDashboardStats)
    wiredStats({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.stats = data;
            this.error = '';
        } else if (error) {
            this.error = this.reduceErrors(error);
            this.stats = {
                totalDuplicateSets: 0,
                highConfidenceCount: 0,
                mediumConfidenceCount: 0,
                lowConfidenceCount: 0,
                averageConfidence: 0,
                totalRecordsAffected: 0,
                objectBreakdown: []
            };
        }
    }

    @wire(getConfiguredObjects)
    wiredObjects({ error, data }) {
        if (data) {
            this.configuredObjects = data;
        } else if (error) {
            console.error('Error loading configured objects:', error);
        }
    }

    // Computed properties
    get averageConfidenceFormatted() {
        return this.stats.averageConfidence ? this.stats.averageConfidence.toFixed(1) : '0';
    }

    get objectOptions() {
        return this.configuredObjects.map(obj => ({
            label: obj.objectLabel,
            value: obj.objectName
        }));
    }

    get showDuplicateTable() {
        return this.duplicateSets && this.duplicateSets.length > 0;
    }

    get duplicateSetsForTable() {
        return this.duplicateSets.map((dupSet, index) => ({
            id: index.toString(),
            recordCount: dupSet.recordCount,
            confidenceScore: dupSet.confidenceScore,
            confidenceScoreFormatted: dupSet.confidenceScore.toFixed(1) + '%',
            confidenceClass: this.getConfidenceClass(dupSet.confidenceScore),
            matchReason: dupSet.matchReason || 'Multiple field match',
            recordIdList: dupSet.recordIds ? dupSet.recordIds.join(', ') : '',
            recordIds: dupSet.recordIds,
            masterRecord: dupSet.masterRecord
        }));
    }

    // Methods
    getConfidenceClass(score) {
        if (score >= 95) return 'slds-text-color_error';
        if (score >= 75) return 'slds-text-color_weak';
        return '';
    }

    getObjectIcon(objectName) {
        const iconMap = {
            'account': 'standard:account',
            'contact': 'standard:contact',
            'lead': 'standard:lead',
            'opportunity': 'standard:opportunity',
            'case': 'standard:case'
        };
        return iconMap[objectName.toLowerCase()] || 'standard:record';
    }

    handleObjectChange(event) {
        this.selectedObject = event.detail.value;
        const selectedConfig = this.configuredObjects.find(
            obj => obj.objectName.toLowerCase() === this.selectedObject.toLowerCase()
        );
        this.selectedObjectLabel = selectedConfig ? selectedConfig.objectLabel : this.selectedObject;
        this.duplicateSets = [];
    }

    async handleRunScan() {
        if (!this.selectedObject) {
            this.showToast('Error', 'Please select an object to scan', 'error');
            return;
        }

        this.isLoading = true;
        this.error = '';

        try {
            const result = await scanObject({ objectName: this.selectedObject });
            this.duplicateSets = result || [];

            const message = this.duplicateSets.length > 0
                ? `Found ${this.duplicateSets.length} duplicate sets`
                : 'No duplicates found';

            this.showToast('Scan Complete', message, 'success');
        } catch (error) {
            this.error = this.reduceErrors(error);
            this.showToast('Scan Failed', this.error, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleRefreshStats() {
        this.isLoading = true;
        try {
            const result = await getDashboardStats();
            this.stats = result;
            this.showToast('Refreshed', 'Statistics updated successfully', 'success');
        } catch (error) {
            this.error = this.reduceErrors(error);
        } finally {
            this.isLoading = false;
        }
    }

    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;

        switch (actionName) {
            case 'view':
                this.viewDuplicateDetails(row);
                break;
            case 'merge':
                this.initiateMerge(row);
                break;
            default:
                break;
        }
    }

    viewDuplicateDetails(row) {
        // Navigate to first record in the duplicate set
        if (row.recordIds && row.recordIds.length > 0) {
            const recordId = row.recordIds[0];
            window.open('/' + recordId, '_blank');
        }
    }

    initiateMerge(row) {
        this.selectedDuplicateSet = row;
        this.selectedMasterRecordName = row.masterRecord?.Name || row.recordIds?.[0] || 'Unknown';
        this.showMergeModal = true;
    }

    closeMergeModal() {
        this.showMergeModal = false;
        this.selectedDuplicateSet = null;
    }

    async confirmMerge() {
        if (!this.selectedDuplicateSet || !this.selectedDuplicateSet.recordIds) {
            this.showToast('Error', 'No records selected for merge', 'error');
            return;
        }

        this.isLoading = true;
        this.showMergeModal = false;

        try {
            const masterId = this.selectedDuplicateSet.recordIds[0];
            const duplicateIds = this.selectedDuplicateSet.recordIds.slice(1);

            const result = await mergeSelected({
                masterId: masterId,
                duplicateIds: duplicateIds
            });

            if (result.success) {
                this.showToast('Merge Successful',
                    `Merged ${result.mergedCount} records successfully`,
                    'success');

                // Refresh the scan results
                await this.handleRunScan();
            } else {
                this.showToast('Merge Failed', result.errorMessage, 'error');
            }
        } catch (error) {
            this.showToast('Merge Failed', this.reduceErrors(error), 'error');
        } finally {
            this.isLoading = false;
            this.selectedDuplicateSet = null;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    reduceErrors(errors) {
        if (!Array.isArray(errors)) {
            errors = [errors];
        }

        return errors
            .filter(error => !!error)
            .map(error => {
                if (typeof error === 'string') {
                    return error;
                }
                if (error.body && typeof error.body.message === 'string') {
                    return error.body.message;
                }
                if (error.message) {
                    return error.message;
                }
                return JSON.stringify(error);
            })
            .join(', ');
    }
}

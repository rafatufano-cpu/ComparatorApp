import { LightningElement, api, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { wire } from 'lwc';
import startAnalysis from '@salesforce/apex/FlowAnalysisController.startAnalysis';
import getAnalysisStatus from '@salesforce/apex/FlowAnalysisController.getAnalysisStatus';
import getFlowFindings from '@salesforce/apex/FlowAnalysisController.getFlowFindings';

export default class FlowAnalyzer extends LightningElement {
    @api flowApiName; // passed in from the Flow record page
    
    @track step = 1;
    @track loading = false;
    @track errorMsg = null;
    @track analysis = null;
    @track findings = [];
    @track loadingText = 'Retrieving Flow metadata...';
    
    analysisId = null;
    pollingInterval = null;

    // Step class helpers for the step indicator
    get step1Class() {
        return this.step >= 1 ? 'step-active' : 'step-inactive';
    }
    get step2Class() {
        return this.step >= 2 ? 'step-active' : 'step-inactive';
    }
    get step3Class() {
        return this.step >= 3 ? 'step-active' : 'step-inactive';
    }

    // Step visibility
    get isStep1() { return this.step === 1; }
    get isStep2() { return this.step === 2; }
    get isStep3() { return this.step === 3; }

    // Health score color
    get healthScoreClass() {
        const score = this.analysis?.Overall_Health_Score__c || 0;
        if (score >= 75) return 'slds-text-heading_large slds-text-color_success';
        if (score >= 50) return 'slds-text-heading_large';
        return 'slds-text-heading_large slds-text-color_error';
    }

    // Findings helpers
    get hasFindings() { return this.findings && this.findings.length > 0; }
    get findingCount() { return this.findings ? this.findings.length : 0; }

    // Analyze button clicked
    handleAnalyze() {
        this.loading = true;
        this.errorMsg = null;
        this.step = 2;
        this.loadingText = 'Retrieving Flow metadata...';

        startAnalysis({ flowApiName: this.flowApiName })
            .then(result => {
                this.analysisId = result;
                this.loadingText = 'Sending to AI for analysis...';
                this.startPolling();
            })
            .catch(error => {
                this.errorMsg = error.body?.message || 'Failed to start analysis';
                this.loading = false;
                this.step = 1;
            });
    }

    // Poll every 4 seconds until Complete or Failed
    startPolling() {
        this.pollingInterval = setInterval(() => {
            getAnalysisStatus({ recordId: this.analysisId })
                .then(result => {
                    if (result.Analysis_Status__c === 'Complete') {
                        this.stopPolling();
                        this.analysis = result;
                        this.loadFindings();
                    } else if (result.Analysis_Status__c === 'Failed') {
                        this.stopPolling();
                        this.errorMsg = 'Analysis failed. Please try again.';
                        this.loading = false;
                        this.step = 1;
                    } else {
                        this.loadingText = 'AI is analyzing your Flow...';
                    }
                })
                .catch(error => {
                    this.stopPolling();
                    this.errorMsg = error.body?.message || 'Error checking status';
                    this.loading = false;
                    this.step = 1;
                });
        }, 4000);
    }

    stopPolling() {
        if (this.pollingInterval) {
            clearInterval(this.pollingInterval);
            this.pollingInterval = null;
        }
    }

    // Load findings for this analysis
    loadFindings() {
        getFlowFindings({ analysisId: this.analysisId })
            .then(result => {
                this.findings = result;
                this.loading = false;
                this.step = 3;
            })
            .catch(error => {
                this.errorMsg = error.body?.message || 'Error loading findings';
                this.loading = false;
                this.step = 3;
            });
    }

    // Reset back to step 1
    handleReset() {
        this.step = 1;
        this.loading = false;
        this.errorMsg = null;
        this.analysis = null;
        this.findings = [];
        this.analysisId = null;
        this.stopPolling();
    }

    // Clean up polling when component is removed
    disconnectedCallback() {
        this.stopPolling();
    }
}
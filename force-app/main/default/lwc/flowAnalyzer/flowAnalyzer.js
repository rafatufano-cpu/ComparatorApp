import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import startAnalysis from '@salesforce/apex/FlowAnalysisController.startAnalysis';
import getAnalysisStatus from '@salesforce/apex/FlowAnalysisController.getAnalysisStatus';
import getFlowFindings from '@salesforce/apex/FlowAnalysisController.getFlowFindings';

const FLOW_API_NAME_FIELD = 'FlowDefinitionView.ApiName';

export default class FlowAnalyzer extends LightningElement {
    @api recordId;

    @track step = 1;
    @track loading = false;
    @track errorMsg = null;
    @track analysis = null;
    @track findings = [];
    @track loadingText = 'Retrieving Flow metadata...';
    @track flowApiName = null;

    analysisId = null;
    pollingInterval = null;

    @wire(getRecord, { recordId: '$recordId', fields: [FLOW_API_NAME_FIELD] })
    wiredFlow({ error, data }) {
        if (data) {
            this.flowApiName = getFieldValue(data, FLOW_API_NAME_FIELD);
        } else if (error) {
            this.errorMsg = 'Could not load Flow details. ' +
                ((error.body && error.body.message) ? error.body.message : '');
        }
    }

    get step1Class() { return this.step >= 1 ? 'step-active' : 'step-inactive'; }
    get step2Class() { return this.step >= 2 ? 'step-active' : 'step-inactive'; }
    get step3Class() { return this.step >= 3 ? 'step-active' : 'step-inactive'; }

    get isStep1() { return this.step === 1; }
    get isStep2() { return this.step === 2; }
    get isStep3() { return this.step === 3; }

    get healthScoreClass() {
        const score = (this.analysis && this.analysis.Overall_Health_Score__c) 
            ? this.analysis.Overall_Health_Score__c : 0;
        if (score >= 75) return 'slds-text-heading_large slds-text-color_success';
        if (score >= 50) return 'slds-text-heading_large';
        return 'slds-text-heading_large slds-text-color_error';
    }

    get hasFindings() { return this.findings && this.findings.length > 0; }
    get findingCount() { return this.findings ? this.findings.length : 0; }

    handleAnalyze() {
        if (!this.flowApiName) {
            this.errorMsg = 'Flow API name could not be determined for this record.';
            return;
        }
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
                this.errorMsg = (error.body && error.body.message) 
                    ? error.body.message : 'Failed to start analysis';
                this.loading = false;
                this.step = 1;
            });
    }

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
                    this.errorMsg = (error.body && error.body.message) 
                        ? error.body.message : 'Error checking status';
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

    loadFindings() {
        getFlowFindings({ analysisId: this.analysisId })
            .then(result => {
                this.findings = result;
                this.loading = false;
                this.step = 3;
            })
            .catch(error => {
                this.errorMsg = (error.body && error.body.message) 
                    ? error.body.message : 'Error loading findings';
                this.loading = false;
                this.step = 3;
            });
    }

    handleReset() {
        this.step = 1;
        this.loading = false;
        this.errorMsg = null;
        this.analysis = null;
        this.findings = [];
        this.analysisId = null;
        this.stopPolling();
    }

    disconnectedCallback() {
        this.stopPolling();
    }
}
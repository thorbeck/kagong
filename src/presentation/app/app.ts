import '@thorbeck/embla/reset.css';
import '@thorbeck/embla/tokens.css';
import { EmblaButton, embla } from '@thorbeck/embla';
import { invoke } from '@tauri-apps/api/core';
import { confirm, save } from '@tauri-apps/plugin-dialog';
import { check } from '@tauri-apps/plugin-updater';
import type { KagongReport } from '../report-contract';
import { KagongReport as ReportElement } from '../report/report-shell';
import { parseReportJson } from '../report/report-utils';
import { auditErrorMessage, updateCheckErrorMessage, updatePromptMessage } from './app-utils';
import './app.css';

embla.register(EmblaButton);
embla.register(ReportElement);

interface AuditBridge {
  runAudit(): Promise<unknown>;
  exportReport(report: KagongReport, path: string): Promise<void>;
}

const bridge: AuditBridge = {
  async runAudit(): Promise<unknown> {
    return invoke<unknown>('run_audit');
  },
  async exportReport(report: KagongReport, path: string): Promise<void> {
    await invoke<void>('export_report', { report, path });
  }
};

const stateElement = document.querySelector<HTMLElement>('#audit-state');
const stateTitle = document.querySelector<HTMLElement>('#audit-state-title');
const stateMessage = document.querySelector<HTMLElement>('#audit-state-message');
const reportElement = document.querySelector<ReportElement>('#report');
const runButton = document.querySelector<EmblaButton>('#run-audit');
const exportButton = document.querySelector<EmblaButton>('#export-report');
const updateStatus = document.querySelector<HTMLElement>('#update-status');

let currentReport: KagongReport | null = null;

function requireElements(): void {
  if (!stateElement || !stateTitle || !stateMessage || !reportElement || !runButton || !exportButton || !updateStatus) {
    throw new Error('The Kagong application shell is incomplete.');
  }
}

function setButtonDisabled(button: EmblaButton, disabled: boolean): void {
  if (disabled) {
    button.setAttribute('disabled', '');
  } else {
    button.removeAttribute('disabled');
  }
}

function setUpdateStatus(message: string, isError = false): void {
  requireElements();
  updateStatus!.textContent = message;
  updateStatus!.className = isError ? 'app-bar__status app-bar__status--error' : 'app-bar__status';
  updateStatus!.hidden = message.length === 0;
}

function showRunning(): void {
  requireElements();
  stateElement!.className = 'audit-state';
  stateTitle!.textContent = 'Collecting local evidence';
  stateMessage!.textContent = 'Kagong is checking the current network and device configuration.';
  stateElement!.hidden = false;
  reportElement!.hidden = true;
  setButtonDisabled(runButton!, true);
  setButtonDisabled(exportButton!, true);
}

function showReport(report: KagongReport): void {
  requireElements();
  reportElement!.setAttribute('report-data', JSON.stringify(report));
  reportElement!.hidden = false;
  stateElement!.className = 'audit-state audit-state--complete';
  stateTitle!.textContent = 'Local audit complete';
  stateMessage!.textContent = 'The report uses only evidence collected on this device.';
  stateElement!.hidden = false;
  setButtonDisabled(runButton!, false);
  setButtonDisabled(exportButton!, false);
}

function showError(error: unknown): void {
  requireElements();
  stateElement!.className = 'audit-state audit-state--error';
  stateTitle!.textContent = 'Audit unavailable';
  stateMessage!.textContent = auditErrorMessage(error);
  stateElement!.hidden = false;
  reportElement!.hidden = true;
  setButtonDisabled(runButton!, false);
  setButtonDisabled(exportButton!, true);
}

async function runAudit(): Promise<void> {
  showRunning();
  try {
    const value = await bridge.runAudit();
    const report = parseReportJson(JSON.stringify(value));
    if (!report) {
      throw new Error('The collector returned a report that does not match schema 1.2.');
    }
    currentReport = report;
    showReport(report);
  }
  catch (error) {
    currentReport = null;
    showError(error);
  }
}

async function exportReport(): Promise<void> {
  if (!currentReport) return;

  setButtonDisabled(exportButton!, true);
  try {
    const path = await save({
      title: 'Export Kagong report',
      defaultPath: 'kagong-report.html',
      filters: [{ name: 'HTML report', extensions: ['html'] }]
    });
    if (!path) return;

    await bridge.exportReport(currentReport, path);
    stateTitle!.textContent = 'Report exported';
    stateMessage!.textContent = 'The portable HTML report was saved successfully.';
  }
  catch (error) {
    stateElement!.className = 'audit-state audit-state--error';
    stateTitle!.textContent = 'Export unavailable';
    stateMessage!.textContent = auditErrorMessage(error);
    reportElement!.hidden = false;
  }
  finally {
    setButtonDisabled(exportButton!, currentReport === null);
  }
}

async function checkForUpdatesAtStartup(): Promise<void> {
  setUpdateStatus('Checking for updates...');
  try {
    const update = await check();
    if (!update) {
      setUpdateStatus('App is up to date.');
      return;
    }

    setUpdateStatus(`Update ${update.version} is available.`);
    const installNow = await confirm(
      updatePromptMessage(update.currentVersion, update.version),
      {
        title: 'Update available',
        kind: 'info',
        okLabel: 'Install now',
        cancelLabel: 'Later'
      }
    );

    if (!installNow) {
      await update.close();
      setUpdateStatus(`Update ${update.version} is available. You can install it on a later launch.`);
      return;
    }

    setUpdateStatus(`Installing update ${update.version}...`);
    await update.downloadAndInstall();
  }
  catch (error) {
    setUpdateStatus(updateCheckErrorMessage(error), true);
  }
}

async function runStartupFlow(): Promise<void> {
  try {
    await runAudit();
  }
  finally {
    await checkForUpdatesAtStartup();
  }
}

requireElements();
runButton!.addEventListener('click', () => void runAudit());
exportButton!.addEventListener('click', () => void exportReport());
void runStartupFlow();

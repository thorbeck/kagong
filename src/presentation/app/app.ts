import { embla } from '@thorbeck/embla';
import { invoke } from '@tauri-apps/api/core';
import { save } from '@tauri-apps/plugin-dialog';
import type { KagongReport } from '../report-contract';
import { KagongReport as ReportElement } from '../report/report-shell';
import { parseReportJson } from '../report/report-utils';
import { auditErrorMessage } from './app-utils';
import './app.css';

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
const runButton = document.querySelector<HTMLButtonElement>('#run-audit');
const exportButton = document.querySelector<HTMLButtonElement>('#export-report');

let currentReport: KagongReport | null = null;

function requireElements(): void {
  if (!stateElement || !stateTitle || !stateMessage || !reportElement || !runButton || !exportButton) {
    throw new Error('The Kagong application shell is incomplete.');
  }
}

function showRunning(): void {
  requireElements();
  stateElement!.className = 'audit-state';
  stateTitle!.textContent = 'Collecting local evidence';
  stateMessage!.textContent = 'Kagong is checking the current network and device configuration.';
  stateElement!.hidden = false;
  reportElement!.hidden = true;
  runButton!.disabled = true;
  exportButton!.disabled = true;
}

function showReport(report: KagongReport): void {
  requireElements();
  reportElement!.setAttribute('report-data', JSON.stringify(report));
  reportElement!.hidden = false;
  stateElement!.className = 'audit-state audit-state--complete';
  stateTitle!.textContent = 'Local audit complete';
  stateMessage!.textContent = 'The report uses only evidence collected on this device.';
  stateElement!.hidden = false;
  runButton!.disabled = false;
  exportButton!.disabled = false;
}

function showError(error: unknown): void {
  requireElements();
  stateElement!.className = 'audit-state audit-state--error';
  stateTitle!.textContent = 'Audit unavailable';
  stateMessage!.textContent = auditErrorMessage(error);
  stateElement!.hidden = false;
  reportElement!.hidden = true;
  runButton!.disabled = false;
  exportButton!.disabled = true;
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

  exportButton!.disabled = true;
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
    exportButton!.disabled = currentReport === null;
  }
}

requireElements();
runButton!.addEventListener('click', () => void runAudit());
exportButton!.addEventListener('click', () => void exportReport());
void runAudit();

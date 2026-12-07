import { EmblaComponent, Fragment, h } from '@thorbeck/embla';
import styles from './report.css?inline';
import type { Finding, Observation } from '../report-contract';
import {
  formatDate,
  formatValue,
  groupObservations,
  parseReportJson,
  safeText,
  sortFindings
} from './report-utils';

const sheet = new CSSStyleSheet();
sheet.replaceSync(styles);

function textElement(tag: string, className: string, value: unknown): Node {
  const element = document.createElement(tag);
  element.className = className;
  element.textContent = safeText(value);
  return element;
}

function findingStatusLabel(status: Finding['status']): string {
  const labels: Record<Finding['status'], string> = {
    FAIL: 'Action needed',
    WARN: 'Review',
    UNKNOWN: 'Unknown',
    INFO: 'Information',
    PASS: 'Satisfied'
  };
  return labels[status] ?? 'Unknown';
}

function findingCard(finding: Finding): Node {
  const status = findingStatusLabel(finding.status);
  const priority = finding.recommendationDetail?.priority;
  const recommendation = finding.recommendationDetail?.text
    || finding.recommendation
    || finding.evaluation?.userAction;

  return (
    <article className="finding finding--" aria-labelledby={`finding-${finding.id}`}>
      <div className="finding__header">
        <span className={`status status--${finding.status.toLowerCase()}`}>
          <span className="status__marker" aria-hidden="true"></span>
          {status}
        </span>
        {priority ? <span className={`priority priority--${priority}`}>{priority} priority</span> : null}
      </div>
      <h3 id={`finding-${finding.id}`} className="finding__title">{safeText(finding.title)}</h3>
      <p className="finding__description">{safeText(finding.description)}</p>
      {finding.evaluation?.whyItMatters
        ? <p className="finding__context">{safeText(finding.evaluation.whyItMatters)}</p>
        : null}
      {recommendation
        ? <div className="recommendation">
            <h4>Recommended action</h4>
            <p>{safeText(recommendation)}</p>
          </div>
        : null}
      <details className="evidence">
        <summary>Technical evidence</summary>
        <dl>
          <dt>Finding</dt><dd>{safeText(finding.id)}</dd>
          <dt>Observed</dt><dd>{safeText(finding.evaluation?.observed ?? formatValue(finding.observedValue))}</dd>
          <dt>Verified by</dt><dd>{safeText(finding.evaluation?.verifiedBy ?? finding.evidenceSource)}</dd>
          <dt>Conclusion</dt><dd>{safeText(finding.evaluation?.conclusion ?? finding.verification)}</dd>
          <dt>Context</dt><dd>{safeText(finding.evaluation?.context ?? finding.implication)}</dd>
          <dt>Observed value</dt><dd><pre>{formatValue(finding.observedValue)}</pre></dd>
          <dt>Evidence source</dt><dd>{safeText(finding.evidence?.source ?? finding.evidenceSource)}</dd>
          <dt>Collection method</dt><dd>{safeText(finding.evidence?.method)}</dd>
          <dt>Observation IDs</dt><dd>{safeText(finding.evidence?.observationIds?.join(', '))}</dd>
        </dl>
      </details>
    </article>
  );
}

function observationRow(observation: Observation): Node {
  const unavailable = observation.status !== 'observed';
  return (
    <article className={`observation${unavailable ? ' observation--limited' : ''}`}>
      <div className="observation__heading">
        <h3>{safeText(observation.id)}</h3>
        <span className="observation__status">{safeText(observation.status)}</span>
      </div>
      {observation.status === 'observed'
        ? <pre className="observation__value">{formatValue(observation.value)}</pre>
        : <p>{safeText(observation.error, 'Collection result is limited.')}</p>}
      <details>
        <summary>Collection details</summary>
        <dl>
          <dt>Source</dt><dd>{safeText(observation.source)}</dd>
          <dt>Method</dt><dd>{safeText(observation.collectionMethod)}</dd>
          <dt>Confidence</dt><dd>{safeText(observation.confidence)}</dd>
          <dt>Verification</dt><dd>{safeText(observation.verification)}</dd>
          <dt>Error code</dt><dd>{safeText(observation.errorCode, 'None')}</dd>
          <dt>Redacted fields</dt><dd>{safeText(observation.redactedFields?.join(', '), 'None')}</dd>
        </dl>
      </details>
    </article>
  );
}

function categorySection(title: string, observations: Observation[]): Node {
  return (
    <section className="category" aria-labelledby={`category-${title.toLowerCase()}`}>
      <h2 id={`category-${title.toLowerCase()}`}>{title}</h2>
      {observations.length
        ? <div className="category__grid">{observations.map(observationRow)}</div>
        : <p className="empty-state">No observations were collected for this category.</p>}
    </section>
  );
}

function invalidReport(): Node {
  return (
    <main className="report report--invalid" role="main">
      <h1>Report unavailable</h1>
      <p>The embedded report data does not match a readable Kagong report contract.</p>
    </main>
  );
}

export class KagongReport extends EmblaComponent {
  static get observedAttributes(): readonly string[] {
    return ['report-data'];
  }

  constructor() {
    super([sheet]);
  }

  protected render(): void {
    if (!this.shadowRoot) return;

    const dataElement = document.getElementById('kagong-report-data');
    const reportText = this.getAttribute('report-data') ?? dataElement?.textContent ?? '';
    const report = parseReportJson(reportText);
    if (!report) {
      this.shadowRoot.replaceChildren(invalidReport());
      return;
    }

    const findings = sortFindings(report.findings);
    const groups = groupObservations(report.observations);
    const issues = [
      ...(report.collection?.limitations ?? []),
      ...(report.collection?.errors ?? [])
    ];
    const findingCounts = {
      action: findings.filter(finding => finding.status === 'FAIL' || finding.status === 'WARN').length,
      unknown: findings.filter(finding => finding.status === 'UNKNOWN' || finding.status === 'INFO').length,
      satisfied: findings.filter(finding => finding.status === 'PASS').length
    };

    this.shadowRoot.replaceChildren(
      <main className="report" role="main">
        <header className="report__header">
          <div>
            <p className="eyebrow">Kagong report</p>
            <h1>Connection overview</h1>
          </div>
          <span className={`collection-status collection-status--${report.collectionStatus}`}>
            <span className="status__marker" aria-hidden="true"></span>
            Collection {safeText(report.collectionStatus)}
          </span>
        </header>

        <section className="overview" aria-labelledby="overview-title">
          <h2 id="overview-title" className="visually-hidden">Overview summary</h2>
          <dl className="overview__grid">
            <div><dt>Application</dt><dd>{safeText(report.application?.name)} {safeText(report.application?.version)}</dd></div>
            <div><dt>Platform</dt><dd>{safeText(report.platform?.name)} {safeText(report.platform?.version)}</dd></div>
            <div><dt>Collected</dt><dd>{formatDate(report.generatedAt)}</dd></div>
            <div><dt>Privilege</dt><dd>{report.collector?.isElevated ? 'Elevated' : 'Standard user'}</dd></div>
          </dl>
          <div className="overview__counts" aria-label="Finding summary">
            <div><strong>{findingCounts.action}</strong><span>action items</span></div>
            <div><strong>{findingCounts.unknown}</strong><span>need verification</span></div>
            <div><strong>{findingCounts.satisfied}</strong><span>satisfied checks</span></div>
          </div>
        </section>

        <section className="section" aria-labelledby="findings-title">
          <div className="section__heading">
            <h2 id="findings-title">Security findings</h2>
            <p>Ordered by significance. No overall security score is assigned.</p>
          </div>
          {findings.length
            ? <div className="findings">{findings.map(findingCard)}</div>
            : <p className="empty-state">No findings were included in this report.</p>}
        </section>

        <section className="section" aria-labelledby="observations-title">
          <div className="section__heading">
            <h2 id="observations-title">Observations</h2>
            <p>Categorized collection results and their technical context.</p>
          </div>
          {categorySection('Network', groups.network)}
          {categorySection('Wireless', groups.wireless)}
          {categorySection('Device', groups.device)}
        </section>

        <section className="section" aria-labelledby="limitations-title">
          <div className="section__heading">
            <h2 id="limitations-title">Collection limitations</h2>
            <p>These boundaries explain which conclusions could not be verified.</p>
          </div>
          {issues.length
            ? <ul className="issue-list">
                {issues.map(issue => (
                  <li>
                    <strong>{safeText(issue.observationId)}</strong>
                    <span>{safeText(issue.kind)}</span>
                    <p>{safeText(issue.message)}</p>
                    <small>{safeText(issue.source)}{issue.code ? ` · ${safeText(issue.code)}` : ''}</small>
                  </li>
                ))}
              </ul>
            : <p className="empty-state">No collection limitations or errors were reported.</p>}
        </section>

        <section className="section" aria-labelledby="metadata-title">
          <h2 id="metadata-title">Report metadata</h2>
          <dl className="metadata">
            <div><dt>Schema</dt><dd>{safeText(report.schemaVersion)}</dd></div>
            <div><dt>Collector</dt><dd>{safeText(report.collector?.name)} {safeText(report.collector?.version)}</dd></div>
            <div><dt>Collection status</dt><dd>{safeText(report.collectionStatus)}</dd></div>
            <div><dt>Platform family</dt><dd>{safeText(report.platform?.family)}</dd></div>
            <div><dt>PowerShell</dt><dd>{safeText(report.platform?.powershell)}</dd></div>
            <div><dt>Privacy profile</dt><dd>{safeText(report.privacy?.profile)}</dd></div>
            <div><dt>Sensitive identifiers</dt><dd>{report.privacy?.containsSensitiveIdentifiers ? 'Present' : 'Not reported'}</dd></div>
            <div><dt>Redacted fields</dt><dd>{safeText(report.privacy?.redactedFields?.join(', '), 'None')}</dd></div>
          </dl>
        </section>
      </main>
    );
  }
}

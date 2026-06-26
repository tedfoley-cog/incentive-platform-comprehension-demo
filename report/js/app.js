mermaid.initialize({
  startOnLoad: false,
  securityLevel: 'loose',
  theme: 'base',
  themeVariables: { primaryColor: '#dbeafe', primaryBorderColor: '#3b82f6', lineColor: '#64748b' },
  flowchart: { htmlLabels: false, curve: 'basis', useMaxWidth: false, nodeSpacing: 35, rankSpacing: 55 }
});

const DATA = window.REPORT_DATA;
const SYS_BADGE = {
  online: 'b-online', calc: 'b-calc', db2: 'b-db2',
  settlement: 'b-settle', warehouse: 'b-warehouse', downstream: 'b-down', schedule: 'b-neutral'
};

const fmt = (n) => n >= 1000000 ? (n / 1000000).toFixed(1) + 'M'
  : n >= 1000 ? (n / 1000).toFixed(n % 1000 === 0 ? 0 : 1) + 'k' : String(n);

function card(num, lbl, cls = '') {
  return `<div class="card ${cls}"><div class="num">${num}</div><div class="lbl">${lbl}</div></div>`;
}

function renderOverview() {
  const s = DATA.scale.slice, e = DATA.scale.estate, d = DATA.scale.documentation;
  document.getElementById('tab-overview').innerHTML = `
    <h2>Scale &amp; Complexity</h2>
    <p class="lede">The real, parsed counts for the representative codebase in this repo, alongside
    illustrative figures for a full incentive-platform engagement. The same automation runs unchanged at either scale.</p>
    <div class="section-title">This codebase (measured)</div>
    <div class="cards">
      ${card(s.programs, 'COBOL programs')}
      ${card(s.copybook_files, 'Copybooks')}
      ${card(s.jcl_jobs, 'JCL jobs')}
      ${card(s.db2_tables, 'DB2 tables')}
      ${card(fmt(s.total_loc), 'Lines of code')}
      ${card(s.call_edges, 'Call / link edges')}
      ${card(s.sql_operations, 'SQL operations')}
      ${card(s.cics_programs + ' / ' + s.batch_programs, 'CICS / batch')}
    </div>
    <div class="section-title">Representative full estate (illustrative)</div>
    <div class="cards">
      ${card(fmt(e.programs), 'COBOL programs', 'estate')}
      ${card(fmt(e.copybooks), 'Copybooks', 'estate')}
      ${card(fmt(e.jcl_jobs), 'JCL jobs', 'estate')}
      ${card(fmt(e.db2_tables), 'DB2 tables', 'estate')}
      ${card(fmt(e.total_loc), 'Lines of code', 'estate')}
      ${card(e.downstream_systems, 'Downstream systems', 'estate')}
    </div>
    <p class="lede" style="margin-top:1rem">${DATA.scale.estate_note}</p>
    <div class="section-title">Documentation evidence</div>
    <div class="cards">
      ${card(d.comment_coverage_pct + '%', 'Comment coverage', 'warn')}
      ${card(d.programs_with_no_business_comments, 'Programs w/ no business docs', 'warn')}
    </div>
    <p class="lede" style="margin-top:.75rem">${d.note}</p>`;
}

async function renderProcessFlow() {
  const pf = DATA.process_flow;
  const stages = pf.stages.map(st => `
    <tr><td>${st.seq}</td>
      <td><span class="badge ${SYS_BADGE[st.system]}">${st.system}</span></td>
      <td><strong>${st.label}</strong><br><code>${st.program}</code></td>
      <td>${st.description}</td></tr>`).join('');
  const handoffs = pf.handoffs.map(h => `
    <div class="handoff"><span class="tag">handoff</span>${h.description}</div>`).join('');

  document.getElementById('tab-flow').innerHTML = `
    <h2>End-to-End Cross-System Process Flow</h2>
    <p class="lede">The transaction journey from a dealer quote through booking, nightly settlement,
    dealer payment, GL posting and the analytics feed &mdash; grouped by business system. Thick arrows
    are cross-system handoffs: the view existing knowledge-graph tooling cannot produce.</p>
    <div class="diagram" id="flow-diagram">Rendering&hellip;</div>
    <div class="section-title">Cross-system handoffs (${pf.handoffs.length})</div>
    ${handoffs}
    <div class="section-title">Business process stages</div>
    <table><thead><tr><th>#</th><th>System</th><th>Step</th><th>What it does</th></tr></thead>
    <tbody>${stages}</tbody></table>`;

  await drawMermaid('flow-diagram', pf.mermaid);
}

function renderDependencies() {
  const g = DATA.dependency;
  const counts = {};
  g.edges.forEach(e => counts[e.type] = (counts[e.type] || 0) + 1);
  const countCards = Object.entries(counts)
    .map(([t, n]) => card(n, t.replace('-', ' '))).join('');
  const rows = g.edges
    .filter(e => ['calls', 'cics-link', 'cics-xctl', 'writes', 'reads', 'publishes', 'writes-file'].includes(e.type))
    .map(e => `<tr><td><code>${e.source}</code></td><td>${e.type}</td><td><code>${e.target}</code></td></tr>`)
    .join('');
  const orphans = (g.orphans || []).map(o => `<span class="badge b-neutral mono">${o}</span>`).join(' ') || 'none';
  document.getElementById('tab-deps').innerHTML = `
    <h2>Dependency Map</h2>
    <p class="lede">Every static relationship discovered across the estate &mdash; the technical-user view
    behind the business process flow.</p>
    <div class="cards">${countCards}</div>
    <div class="section-title">Entry points &amp; potential dead code</div>
    <p class="lede">Programs never called, linked, transferred to, or run by a job: ${orphans}</p>
    <div class="section-title">Edges</div>
    <table><thead><tr><th>Source</th><th>Relationship</th><th>Target</th></tr></thead><tbody>${rows}</tbody></table>`;
}

function renderLineage() {
  const l = DATA.lineage;
  const elems = l.key_elements.map(e => `
    <tr><td><strong>${e.business_name}</strong></td><td><code>${e.copybook}</code></td>
    <td><code>${e.table}.${e.db2_column}</code></td></tr>`).join('');
  const tbl = l.table_lineage.map(t => `
    <tr><td><code>${t.table}</code></td>
    <td>${t.writers.map(w => `<span class="badge b-online mono">${w}</span>`).join(' ') || '&mdash;'}</td>
    <td>${t.readers.map(r => `<span class="badge b-settle mono">${r}</span>`).join(' ') || '&mdash;'}</td>
    <td>${t.downstream.map(d => `<span class="badge b-down">${d}</span>`).join(' ') || '&mdash;'}</td></tr>`).join('');
  document.getElementById('tab-lineage').innerHTML = `
    <h2>Data Lineage</h2>
    <p class="lede">Where the money fields come from and where they flow &mdash; from copybook field to DB2 column
    to the downstream systems that consume them.</p>
    <div class="section-title">Key business data elements</div>
    <table><thead><tr><th>Element</th><th>Copybook origin</th><th>DB2 column</th></tr></thead><tbody>${elems}</tbody></table>
    <div class="section-title">Table lineage (derived)</div>
    <table><thead><tr><th>Table</th><th>Written by</th><th>Read by</th><th>Flows to</th></tr></thead><tbody>${tbl}</tbody></table>`;
}

function renderPrograms() {
  const rows = DATA.programs.map(p => `
    <tr><td><code>${p.name}</code></td>
    <td>${p.is_cics ? '<span class="badge b-online">CICS</span>' : p.is_batch ? '<span class="badge b-settle">Batch</span>' : '<span class="badge b-calc">Subprogram</span>'}</td>
    <td>${p.loc}</td>
    <td>${(p.comment_ratio * 100).toFixed(0)}%</td>
    <td>${p.copies.map(c => `<span class="badge b-neutral mono">${c}</span>`).join(' ')}</td>
    <td>${[...p.calls, ...p.cics_links, ...p.cics_xctls].map(c => `<span class="badge b-online mono">${c}</span>`).join(' ')}</td>
    <td>${[...new Set([...p.reads_tables, ...p.writes_tables])].map(c => `<span class="badge b-db2 mono">${c.split('.').pop()}</span>`).join(' ')}</td></tr>`).join('');
  document.getElementById('tab-programs').innerHTML = `
    <h2>Programs</h2>
    <p class="lede">The technical inventory: each program with its copybooks, downstream calls and the data it touches.</p>
    <table><thead><tr><th>Program</th><th>Type</th><th>LOC</th><th>Doc</th><th>Copybooks</th><th>Calls / Links</th><th>Tables</th></tr></thead><tbody>${rows}</tbody></table>`;
}

async function drawMermaid(containerId, def) {
  try {
    const { svg } = await mermaid.render(containerId + '-svg', def);
    document.getElementById(containerId).innerHTML = svg;
  } catch (err) {
    document.getElementById(containerId).innerHTML =
      '<pre style="white-space:pre-wrap">' + (err && err.message ? err.message : err) + '</pre>';
  }
}

function setupTabs() {
  const buttons = document.querySelectorAll('nav button');
  buttons.forEach(btn => btn.addEventListener('click', () => {
    buttons.forEach(b => b.classList.remove('active'));
    document.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
    btn.classList.add('active');
    document.getElementById(btn.dataset.target).classList.add('active');
  }));
}

function showPlaceholder() {
  document.getElementById('app').innerHTML = `
    <div class="placeholder">
      <h2>Report not generated yet</h2>
      <p>Run the comprehension harness to populate this report:</p>
      <code>python -m comprehension.generate_report legacy report/data</code>
    </div>`;
}

if (!DATA) {
  showPlaceholder();
} else {
  document.getElementById('gen-meta').textContent =
    `Generated ${DATA.meta.generated_at} · ${DATA.meta.program_count} programs analyzed`;
  setupTabs();
  renderOverview();
  renderProcessFlow();
  renderDependencies();
  renderLineage();
  renderPrograms();
}

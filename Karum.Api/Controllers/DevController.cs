using Karum.Api.Services;
using Microsoft.AspNetCore.Mvc;
using System.Text.Json;
using Microsoft.AspNetCore.Authorization;

namespace Karum.Api.Controllers
{
    [ApiController]
    [Route("dev")]
    [Authorize(Roles = "SuperAdmin")]
    public class DevController : ControllerBase
    {
        private readonly IErrorLogService _errorLogService;

        public DevController(IErrorLogService errorLogService)
        {
            _errorLogService = errorLogService;
        }

        // GET /dev/errors — HTML dashboard
        [HttpGet("errors")]
        public ContentResult GetDashboard()
        {
            var html = @"<!DOCTYPE html>
<html lang=""ar"" dir=""rtl"">
<head>
<meta charset=""UTF-8"">
<meta name=""viewport"" content=""width=device-width, initial-scale=1.0"">
<title>Kārum — Error Dashboard</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: 'Segoe UI', Tahoma, sans-serif; background: #0f0f0f; color: #e0e0e0; direction: ltr; }
  header {
    background: linear-gradient(135deg, #B87333, #8B5520);
    padding: 16px 24px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    box-shadow: 0 2px 12px rgba(184,115,51,0.4);
  }
  header h1 { font-size: 1.4rem; color: #fff; letter-spacing: 1px; }
  header .meta { font-size: 0.8rem; color: #f5d9b5; }
  .toolbar {
    background: #1a1a1a;
    padding: 12px 24px;
    display: flex;
    gap: 12px;
    align-items: center;
    border-bottom: 1px solid #2a2a2a;
    flex-wrap: wrap;
  }
  .toolbar span { font-size: 0.85rem; color: #888; }
  button {
    padding: 7px 16px;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    font-size: 0.85rem;
    font-weight: 600;
    transition: opacity 0.2s;
  }
  button:hover { opacity: 0.85; }
  #btn-refresh { background: #B87333; color: #fff; }
  #btn-clear { background: #c0392b; color: #fff; }
  #auto-label { font-size: 0.8rem; color: #aaa; margin-right: auto; }
  #countdown { color: #B87333; font-weight: bold; }
  table { width: 100%; border-collapse: collapse; font-size: 0.85rem; }
  thead { background: #1e1e1e; position: sticky; top: 0; z-index: 10; }
  thead th { padding: 12px 14px; text-align: left; color: #B87333; font-weight: 700; border-bottom: 2px solid #B87333; white-space: nowrap; }
  tbody tr { border-bottom: 1px solid #1e1e1e; cursor: pointer; transition: background 0.15s; }
  tbody tr:hover { background: #1c1c1c; }
  tbody td { padding: 10px 14px; vertical-align: top; }
  .row-red { border-left: 4px solid #e74c3c !important; }
  .row-amber { border-left: 4px solid #e67e22 !important; }
  .row-grey { border-left: 4px solid #444 !important; }
  .badge {
    display: inline-block;
    padding: 2px 8px;
    border-radius: 4px;
    font-size: 0.75rem;
    font-weight: 700;
  }
  .badge-get { background: #1a4a1a; color: #4caf50; }
  .badge-post { background: #1a2a4a; color: #64b5f6; }
  .badge-put, .badge-patch { background: #3a2a00; color: #ffb74d; }
  .badge-delete { background: #3a1a1a; color: #ef9a9a; }
  .badge-other { background: #2a2a2a; color: #aaa; }
  .expand-row { display: none; background: #111; }
  .expand-row.open { display: table-row; }
  .expand-cell { padding: 16px 24px; }
  .expand-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
  @media (max-width: 700px) { .expand-grid { grid-template-columns: 1fr; } }
  .expand-block h4 { color: #B87333; font-size: 0.8rem; margin-bottom: 6px; text-transform: uppercase; letter-spacing: 0.5px; }
  pre {
    background: #0a0a0a;
    border: 1px solid #2a2a2a;
    border-radius: 6px;
    padding: 10px;
    font-size: 0.75rem;
    overflow-x: auto;
    white-space: pre-wrap;
    word-break: break-word;
    color: #ccc;
    max-height: 300px;
    overflow-y: auto;
  }
  .empty { text-align: center; padding: 60px; color: #555; font-size: 1rem; }
  .error-msg { color: #e74c3c; }
  #table-wrap { overflow-x: auto; }
  .tag-type { color: #ce93d8; font-weight: 600; }
  .tag-dur { color: #80cbc4; }
  .tag-uid { color: #90caf9; font-size: 0.75rem; }
  #total-count { color: #B87333; font-weight: bold; }
</style>
</head>
<body>

<header>
  <h1>⚡ Kārum Error Dashboard</h1>
  <div class=""meta"">
    <span id=""total-count"">0</span> errors &nbsp;|&nbsp;
    Auto-refresh: <span id=""countdown"">10</span>s
  </div>
</header>

<div class=""toolbar"">
  <button id=""btn-refresh"" onclick=""loadErrors()"">↻ Refresh</button>
  <button id=""btn-clear"" onclick=""clearErrors()"">مسح الكل</button>
  <span id=""auto-label"">Last updated: <span id=""last-updated"">—</span></span>
</div>

<div id=""table-wrap"">
  <table id=""errors-table"">
    <thead>
      <tr>
        <th>#</th>
        <th>Time</th>
        <th>Method</th>
        <th>Endpoint</th>
        <th>Error Type</th>
        <th>Message</th>
        <th>Duration</th>
      </tr>
    </thead>
    <tbody id=""tbody"">
      <tr><td colspan=""7"" class=""empty"">Loading...</td></tr>
    </tbody>
  </table>
</div>

<script>
let errors = [];
let countdown = 10;
let timer;

function getRowClass(ts) {
  const age = (Date.now() - new Date(ts).getTime()) / 1000;
  if (age < 60) return 'row-red';
  if (age < 600) return 'row-amber';
  return 'row-grey';
}

function methodBadge(m) {
  const cls = { GET:'get', POST:'post', PUT:'put', PATCH:'patch', DELETE:'delete' }[m] || 'other';
  return `<span class=""badge badge-${cls}"">${m}</span>`;
}

function fmtTime(ts) {
  const d = new Date(ts);
  return d.toLocaleTimeString('en-GB', { hour12: false }) + '<br><span style=""color:#555;font-size:0.75rem"">' + d.toLocaleDateString('en-GB') + '</span>';
}

function truncate(str, n) {
  if (!str) return '<span style=""color:#555"">—</span>';
  return str.length > n ? str.substring(0, n) + '…' : str;
}

function escHtml(s) {
  if (!s) return '';
  return s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
}

function renderTable() {
  const tbody = document.getElementById('tbody');
  document.getElementById('total-count').textContent = errors.length;

  if (!errors.length) {
    tbody.innerHTML = '<tr><td colspan=""7"" class=""empty"">No errors logged 🎉</td></tr>';
    return;
  }

  let html = '';
  errors.forEach((e, i) => {
    const rc = getRowClass(e.timestamp);
    const rowId = 'expand-' + e.id;
    html += `
      <tr class=""${rc}"" onclick=""toggle(${e.id})"">
        <td style=""color:#555"">${e.id}</td>
        <td>${fmtTime(e.timestamp)}</td>
        <td>${methodBadge(e.method)}</td>
        <td style=""color:#e0e0e0;max-width:220px;word-break:break-all"">${escHtml(e.endpoint)}</td>
        <td class=""tag-type"">${escHtml(e.exceptionType)}</td>
        <td style=""max-width:300px"">${escHtml(truncate(e.exceptionMessage, 80))}</td>
        <td class=""tag-dur"">${e.durationMs}ms</td>
      </tr>
      <tr id=""${rowId}"" class=""expand-row"">
        <td colspan=""7"" class=""expand-cell"">
          <div class=""expand-grid"">
            <div class=""expand-block"">
              <h4>Stack Trace</h4>
              <pre>${escHtml(e.stackTrace || '—')}</pre>
            </div>
            <div class=""expand-block"">
              <h4>Request Body</h4>
              <pre>${escHtml(e.requestBody || '—')}</pre>
            </div>
            <div class=""expand-block"">
              <h4>Inner Exception</h4>
              <pre>${escHtml(e.innerException || '—')}</pre>
            </div>
            <div class=""expand-block"">
              <h4>User ID</h4>
              <pre class=""tag-uid"">${escHtml(e.userId || '(anonymous)')}</pre>
            </div>
          </div>
        </td>
      </tr>`;
  });
  tbody.innerHTML = html;
}

function toggle(id) {
  const row = document.getElementById('expand-' + id);
  if (!row) return;
  row.classList.toggle('open');
}

async function loadErrors() {
  try {
    const res = await fetch('/dev/errors/data');
    errors = await res.json();
    renderTable();
    document.getElementById('last-updated').textContent = new Date().toLocaleTimeString('en-GB');
  } catch(err) {
    document.getElementById('tbody').innerHTML = '<tr><td colspan=""7"" class=""empty error-msg"">Failed to load: ' + err.message + '</td></tr>';
  }
}

async function clearErrors() {
  if (!confirm('مسح كل السجلات؟')) return;
  await fetch('/dev/errors/clear', { method: 'DELETE' });
  errors = [];
  renderTable();
}

function startCountdown() {
  clearInterval(timer);
  countdown = 10;
  document.getElementById('countdown').textContent = countdown;
  timer = setInterval(() => {
    countdown--;
    document.getElementById('countdown').textContent = countdown;
    if (countdown <= 0) {
      loadErrors();
      countdown = 10;
    }
  }, 1000);
}

loadErrors();
startCountdown();
</script>
</body>
</html>";

            return new ContentResult
            {
                Content = html,
                ContentType = "text/html",
                StatusCode = 200
            };
        }

        // GET /dev/errors/data — JSON list of last 50 errors
        [HttpGet("errors/data")]
        public async Task<IActionResult> GetErrorsData()
        {
            var errors = await _errorLogService.GetRecentErrorsAsync(50);
            return Ok(errors);
        }

        // GET /dev/errors/{id} — single error JSON
        [HttpGet("errors/{id:int}")]
        public async Task<IActionResult> GetError(int id)
        {
            var error = await _errorLogService.GetErrorByIdAsync(id);
            if (error == null) return NotFound(new { success = false, message = "Error log not found" });
            return Ok(error);
        }

        // DELETE /dev/errors/clear — clear all logs (called by dashboard button)
        [HttpDelete("errors/clear")]
        public async Task<IActionResult> ClearErrors()
        {
            await _errorLogService.ClearAllAsync();
            return Ok(new { success = true, message = "All error logs cleared" });
        }
    }
}

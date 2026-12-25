/* Common Ground · Tool Library — front-end for the 4D Web Area.
 * All business reads and writes go through the 4D project methods API_State,
 * API_Checkout and API_ReturnInspect. The tour is UI-only and never writes data.
 */
(function () {
  'use strict';

  var TOUR_KEY = 'commonGround.tour.v1';
  var DATE_LOCALE = 'en-GB';
  var state = {
    data: null,
    selectedId: null,
    selectedMember: null,
    filter: 'all',
    busy: false,
    note: '',
    noteError: '',
    loading: true,
    loadError: '',
    tour: { done: false, step: 0 },
    tourOpen: false,
    toastTimer: null
  };

  var els = {
    app: document.getElementById('app'),
    snapshotPill: document.getElementById('snapshotPill'),
    statAvailable: document.getElementById('statAvailable'),
    statOnLoan: document.getElementById('statOnLoan'),
    statOverdue: document.getElementById('statOverdue'),
    statMaintenance: document.getElementById('statMaintenance'),
    overdueNote: document.getElementById('overdueNote'),
    shelfStatus: document.getElementById('shelfStatus'),
    circulation: document.getElementById('circulation'),
    holds: document.getElementById('holds'),
    holdCount: document.getElementById('holdCount'),
    deskBody: document.getElementById('deskBody'),
    toast: document.getElementById('toast'),
    helpButton: document.getElementById('helpButton'),
    tour: document.getElementById('tour'),
    tourCard: document.querySelector('.tour-card'),
    tourSteps: document.getElementById('tourSteps'),
    tourTitle: document.getElementById('tourTitle'),
    tourBody: document.getElementById('tourBody'),
    tourBack: document.getElementById('tourBack'),
    tourNext: document.getElementById('tourNext'),
    tourSkip: document.getElementById('tourSkip'),
    tourClose: document.getElementById('tourClose')
  };

  function escapeHtml(value) {
    return String(value == null ? '' : value)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;').replace(/'/g, '&#039;');
  }

  function parseDate(iso) {
    return new Date(String(iso) + 'T00:00:00Z');
  }

  function addDays(iso, days) {
    var d = parseDate(iso);
    d.setUTCDate(d.getUTCDate() + Number(days));
    return d.toISOString().slice(0, 10);
  }

  function formatDate(iso, withWeekday) {
    if (!iso) return '—';
    var options = withWeekday
      ? { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' }
      : { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' };
    try {
      return new Intl.DateTimeFormat(DATE_LOCALE, options).format(parseDate(iso));
    } catch (err) {
      return iso;
    }
  }

  function daysToDueLabel(days) {
    if (days === 0) return 'Due today';
    if (days > 0) return 'Due in ' + days + (days === 1 ? ' day' : ' days');
    var late = Math.abs(days);
    return late + (late === 1 ? ' day' : ' days') + ' overdue';
  }

  function toolById(id) {
    if (!state.data || !state.data.tools) return null;
    for (var i = 0; i < state.data.tools.length; i += 1) {
      if (Number(state.data.tools[i].id) === Number(id)) return state.data.tools[i];
    }
    return null;
  }

  function selectedTool() {
    return state.selectedId == null ? null : toolById(state.selectedId);
  }

  function activeMember() {
    if (!state.data || !state.data.members || state.data.members.length === 0) return null;
    for (var i = 0; i < state.data.members.length; i += 1) {
      if (Number(state.data.members[i].id) === Number(state.selectedMember)) return state.data.members[i];
    }
    return null;
  }

  function statusLabel(tool) {
    if (tool.status === 'MaintenanceHold') return 'On hold';
    if (tool.status === 'OnLoan') return tool.activeLoan && tool.activeLoan.overdue ? 'Overdue' : 'On loan';
    return 'Available';
  }

  function statusClass(tool) {
    if (tool.status === 'MaintenanceHold') return 'hold';
    if (tool.status === 'OnLoan') return tool.activeLoan && tool.activeLoan.overdue ? 'overdue' : 'onloan';
    return 'available';
  }

  // API BRIDGE

  function call4D(methodName) {
    var args = Array.prototype.slice.call(arguments, 1);
    return new Promise(function (resolve, reject) {
      if (typeof window.$4d === 'undefined') {
        reject(new Error('The shelf must be opened inside 4D. The Web Area bridge is not available.'));
        return;
      }
      var settled = false;
      var timer = window.setTimeout(function () {
        if (settled) return;
        settled = true;
        reject(new Error('4D did not answer in time. The desk is still holding the action.'));
      }, 15000);
      args.push(function (result) {
        if (settled) return;
        settled = true;
        window.clearTimeout(timer);
        resolve(result);
      });
      try {
        if (typeof window.$4d[methodName] !== 'function') {
          window.clearTimeout(timer);
          settled = true;
          reject(new Error('Missing 4D method: ' + methodName));
          return;
        }
        window.$4d[methodName].apply(window.$4d, args);
      } catch (err) {
        if (settled) return;
        settled = true;
        window.clearTimeout(timer);
        reject(err);
      }
    });
  }

  // TOUR / NOTICE

  function readTourState() {
    try {
      var raw = window.localStorage.getItem(TOUR_KEY);
      if (!raw) return;
      var saved = JSON.parse(raw);
      if (saved && typeof saved.step === 'number') {
        state.tour.step = Math.max(0, Math.min(TOUR_STEPS.length - 1, Math.floor(saved.step)));
      }
      state.tour.done = Boolean(saved && saved.done);
    } catch (err) {
      // Storage can be unavailable on some local origins; the tour still works for this session.
    }
  }

  var TOUR_STEPS = [
    {
      title: 'Meet the shelf',
      body: '<p>Each card is one physical item. The round ring shows how much of its loan window has been used. A red ring means the date has passed.</p><p>The striped lane at the bottom is not a shelf: it is the <strong>maintenance hold bay</strong>.</p>'
    },
    {
      title: 'Lend two tools',
      body: '<p>With the borrower already showing, select <strong>Cordless drill</strong> and press <strong>Check out</strong>, then do the same for <strong>Random orbital sander</strong>.</p><p>Both cards should move to “On loan” and the ready count should drop by two.</p>'
    },
    {
      title: 'A hold always wins',
      body: '<p>Select the <strong>Circular saw</strong> in the hold bay. Its checkout is blocked by policy, not by a form error, and the desk explains the repair reason.</p><p>That refusal is part of the acceptance check.</p>'
    },
    {
      title: 'Return through the inspection gate',
      body: '<p>Select <strong>Cordless drill</strong>. Write <strong>Chuck guard cracked</strong> in the inspection note and press <strong>Fail &amp; hold</strong>.</p><p>The drill moves into the hold bay. Try to check it out again — the desk must refuse.</p>'
    },
    {
      title: 'Desk is clear',
      body: '<p>Every action is written by 4D and the shelf is rebuilt from the database. Overdue and ready counts always use the same pinned snapshot date.</p><p>Use <strong>Help &amp; tour</strong> to replay these steps. Your records are never altered by the tour.</p>'
    }
  ];

  function saveTourState() {
    try {
      window.localStorage.setItem(TOUR_KEY, JSON.stringify(state.tour));
    } catch (err) {
      // Tour progress is a convenience; it is never part of the business record.
    }
  }

  function showNotice(message, type) {
    if (!message) return;
    window.clearTimeout(state.toastTimer);
    els.toast.textContent = message;
    els.toast.className = 'toast show ' + (type || 'success');
    state.toastTimer = window.setTimeout(function () {
      els.toast.className = 'toast ' + (type || 'success');
    }, 5600);
  }

  function paintTour() {
    if (!state.tourOpen) return;
    var step = TOUR_STEPS[state.tour.step];
    els.tourSteps.innerHTML = '';
    for (var i = 0; i < TOUR_STEPS.length; i += 1) {
      var dot = document.createElement('span');
      dot.className = 'tour-dot' + (i === state.tour.step ? ' active' : '');
      els.tourSteps.appendChild(dot);
    }
    els.tourTitle.textContent = step.title;
    els.tourBody.innerHTML = step.body;
    els.tourBack.disabled = state.tour.step === 0;
    els.tourBack.style.visibility = state.tour.step === 0 ? 'hidden' : 'visible';
    els.tourNext.textContent = state.tour.step === TOUR_STEPS.length - 1 ? 'Start sorting' : 'Next';
    els.tourSkip.textContent = state.tour.step === 0 ? 'Skip tour' : 'Close';
  }

  function openTour(forceStart) {
    if (forceStart) state.tour.step = 0;
    state.tourOpen = true;
    els.tour.hidden = false;
    if (els.app) els.app.inert = true;
    document.body.classList.add('tour-open');
    paintTour();
    window.setTimeout(function () {
      if (els.tourCard) els.tourCard.focus();
    }, 0);
  }

  function closeTour(markDone) {
    if (markDone) {
      state.tour.done = true;
      saveTourState();
    }
    state.tourOpen = false;
    els.tour.hidden = true;
    if (els.app) els.app.inert = false;
    document.body.classList.remove('tour-open');
    if (els.helpButton) els.helpButton.focus();
  }

  function tourAdvance(direction) {
    var next = state.tour.step + direction;
    if (next >= TOUR_STEPS.length) {
      closeTour(true);
      return;
    }
    state.tour.step = Math.max(0, Math.min(TOUR_STEPS.length - 1, next));
    saveTourState();
    paintTour();
  }

  // RENDERING

  function ringMarkup(loan, extraClass) {
    var pct = Math.max(0, Math.min(100, Number(loan.ringPercent) || 0));
    var radius = 17;
    var circumference = 2 * Math.PI * radius;
    var offset = circumference * (1 - pct / 100);
    var label = loan.daysToDue < 0
      ? Math.abs(loan.daysToDue) + 'd late'
      : (loan.daysToDue === 0 ? 'due' : loan.daysToDue + 'd');
    return '<span class="loan-ring ' + (loan.overdue ? 'overdue ' : '') + (extraClass || '') + '" aria-hidden="true">' +
      '<svg viewBox="0 0 44 44"><circle class="track" cx="22" cy="22" r="' + radius + '"></circle>' +
      '<circle class="value" cx="22" cy="22" r="' + radius + '" stroke-dasharray="' + circumference.toFixed(2) + '" stroke-dashoffset="' + offset.toFixed(2) + '"></circle></svg>' +
      '<span class="loan-ring-label">' + escapeHtml(label) + '</span></span>';
  }

  function silhouetteMarkup(tool) {
    return '<svg class="silhouette" aria-hidden="true" focusable="false"><use href="#icon-' + escapeHtml(tool.silhouette) + '"></use></svg>';
  }

  function toolCard(tool) {
    var selected = Number(tool.id) === Number(state.selectedId);
    var onLoan = tool.status === 'OnLoan';
    var overdue = onLoan && tool.activeLoan && tool.activeLoan.overdue;
    var classes = 'tool-card' + (selected ? ' selected' : '') + (overdue ? ' is-overdue' : '');
    var foot = onLoan && tool.activeLoan
      ? '<span><strong>' + (overdue ? daysToDueLabel(tool.activeLoan.daysToDue) : 'Due ' + formatDate(tool.activeLoan.due)) +
        '</strong><br>' + escapeHtml(tool.activeLoan.memberName) + '</span>'
      : '<span>' + escapeHtml(tool.loanDays) + '-day loan · ready to go</span>';
    return '<button type="button" class="' + classes + '" data-tool-id="' + Number(tool.id) + '" aria-pressed="' + selected + '" aria-label="' + escapeHtml(tool.name + ', ' + statusLabel(tool)) + '">' +
      '<span class="card-top"><span class="card-code">' + escapeHtml(tool.code) + '</span>' +
      '<span class="status-pill ' + statusClass(tool) + '">' + escapeHtml(statusLabel(tool)) + '</span></span>' +
      '<span class="silhouette-wrap">' + silhouetteMarkup(tool) + '<span class="stamp" aria-hidden="true">' + escapeHtml(tool.bin) + '</span>' +
      (onLoan && tool.activeLoan ? ringMarkup(tool.activeLoan) : '') + '</span>' +
      '<span class="card-name">' + escapeHtml(tool.name) + '</span>' +
      '<span class="card-meta">' + escapeHtml(tool.category) + ' · Bin ' + escapeHtml(tool.bin) + '</span>' +
      '<span class="card-foot">' + foot + '</span></button>';
  }

  function holdCard(tool) {
    var selected = Number(tool.id) === Number(state.selectedId);
    var since = tool.maintenanceSince ? 'Since ' + formatDate(tool.maintenanceSince) : 'Awaiting inspection';
    return '<button type="button" class="hold-card" data-tool-id="' + Number(tool.id) + '" aria-pressed="' + selected + '" aria-label="' + escapeHtml(tool.name + ', on maintenance hold: ' + tool.holdReason) + '">' +
      '<span class="hold-illustration" aria-hidden="true">' + silhouetteMarkup(tool) + '</span>' +
      '<span><span class="hold-code">' + escapeHtml(tool.code) + ' · ' + escapeHtml(tool.category) + '</span>' +
      '<h3>' + escapeHtml(tool.name) + '</h3><span class="hold-reason">' + escapeHtml(tool.holdReason || 'Awaiting repair assessment') + '</span>' +
      '<span class="hold-since">' + escapeHtml(since) + '</span></span></button>';
  }

  function renderSummary() {
    if (!state.data) {
      els.statAvailable.textContent = '—';
      els.statOnLoan.textContent = '—';
      els.statOverdue.textContent = '—';
      els.statMaintenance.textContent = '—';
      return;
    }
    var s = state.data.summary || {};
    els.statAvailable.textContent = s.available == null ? '—' : s.available;
    els.statOnLoan.textContent = s.onLoan == null ? '—' : s.onLoan;
    els.statOverdue.textContent = s.overdue == null ? '—' : s.overdue;
    els.statMaintenance.textContent = s.maintenance == null ? '—' : s.maintenance;
    els.snapshotPill.textContent = 'Shelf snapshot · ' + formatDate(state.data.referenceDate);
    els.overdueNote.textContent = 'as of ' + formatDate(state.data.referenceDate);
  }

  function renderFilters() {
    var tabs = document.querySelectorAll('.filter-tab');
    for (var i = 0; i < tabs.length; i += 1) {
      tabs[i].setAttribute('aria-pressed', tabs[i].getAttribute('data-filter') === state.filter ? 'true' : 'false');
    }
  }

  function filteredTools() {
    if (!state.data) return [];
    var tools = state.data.tools.filter(function (t) { return t.status !== 'MaintenanceHold'; });
    if (state.filter === 'available') return tools.filter(function (t) { return t.status === 'Available'; });
    if (state.filter === 'onloan') return tools.filter(function (t) { return t.status === 'OnLoan'; });
    if (state.filter === 'overdue') return tools.filter(function (t) { return t.status === 'OnLoan' && t.activeLoan && t.activeLoan.overdue; });
    return tools;
  }

  function renderShelf() {
    renderFilters();
    if (state.loading) {
      els.shelfStatus.textContent = 'Opening the workshop…';
      els.circulation.innerHTML = '';
      els.holds.innerHTML = '';
      els.holdCount.textContent = '0';
      return;
    }
    if (state.loadError) {
      els.shelfStatus.textContent = '';
      els.circulation.innerHTML = '<div class="empty-state"><strong>The shelf is not answering</strong>' +
        escapeHtml(state.loadError) + '<br><button type="button" class="secondary-button compact" data-action="retry">Try again</button></div>';
      els.holds.innerHTML = '';
      els.holdCount.textContent = '0';
      return;
    }
    var data = state.data;
    var feed = filteredTools();
    var label = { all: 'all circulation items', available: 'available items', onloan: 'active loans', overdue: 'overdue items' }[state.filter];
    if (data.seedState === 'attention') {
      els.shelfStatus.textContent = 'The store has records but no seed marker. The shelf is left untouched; ask a 4D developer to inspect the partial data.';
    } else if (feed.length === 0) {
      els.shelfStatus.textContent = 'No items match this view.';
    } else {
      els.shelfStatus.textContent = 'Showing ' + feed.length + ' ' + label + ' · click a card to bring it to the desk.';
    }
    els.circulation.innerHTML = feed.length
      ? feed.map(toolCard).join('')
      : '<div class="empty-state"><strong>Nothing on this part of the shelf</strong>Try another view, or clear the filter to see every circulating item.' +
        '<br><button type="button" class="secondary-button compact" data-action="clear-filter">Show all items</button></div>';

    var holds = data.tools.filter(function (t) { return t.status === 'MaintenanceHold'; });
    els.holdCount.textContent = holds.length;
    els.holds.innerHTML = holds.length
      ? holds.map(holdCard).join('')
      : '<div class="hold-empty">No tools are waiting for repair. A failed inspection will land here immediately.</div>';
  }

  function deskEmpty(label, copy) {
    return '<div class="empty-desk"><strong>' + escapeHtml(label) + '</strong>' + escapeHtml(copy) + '</div>';
  }

  function renderDesk() {
    if (state.loading) {
      els.deskBody.innerHTML = deskEmpty('Warming up the desk', 'The borrower list and shelf policy are on their way.');
      return;
    }
    if (state.loadError) {
      els.deskBody.innerHTML = deskEmpty('Desk offline', 'The 4D API could not be reached. Use Try again on the shelf.');
      return;
    }
    var data = state.data;
    var tool = selectedTool();
    var member = activeMember();
    var members = (data.members || []).map(function (m) {
      return '<option value="' + Number(m.id) + '"' + (Number(m.id) === Number(state.selectedMember) ? ' selected' : '') + '>' +
        escapeHtml(m.name) + (m.active ? '' : ' (paused)') + '</option>';
    }).join('');
    var html = '<div class="borrower-field"><label for="memberSelect">Borrower</label>' +
      '<select id="memberSelect">' + members + '</select>' +
      '<small>Membership billing and identity checks are outside this desk.</small></div>';

    if (!tool) {
      html += deskEmpty('No tool selected', 'Pick a silhouette from the circulation shelf or the hold bay. Its policy and next action will appear here.');
      html += activityMarkup(data.activity || []);
      els.deskBody.innerHTML = html;
      return;
    }

    var status = statusLabel(tool);
    var illoClass = 'selection-illustration' + (tool.status === 'MaintenanceHold' ? ' tone-hold' : '');
    html += '<section class="selection-card" aria-label="Selected tool">' +
      '<div class="selection-top"><div><span class="card-code">' + escapeHtml(tool.code) + ' · Bin ' + escapeHtml(tool.bin) + '</span>' +
      '<h3>' + escapeHtml(tool.name) + '</h3><p class="selection-meta">' + escapeHtml(tool.category) + ' · ' + escapeHtml(tool.loanDays) + '-day loan</p></div>' +
      '<span class="' + illoClass + '" aria-hidden="true">' + silhouetteMarkup(tool) + '</span></div>';

    if (tool.status === 'Available') {
      var due = data.referenceDate ? addDays(data.referenceDate, tool.loanDays) : '';
      html += '<div class="policy-box"><p class="policy-title">Ready to lend</p>' +
        '<p class="policy-copy">The full loan window starts on the snapshot date.</p>' +
        '<div class="due-line"><span>If checked out now</span><strong>' + formatDate(due) + '</strong></div>' +
        '<div class="button-row"><button type="button" class="primary-button" data-action="checkout"' + (state.busy || !member || !member.active ? ' disabled' : '') + '>' +
        (state.busy ? 'Checking the policy…' : 'Check out' + (member ? ' to ' + escapeHtml(member.name.split(' ')[0]) : '')) + '</button></div></div>';
    } else if (tool.status === 'OnLoan' && tool.activeLoan) {
      var loan = tool.activeLoan;
      html += '<div class="loan-summary">' + ringMarkup(loan, 'mini-ring') +
        '<div><strong>' + escapeHtml(loan.memberName) + '</strong><span>' + escapeHtml(daysToDueLabel(loan.daysToDue)) + ' · due ' + escapeHtml(formatDate(loan.due)) + '</span></div></div>' +
        '<div class="return-box"><label class="return-label" for="inspectNote">Inspection note <span class="optional">· required on fail</span></label>' +
        '<textarea id="inspectNote" placeholder="What did you find when the tool came back?" aria-describedby="inspectError" class="' + (state.noteError ? 'invalid' : '') + '">' + escapeHtml(state.note) + '</textarea>' +
        '<p class="field-error" id="inspectError">' + escapeHtml(state.noteError) + '</p>' +
        '<div class="button-row"><button type="button" class="secondary-button" data-action="return-pass"' + (state.busy ? ' disabled' : '') + '>Pass &amp; return</button>' +
        '<button type="button" class="danger-button" data-action="return-fail"' + (state.busy ? ' disabled' : '') + '>Fail &amp; hold</button></div>' +
        '<p class="return-hint">A failed inspection moves this item to the hold bay in the same transaction. It cannot be lent again.</p></div>';
    } else if (tool.status === 'MaintenanceHold') {
      html += '<div class="blocked-box"><strong>Checkout blocked by policy</strong><p>' + escapeHtml(tool.holdReason || 'Awaiting repair assessment.') + '</p>' +
        '<span class="blocked-date">' + (tool.maintenanceSince ? 'Held since ' + escapeHtml(formatDate(tool.maintenanceSince)) : 'Awaiting inspection') + '</span></div>' +
        '<div class="button-row"><button type="button" class="primary-button" disabled>Unavailable while on hold</button></div>';
    } else {
      html += '<div class="blocked-box"><strong>No lending action</strong><p>This tool is in an unrecognised state. Do not lend it until a 4D developer reviews the record.</p></div>';
    }
    html += '</section>';
    html += activityMarkup(data.activity || []);
    els.deskBody.innerHTML = html;
  }

  function activityMarkup(activity) {
    var items = activity.map(function (a) {
      return '<li><span class="activity-dot' + (a.passed ? '' : ' failed') + '" aria-hidden="true"></span><div><strong>' +
        escapeHtml(a.tool) + (a.passed ? ' · passed' : ' · failed') + '</strong><span>' + escapeHtml(a.member) + ' · ' + escapeHtml(formatDate(a.inspectedOn)) +
        ' · ' + escapeHtml(a.note) + '</span></div></li>';
    }).join('');
    return '<details class="activity" open><summary>Recent inspections</summary>' +
      (items ? '<ul class="activity-list">' + items + '</ul>' : '<p class="activity-empty">No inspections have been recorded yet.</p>') +
      '</details>';
  }

  function renderAll() {
    renderSummary();
    renderShelf();
    renderDesk();
  }

  function selectTool(id) {
    state.selectedId = Number(id);
    state.note = '';
    state.noteError = '';
    renderShelf();
    renderDesk();
  }

  // DATA FLOW AND ACTIONS

  async function refresh() {
    state.loading = true;
    state.loadError = '';
    renderShelf();
    renderDesk();
    try {
      var data = await call4D('API_State');
      if (!data || data.ok === false) throw new Error((data && data.message) || 'The shelf returned no data.');
      state.data = data;
      var exists = false;
      (data.members || []).forEach(function (m) {
        if (m.active) exists = true;
      });
      var member = activeMember();
      if (!member || !member.active) {
        var first = (data.members || []).filter(function (m) { return m.active; })[0];
        state.selectedMember = first ? Number(first.id) : null;
      }
      if (state.selectedId != null && !toolById(state.selectedId)) state.selectedId = null;
      state.loading = false;
      renderAll();
    } catch (err) {
      state.loading = false;
      state.loadError = err && err.message ? err.message : 'Unexpected error while loading the shelf.';
      renderAll();
    }
  }

  async function handleCheckout() {
    if (state.busy) return;
    var tool = selectedTool();
    var member = activeMember();
    if (!tool || tool.status !== 'Available') {
      showNotice('Choose an available tool before checking out.', 'error');
      return;
    }
    if (!member || !member.active) {
      showNotice('Choose an active member before checking out.', 'error');
      return;
    }
    state.busy = true;
    renderDesk();
    try {
      var result = await call4D('API_Checkout', { toolID: Number(tool.id), memberID: Number(member.id) });
      state.busy = false;
      showNotice((result && result.message) || 'Checkout did not return a message.', result && result.ok ? 'success' : 'error');
    } catch (err) {
      state.busy = false;
      showNotice((err && err.message) || 'Checkout failed.', 'error');
    }
    await refresh();
  }

  async function handleReturn(passed) {
    if (state.busy) return;
    var tool = selectedTool();
    if (!tool || tool.status !== 'OnLoan' || !tool.activeLoan) {
      showNotice('Choose a tool that is out on loan.', 'error');
      return;
    }
    if (!passed && !state.note.trim()) {
      state.noteError = 'Add a short fault note before sending this tool to the hold bay.';
      renderDesk();
      var field = document.getElementById('inspectNote');
      if (field) field.focus();
      return;
    }
    state.noteError = '';
    state.busy = true;
    renderDesk();
    try {
      var result = await call4D('API_ReturnInspect', {
        loanID: Number(tool.activeLoan.id),
        passed: Boolean(passed),
        note: state.note.trim()
      });
      state.busy = false;
      if (result && result.ok) {
        state.note = '';
      }
      showNotice((result && result.message) || 'Inspection did not return a message.', result && result.ok ? 'success' : 'error');
    } catch (err) {
      state.busy = false;
      showNotice((err && err.message) || 'Return failed.', 'error');
    }
    await refresh();
  }

  function focusDeskOnNote() {
    window.setTimeout(function () {
      var field = document.getElementById('inspectNote');
      if (field) field.focus();
    }, 0);
  }

  // EVENTS

  document.querySelectorAll('.filter-tab').forEach(function (button) {
    button.addEventListener('click', function () {
      state.filter = button.getAttribute('data-filter') || 'all';
      renderShelf();
    });
  });

  els.circulation.addEventListener('click', function (event) {
    var clear = event.target.closest('[data-action="clear-filter"]');
    if (clear) {
      state.filter = 'all';
      renderShelf();
      return;
    }
    var retry = event.target.closest('[data-action="retry"]');
    if (retry) {
      refresh();
      return;
    }
    var card = event.target.closest('[data-tool-id]');
    if (card) selectTool(card.getAttribute('data-tool-id'));
  });

  els.holds.addEventListener('click', function (event) {
    var card = event.target.closest('[data-tool-id]');
    if (card) selectTool(card.getAttribute('data-tool-id'));
  });

  els.deskBody.addEventListener('change', function (event) {
    if (event.target && event.target.id === 'memberSelect') {
      state.selectedMember = Number(event.target.value);
      renderDesk();
    }
  });

  els.deskBody.addEventListener('input', function (event) {
    if (event.target && event.target.id === 'inspectNote') {
      state.note = event.target.value;
      if (state.noteError) {
        state.noteError = '';
        event.target.classList.remove('invalid');
        var message = document.getElementById('inspectError');
        if (message) message.textContent = '';
      }
    }
  });

  els.deskBody.addEventListener('click', function (event) {
    var target = event.target.closest('[data-action]');
    if (!target) return;
    var action = target.getAttribute('data-action');
    if (action === 'checkout') handleCheckout();
    if (action === 'return-pass') handleReturn(true);
    if (action === 'return-fail') handleReturn(false);
  });

  els.helpButton.addEventListener('click', function () {
    openTour(true);
  });

  els.tourBack.addEventListener('click', function () { tourAdvance(-1); });
  els.tourNext.addEventListener('click', function () { tourAdvance(1); });
  els.tourSkip.addEventListener('click', function () { closeTour(state.tour.step > 0); });
  els.tourClose.addEventListener('click', function () { closeTour(true); });
  els.tour.addEventListener('click', function (event) {
    if (event.target === els.tour) closeTour(true);
  });

  document.addEventListener('keydown', function (event) {
    if (!state.tourOpen) return;
    if (event.key === 'Escape') {
      event.preventDefault();
      closeTour(true);
    }
    if (event.key === 'Tab') {
      var focusable = els.tourCard.querySelectorAll('button:not([disabled]), [href], select, textarea');
      if (!focusable.length) return;
      var first = focusable[0];
      var last = focusable[focusable.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    }
  });

  // BOOT

  readTourState();
  renderSummary();
  renderShelf();
  renderDesk();
  refresh();

  window.__toolLibraryReady = true;
})();

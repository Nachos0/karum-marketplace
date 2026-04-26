// ── Session ────────────────────────────────────────────────────────────────────
let AUTH_TOKEN = localStorage.getItem('admin_token');
let ADMIN_NAME = localStorage.getItem('admin_name') || 'المسؤول';
let overviewInterval = null;
let _creditTargetId = null;

const API = '/api/admin';

// ── Helpers ────────────────────────────────────────────────────────────────────
const el = (id) => document.getElementById(id);
const setText = (id, v) => { const e = el(id); if (e) e.textContent = v; };
const fmtIQD = (n) => Number(n || 0).toLocaleString('ar-IQ') + ' د.ع';
const fmtDate = (s) => s ? new Date(s).toLocaleDateString('ar-IQ') : '—';
const fmtDateTime = (s) => s ? new Date(s).toLocaleString('ar-IQ') : '—';

function showToast(msg, type = 'success') {
    const t = document.createElement('div');
    t.style.cssText = `position:fixed;bottom:24px;left:50%;transform:translateX(-50%);
        background:${type === 'success' ? '#166534' : '#991b1b'};color:#fff;
        padding:12px 28px;border-radius:12px;font-weight:700;font-size:13px;
        z-index:9999;box-shadow:0 4px 20px rgba(0,0,0,.3);`;
    t.textContent = msg;
    document.body.appendChild(t);
    setTimeout(() => t.remove(), 3000);
}

function authHeaders() {
    return { 'Content-Type': 'application/json', 'Authorization': `Bearer ${AUTH_TOKEN}` };
}

async function apiGet(path) {
    const res = await fetch(path, { headers: authHeaders() });
    if (res.status === 401 || res.status === 403) { logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

async function apiPost(path, body) {
    const res = await fetch(path, { method: 'POST', headers: authHeaders(), body: JSON.stringify(body) });
    if (res.status === 401 || res.status === 403) { logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

async function apiPatch(path, body) {
    const res = await fetch(path, { method: 'PATCH', headers: authHeaders(), body: JSON.stringify(body) });
    if (res.status === 401 || res.status === 403) { logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

// ── Auth ───────────────────────────────────────────────────────────────────────
function checkAuth() {
    if (!AUTH_TOKEN) {
        el('auth-overlay').style.display = 'flex';
        el('admin-main').style.display = 'none';
    } else {
        el('auth-overlay').style.display = 'none';
        el('admin-main').style.display = 'flex';
        setText('admin-name', ADMIN_NAME);
        initDashboard();
    }
}

function logout() {
    AUTH_TOKEN = null;
    localStorage.removeItem('admin_token');
    localStorage.removeItem('admin_name');
    if (overviewInterval) clearInterval(overviewInterval);
    checkAuth();
}

function initDashboard() {
    loadOverview();
    if (overviewInterval) clearInterval(overviewInterval);
    overviewInterval = setInterval(loadOverview, 30000);
}

// ── DOM Ready ──────────────────────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {

    // ── Sidebar nav ────────────────────────────────────────────────────────────
    document.querySelectorAll('.nav-links a').forEach(link => {
        link.addEventListener('click', e => {
            e.preventDefault();
            document.querySelectorAll('.nav-links a').forEach(l => l.classList.remove('active'));
            document.querySelectorAll('.section').forEach(s => s.classList.remove('active'));
            link.classList.add('active');
            const sec = el(link.getAttribute('data-section'));
            if (sec) sec.classList.add('active');

            const target = link.getAttribute('data-section');
            if (target === 'merchants') loadMerchants('');
            else if (target === 'retailers') loadRetailers();
            else if (target === 'disputes') loadDisputes('');
            else if (target === 'exchange-rate') loadExchangeRate();
            else if (target === 'rewards') loadRewards();
            else if (target === 'admin-settings') loadPlatformSettings();
        });
    });

    // ── Merchant filter tabs ───────────────────────────────────────────────────
    document.querySelectorAll('#merchants ~ .filter-bar .filter-tab, #merchants .filter-bar .filter-tab').forEach(tab => {
        tab.addEventListener('click', () => {
            document.querySelectorAll('#merchants .filter-bar .filter-tab, .section#merchants + .filter-bar .filter-tab').forEach(t => t.classList.remove('active'));
        });
    });
    // Use event delegation for filter tabs
    document.querySelectorAll('.filter-bar').forEach(bar => {
        bar.addEventListener('click', e => {
            const tab = e.target.closest('.filter-tab');
            if (!tab) return;
            bar.querySelectorAll('.filter-tab').forEach(t => t.classList.remove('active'));
            tab.classList.add('active');
            const filter = tab.getAttribute('data-filter');
            const section = tab.closest('.section');
            if (!section) return;
            if (section.id === 'merchants') loadMerchants(filter);
            else if (section.id === 'disputes') loadDisputes(filter);
        });
    });

    // ── Login form ─────────────────────────────────────────────────────────────
    el('admin-login-form')?.addEventListener('submit', async e => {
        e.preventDefault();
        const email = el('login-email').value;
        const password = el('login-password').value;
        const errEl = el('login-error');
        errEl.textContent = '';
        try {
            const res = await fetch('/api/auth/login', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ email, password })
            });
            const json = await res.json().catch(() => ({}));
            if (res.ok) {
                const d = json.data || json;
                // Validate Admin role
                const payload = JSON.parse(atob((d.token || '').split('.')[1] || 'e30='));
                const role = payload['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] || payload.role || '';
                if (!role.includes('Admin')) {
                    errEl.textContent = 'هذا الحساب ليس حساب مسؤول';
                    return;
                }
                AUTH_TOKEN = d.token;
                ADMIN_NAME = d.name || d.email || 'المسؤول';
                localStorage.setItem('admin_token', AUTH_TOKEN);
                localStorage.setItem('admin_name', ADMIN_NAME);
                checkAuth();
            } else {
                errEl.textContent = json.message || 'بيانات الدخول غير صحيحة';
            }
        } catch (err) {
            errEl.textContent = 'تعذر الاتصال بالخادم';
        }
    });

    el('logout-btn')?.addEventListener('click', logout);

    // ── Exchange rate update ───────────────────────────────────────────────────
    el('update-rate-btn')?.addEventListener('click', async () => {
        const rate = parseFloat(el('new-rate-input')?.value);
        if (!rate || rate < 100) { showToast('أدخل سعر صرف صحيح', 'error'); return; }
        try {
            await apiPost(`${API}/exchange-rate`, { usdToIQD: rate });
            showToast('تم تحديث سعر الصرف!');
            el('new-rate-input').value = '';
            loadExchangeRate();
        } catch (err) {
            showToast(err.message || 'فشل التحديث', 'error');
        }
    });

    // ── Resolve modal action select ────────────────────────────────────────────
    el('resolve-action')?.addEventListener('change', () => {
        const action = el('resolve-action').value;
        const group = el('refund-amount-group');
        if (group) group.style.display = action === 'Refund' ? 'block' : 'none';
    });

    // ── Platform settings ──────────────────────────────────────────────────────
    el('save-platform-settings-btn')?.addEventListener('click', savePlatformSettings);

    checkAuth();
});

// ── 1. Overview ────────────────────────────────────────────────────────────────
async function loadOverview() {
    try {
        const data = await apiGet(`${API}/overview`);
        setText('ov-gmv', fmtIQD(data.gmvIQD));
        setText('ov-commission', fmtIQD(data.commissionEarnedIQD));
        setText('ov-active-orders', (data.activeOrders || 0).toLocaleString('ar-IQ'));
        setText('ov-new-users', (data.newUsersToday || 0).toLocaleString('ar-IQ'));
        setText('ov-orders-today', `طلبات اليوم: ${(data.newOrdersToday || 0).toLocaleString('ar-IQ')}`);
        setText('ov-merchants', (data.totalMerchants || 0).toLocaleString('ar-IQ'));
        setText('ov-retailers', (data.totalRetailers || 0).toLocaleString('ar-IQ'));
    } catch (e) { console.error('Overview failed', e); }
}

// ── 2. Merchants ───────────────────────────────────────────────────────────────
async function loadMerchants(filter = '') {
    const tbody = el('merchants-tbody');
    tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;padding:20px;">جاري التحميل...</td></tr>';
    try {
        const path = filter ? `${API}/merchants?verificationStatus=${filter}` : `${API}/merchants`;
        const data = await apiGet(path);
        const merchants = Array.isArray(data) ? data : (data.items || []);
        if (merchants.length === 0) {
            tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;padding:20px;">لا توجد نتائج</td></tr>';
            return;
        }
        tbody.innerHTML = merchants.map(m => {
            const status = m.verificationStatus || 'Unverified';
            const badgeClass = status === 'Verified' ? 'badge-green' : status === 'Pending' ? 'badge-yellow' : 'badge-red';
            const statusLabel = status === 'Verified' ? '✓ موثّق' : status === 'Pending' ? '⏳ بانتظار المراجعة' : '✕ غير موثّق';
            const activeBadge = m.isActive ? '<span class="badge badge-green">نشط</span>' : '<span class="badge badge-red">معطّل</span>';

            let actions = '';
            if (status === 'Pending') {
                actions += `<button class="btn btn-green btn-sm" onclick="verifyMerchant('${m.id}','Verified')">موافقة</button>
                            <button class="btn btn-red btn-sm" onclick="verifyMerchant('${m.id}','Rejected')">رفض</button>`;
                if (m.licenseDocumentUrl) {
                    actions += ` <button class="btn btn-ghost btn-sm" onclick="openDocModal('${m.id}','${m.storeName}','${m.licenseDocumentUrl}')">عرض الوثيقة</button>`;
                }
            } else if (m.isActive) {
                actions += `<button class="btn btn-red btn-sm" onclick="toggleMerchantActive('${m.id}', false)">تعطيل</button>`;
            } else {
                actions += `<button class="btn btn-green btn-sm" onclick="toggleMerchantActive('${m.id}', true)">تفعيل</button>`;
            }

            return `<tr>
                <td><strong>${m.storeName || '—'}</strong></td>
                <td>${m.fullName || '—'}</td>
                <td style="font-size:12px;color:#64748b;">${m.email || '—'}</td>
                <td style="font-size:12px;">${m.phoneNumber || '—'}</td>
                <td><span class="badge ${badgeClass}">${statusLabel}</span></td>
                <td>${activeBadge}</td>
                <td><div class="btn-group">${actions || '—'}</div></td>
            </tr>`;
        }).join('');
    } catch (e) {
        tbody.innerHTML = `<tr><td colspan="7" style="text-align:center;color:#e53935;padding:20px;">${e.message}</td></tr>`;
    }
}

async function verifyMerchant(id, status) {
    const note = status === 'Rejected' ? prompt('سبب الرفض (اختياري):') || '' : '';
    try {
        await apiPatch(`${API}/merchants/${id}/verify`, { status, note });
        showToast(status === 'Verified' ? 'تم التوثيق!' : 'تم الرفض');
        closeDocModal();
        // reload current filter
        const activeTab = document.querySelector('#merchants .filter-tab.active');
        loadMerchants(activeTab?.getAttribute('data-filter') || '');
    } catch (e) {
        showToast(e.message || 'فشل', 'error');
    }
}

async function toggleMerchantActive(id, activate) {
    const msg = activate ? 'هل تريد تفعيل هذا التاجر؟' : 'هل تريد تعطيل هذا التاجر؟';
    if (!confirm(msg)) return;
    try {
        await apiPatch(`${API}/merchants/${id}/deactivate`, {});
        showToast(activate ? 'تم تفعيل الحساب' : 'تم تعطيل الحساب');
        loadMerchants('');
    } catch (e) {
        showToast(e.message || 'فشل', 'error');
    }
}

function openDocModal(id, name, docUrl) {
    el('doc-modal-title').textContent = `وثيقة المتجر: ${name}`;
    el('doc-modal-img').src = docUrl;
    el('doc-modal-actions').innerHTML = `
        <button class="btn btn-green" onclick="verifyMerchant('${id}','Verified')">موافقة ✓</button>
        <button class="btn btn-red" onclick="verifyMerchant('${id}','Rejected')">رفض ✕</button>
        <button class="btn btn-ghost" onclick="closeDocModal()">إغلاق</button>`;
    el('doc-modal').style.display = 'flex';
}

function closeDocModal() {
    el('doc-modal').style.display = 'none';
}

// ── 3. Retailers ───────────────────────────────────────────────────────────────
async function loadRetailers() {
    const tbody = el('retailers-tbody');
    tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;padding:20px;">جاري التحميل...</td></tr>';
    try {
        const data = await apiGet(`${API}/retailers`);
        const retailers = Array.isArray(data) ? data : (data.items || []);
        if (retailers.length === 0) {
            tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;">لا توجد بيانات</td></tr>';
            return;
        }
        tbody.innerHTML = retailers.map(r => {
            const limitIQD = r.creditLimitIQD ?? 0;
            const usedIQD = r.creditUsedIQD ?? 0;
            const score = r.reputationScore ?? 0;
            const scoreBadge = score >= 75 ? 'badge-green' : score >= 50 ? 'badge-yellow' : 'badge-red';

            return `<tr>
                <td><strong>${r.fullName || '—'}</strong></td>
                <td>${r.storeName || '—'}</td>
                <td style="font-size:12px;">${r.phoneNumber || '—'}</td>
                <td>
                    <div style="font-size:13px;"><strong>${fmtIQD(limitIQD)}</strong></div>
                    <div style="font-size:11px;color:#64748b;">مستخدم: ${fmtIQD(usedIQD)}</div>
                </td>
                <td>${fmtIQD(usedIQD)}</td>
                <td><span class="badge ${scoreBadge}">${score}/100</span></td>
                <td>
                    <button class="btn btn-ghost btn-sm" onclick="openCreditModal('${r.id}','${(r.fullName||'').replace(/'/g,"\\'")}',${limitIQD})">
                        تعديل الحد
                    </button>
                </td>
            </tr>`;
        }).join('');
    } catch (e) {
        tbody.innerHTML = `<tr><td colspan="7" style="text-align:center;color:#e53935;">${e.message}</td></tr>`;
    }
}

function openCreditModal(id, name, currentLimit) {
    _creditTargetId = id;
    setText('credit-modal-name', `البقّال: ${name}`);
    el('new-credit-limit').value = currentLimit;
    el('credit-limit-reason').value = '';
    el('credit-modal').style.display = 'flex';
}

function closeCreditModal() {
    el('credit-modal').style.display = 'none';
    _creditTargetId = null;
}

async function submitCreditLimit() {
    if (!_creditTargetId) return;
    const newLimitIQD = parseInt(el('new-credit-limit').value);
    const reason = el('credit-limit-reason').value;
    if (!newLimitIQD || newLimitIQD < 0) { showToast('أدخل حداً صحيحاً', 'error'); return; }
    try {
        await apiPatch(`${API}/retailers/${_creditTargetId}/credit-limit`, { newLimitIQD, reason });
        showToast('تم تحديث حد الائتمان!');
        closeCreditModal();
        loadRetailers();
    } catch (e) {
        showToast(e.message || 'فشل', 'error');
    }
}

// ── 4. Disputes ────────────────────────────────────────────────────────────────
async function loadDisputes(filter = '') {
    const tbody = el('disputes-tbody');
    tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;padding:20px;">جاري التحميل...</td></tr>';
    try {
        const path = filter ? `${API}/disputes?status=${filter}` : `${API}/disputes`;
        const data = await apiGet(path);
        const disputes = Array.isArray(data) ? data : (data.items || []);
        if (disputes.length === 0) {
            tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;">لا توجد نزاعات</td></tr>';
            return;
        }
        const typeMap = {
            'WrongProduct': 'منتج خاطئ', 'NotDelivered': 'لم يُسلَّم',
            'QualityIssue': 'مشكلة جودة', 'PaymentDispute': 'نزاع مالي'
        };
        const statusBadge = {
            'Open': 'badge-yellow', 'Resolved': 'badge-green', 'Closed': 'badge-gray'
        };
        const statusLabel = {
            'Open': 'مفتوح', 'Resolved': 'محلول', 'Closed': 'مغلق'
        };
        tbody.innerHTML = disputes.map(d => {
            const sClass = statusBadge[d.status] || 'badge-gray';
            const sLabel = statusLabel[d.status] || d.status;
            const canResolve = d.status === 'Open';
            return `<tr>
                <td><strong style="font-family:monospace;">#${(d.orderId||'').toString().slice(-6).toUpperCase()}</strong></td>
                <td>${d.retailerName || d.raisedByName || '—'}</td>
                <td>${d.merchantName || '—'}</td>
                <td>${typeMap[d.type] || d.type || '—'}</td>
                <td style="max-width:200px;font-size:12px;color:#64748b;">${(d.description || '').slice(0, 80)}${d.description?.length > 80 ? '...' : ''}</td>
                <td><span class="badge ${sClass}">${sLabel}</span></td>
                <td>${canResolve
                    ? `<button class="btn btn-copper btn-sm" onclick="openResolveModal(${d.id})">حسم</button>`
                    : '<span style="color:#aaa;font-size:12px;">—</span>'}</td>
            </tr>`;
        }).join('');
    } catch (e) {
        tbody.innerHTML = `<tr><td colspan="7" style="text-align:center;color:#e53935;">${e.message}</td></tr>`;
    }
}

function openResolveModal(disputeId) {
    el('resolve-dispute-id').value = disputeId;
    el('resolve-action').value = 'Refund';
    el('resolve-refund-amount').value = '';
    el('resolve-resolution').value = '';
    el('refund-amount-group').style.display = 'block';
    el('resolve-modal').style.display = 'flex';
}

function closeResolveModal() {
    el('resolve-modal').style.display = 'none';
}

async function submitResolution() {
    const disputeId = el('resolve-dispute-id').value;
    const action = el('resolve-action').value;
    const resolution = el('resolve-resolution').value;
    const refundAmountIQD = action === 'Refund' ? parseInt(el('resolve-refund-amount').value) || 0 : undefined;
    if (!resolution.trim()) { showToast('أدخل قرار التحكيم', 'error'); return; }
    try {
        await apiPatch(`${API}/disputes/${disputeId}/resolve`, { action, resolution, refundAmountIQD });
        showToast('تم حسم النزاع!');
        closeResolveModal();
        const activeTab = document.querySelector('#disputes .filter-tab.active');
        loadDisputes(activeTab?.getAttribute('data-filter') || '');
    } catch (e) {
        showToast(e.message || 'فشل', 'error');
    }
}

// ── 5. Exchange Rate ───────────────────────────────────────────────────────────
async function loadExchangeRate() {
    try {
        const data = await apiGet(`${API}/exchange-rate`);
        // Current rate — backend returns { current: {...}, history: [...] }
        const currentRate = data.current || data.currentRate || data.rate;
        if (currentRate?.usdToIQD) {
            setText('current-rate', Number(currentRate.usdToIQD).toLocaleString('ar-IQ') + ' د.ع');
            setText('rate-updated', `آخر تحديث: ${fmtDateTime(currentRate.createdAt || currentRate.updatedAt)}`);
        }
        // History
        const history = data.history || (Array.isArray(data) ? data : []);
        const tbody = el('rate-history-tbody');
        if (!tbody) return;
        if (history.length === 0) {
            tbody.innerHTML = '<tr><td colspan="3" style="text-align:center;color:#aaa;">لا يوجد سجل</td></tr>';
            return;
        }
        tbody.innerHTML = history.slice(0, 20).map(h => `
            <tr>
                <td><strong>${Number(h.usdToIQD).toLocaleString('ar-IQ')} د.ع</strong></td>
                <td>${fmtDateTime(h.createdAt)}</td>
                <td style="color:#64748b;">${h.updatedBy || h.adminName || '—'}</td>
            </tr>`).join('');
    } catch (e) {
        console.error('Exchange rate load failed', e);
    }
}

// ── 6. Referral Rewards ────────────────────────────────────────────────────────
async function loadRewards() {
    const tbody = el('rewards-tbody');
    tbody.innerHTML = '<tr><td colspan="6" style="text-align:center;color:#aaa;padding:20px;">جاري التحميل...</td></tr>';
    try {
        const data = await apiGet(`${API}/referral-rewards/pending`);
        const rewards = Array.isArray(data) ? data : (data.items || []);
        if (rewards.length === 0) {
            tbody.innerHTML = '<tr><td colspan="6" style="text-align:center;color:#aaa;">لا توجد مكافآت معلّقة — ممتاز!</td></tr>';
            return;
        }
        tbody.innerHTML = rewards.map(r => `
            <tr>
                <td><strong>${r.referrerName || r.referrer?.fullName || '—'}</strong><br>
                    <span style="font-size:11px;color:#64748b;">${r.referrerPhone || ''}</span></td>
                <td>${r.refereeName || r.referee?.fullName || '—'}</td>
                <td><strong style="color:#B87333;">${fmtIQD(r.rewardAmountIQD)}</strong></td>
                <td><span style="font-family:monospace;font-size:12px;">#${(r.triggerOrderId||'').toString().slice(-6).toUpperCase()}</span></td>
                <td>${fmtDate(r.createdAt)}</td>
                <td>
                    <button class="btn btn-copper btn-sm" onclick="creditReward(${r.id})">
                        <i class="fa-solid fa-check"></i> صرف
                    </button>
                </td>
            </tr>`).join('');
    } catch (e) {
        tbody.innerHTML = `<tr><td colspan="6" style="text-align:center;color:#e53935;">${e.message}</td></tr>`;
    }
}

async function creditReward(rewardId) {
    if (!confirm('هل تريد صرف هذه المكافأة؟ سيتم إضافتها لمحفظة المُحيل.')) return;
    try {
        await apiPost(`${API}/referral-rewards/${rewardId}/credit`, {});
        showToast('تم صرف المكافأة!');
        loadRewards();
    } catch (e) {
        showToast(e.message || 'فشل', 'error');
    }
}

// ── 7. Admin Settings ──────────────────────────────────────────────────────────
async function loadPlatformSettings() {
    try {
        const data = await apiGet('/api/settings/platform');
        if (el('setting-commission')) el('setting-commission').value = data.commissionRate ?? 2;
        if (el('setting-min-order')) el('setting-min-order').value = data.minOrderIQD ?? 50000;
        const maintenance = data.maintenanceMode === true;
        if (el('maintenance-toggle')) el('maintenance-toggle').checked = maintenance;
        const banner = el('maintenance-banner');
        if (banner) banner.style.display = maintenance ? 'flex' : 'none';
    } catch (e) {
        // endpoint may not exist yet — pre-fill defaults
        if (el('setting-commission')) el('setting-commission').value = 2;
        if (el('setting-min-order')) el('setting-min-order').value = 50000;
    }
}

async function savePlatformSettings() {
    const commissionRate = parseFloat(el('setting-commission')?.value);
    const minOrderIQD = parseInt(el('setting-min-order')?.value);
    if (isNaN(commissionRate) || isNaN(minOrderIQD)) { showToast('أدخل قيماً صحيحة', 'error'); return; }
    try {
        await fetch('/api/settings/platform', {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${AUTH_TOKEN}` },
            body: JSON.stringify({ commissionRate, minOrderIQD })
        });
        showToast('تم حفظ الإعدادات!');
    } catch (e) {
        showToast('فشل الحفظ', 'error');
    }
}

async function toggleMaintenance() {
    const enabled = el('maintenance-toggle')?.checked;
    const banner = el('maintenance-banner');
    if (banner) banner.style.display = enabled ? 'flex' : 'none';
    try {
        await fetch('/api/settings/maintenance', {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${AUTH_TOKEN}` },
            body: JSON.stringify({ enabled })
        });
        showToast(enabled ? 'وضع الصيانة مفعّل' : 'وضع الصيانة مُعطَّل');
    } catch (e) {
        showToast('فشل', 'error');
        if (el('maintenance-toggle')) el('maintenance-toggle').checked = !enabled;
    }
}

// ── Constants ──────────────────────────────────────────────────────────────────
const API_BASE = '/api';
const BASRA_ZONES = [
    'البصرة القديمة', 'العشار', 'المعقل', 'الأصمعي', 'الجزائر',
    'الزبير', 'أبو الخصيب', 'القرنة', 'شط العرب', 'الهارثة',
    'البريهة', 'الدير', 'الفاو', 'المدينة', 'سيحان',
];

// ── Session ────────────────────────────────────────────────────────────────────
let AUTH_TOKEN = localStorage.getItem('auth_token');
let MERCHANT_ID = localStorage.getItem('merchant_id');
let MERCHANT_NAME = localStorage.getItem('merchant_name') || 'التاجر';
let MERCHANT_PHONE = localStorage.getItem('merchant_phone') || '';
let refreshInterval = null;
let currentOrder = null;
let currentAnalyticsPeriod = '7d';
let tierRows = [];

// ── API helpers ────────────────────────────────────────────────────────────────
function authHeaders(extra = {}) {
    return { 'Content-Type': 'application/json', 'Authorization': `Bearer ${AUTH_TOKEN}`, ...extra };
}

async function apiGet(path) {
    const res = await fetch(`${API_BASE}${path}`, { headers: authHeaders() });
    if (res.status === 401) { console.error('[KARUM 401]', path, 'token:', AUTH_TOKEN ? AUTH_TOKEN.substring(0,20) : 'null'); logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

async function apiPost(path, body) {
    const res = await fetch(`${API_BASE}${path}`, {
        method: 'POST', headers: authHeaders(),
        body: JSON.stringify(body)
    });
    if (res.status === 401) { console.error('[KARUM 401] POST', path); logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

async function apiPatch(path, body = {}) {
    const res = await fetch(`${API_BASE}${path}`, {
        method: 'PATCH', headers: authHeaders(),
        body: JSON.stringify(body)
    });
    if (res.status === 401) { console.error('[KARUM 401] PATCH', path); logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

async function apiPut(path, body) {
    const res = await fetch(`${API_BASE}${path}`, {
        method: 'PUT', headers: authHeaders(),
        body: JSON.stringify(body)
    });
    if (res.status === 401) { console.error('[KARUM 401] PUT', path); logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

async function apiDelete(path) {
    const res = await fetch(`${API_BASE}${path}`, { method: 'DELETE', headers: authHeaders() });
    if (res.status === 401) { console.error('[KARUM 401] DELETE', path); logout(); throw new Error('unauthorized'); }
    return res.ok;
}

async function apiPostForm(path, formData) {
    const res = await fetch(`${API_BASE}${path}`, {
        method: 'POST',
        headers: { 'Authorization': `Bearer ${AUTH_TOKEN}` },
        body: formData
    });
    if (res.status === 401) { console.error('[KARUM 401] FORM', path); logout(); throw new Error('unauthorized'); }
    const json = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(json.message || 'خطأ في الخادم');
    return json.data !== undefined ? json.data : json;
}

// ── Formatting helpers ─────────────────────────────────────────────────────────
const fmtIQD = (n) => Number(n || 0).toLocaleString('ar-IQ') + ' د.ع';
const el = (id) => document.getElementById(id);
const setText = (id, val) => { const e = el(id); if (e) e.textContent = val; };

function showToast(msg, type = 'success') {
    const t = document.createElement('div');
    t.style.cssText = `position:fixed;bottom:24px;left:50%;transform:translateX(-50%);
        background:${type === 'success' ? '#2e7d32' : '#c62828'};color:#fff;
        padding:12px 28px;border-radius:12px;font-weight:700;font-size:14px;
        z-index:9999;box-shadow:0 4px 20px rgba(0,0,0,.3);`;
    t.textContent = msg;
    document.body.appendChild(t);
    setTimeout(() => t.remove(), 3000);
}

// ── Auth ───────────────────────────────────────────────────────────────────────
function isTokenValid(token) {
    if (!token || token.split('.').length !== 3) return false;
    try {
        const payload = JSON.parse(atob(token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')));
        return payload.exp && payload.exp * 1000 > Date.now();
    } catch { return false; }
}

function checkAuth() {
    const overlay = el('login-overlay');
    const main = el('dashboard-main');
    if (!AUTH_TOKEN || !isTokenValid(AUTH_TOKEN)) {
        AUTH_TOKEN = null;
        localStorage.removeItem('auth_token');
        overlay.style.display = 'flex';
        main.style.display = 'none';
    } else {
        overlay.style.display = 'none';
        main.style.display = 'flex';
        setText('merchant-name-display', MERCHANT_NAME);
        initDashboard();
    }
}

function logout() {
    AUTH_TOKEN = null; MERCHANT_ID = null;
    localStorage.removeItem('auth_token');
    localStorage.removeItem('merchant_id');
    localStorage.removeItem('merchant_name');
    localStorage.removeItem('merchant_phone');
    if (refreshInterval) clearInterval(refreshInterval);
    checkAuth();
}

function initDashboard() {
    loadOrders();
    loadProducts();
    loadStats();
    loadPastOrders();
    loadFinances();
    loadInventoryAlerts();
    loadSettings();
    loadPromotions();
    loadAnalytics(currentAnalyticsPeriod);
    populateZonesGrid();
    populateFinanceYears();

    if (el('settings-business-name')) el('settings-business-name').value = MERCHANT_NAME;
    if (refreshInterval) clearInterval(refreshInterval);
    refreshInterval = setInterval(() => { loadOrders(); loadStats(); }, 30000);
}

// ── DOM Ready ─────────────────────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {

    // ── Sidebar Navigation ─────────────────────────────────────────────────────
    document.querySelectorAll('.nav-links a').forEach(link => {
        link.addEventListener('click', (e) => {
            e.preventDefault();
            document.querySelectorAll('.nav-links a').forEach(l => l.classList.remove('active'));
            document.querySelectorAll('.content-section').forEach(s => s.classList.remove('active'));
            link.classList.add('active');
            const sec = el(link.getAttribute('data-target'));
            if (sec) sec.classList.add('active');

            // lazy load on tab switch
            const target = link.getAttribute('data-target');
            if (target === 'analytics') loadAnalytics(currentAnalyticsPeriod);
            if (target === 'finances') loadFinances();
            if (target === 'promotions') loadPromotions();
            if (target === 'inventory-alerts') loadInventoryAlerts();
        });
    });

    // ── Product sub-tabs ───────────────────────────────────────────────────────
    document.querySelectorAll('.tab-btn').forEach(btn => {
        btn.addEventListener('click', () => {
            const section = btn.closest('.content-section');
            section.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
            section.querySelectorAll('.tab-panel').forEach(p => p.classList.remove('active'));
            btn.classList.add('active');
            const panel = el(btn.getAttribute('data-tab'));
            if (panel) panel.classList.add('active');
            if (btn.getAttribute('data-tab') === 'products-tiers-tab') populateTierProductSelect();
        });
    });

    // ── Analytics period tabs ──────────────────────────────────────────────────
    document.querySelectorAll('.period-tab').forEach(tab => {
        tab.addEventListener('click', () => {
            document.querySelectorAll('.period-tab').forEach(t => t.classList.remove('active'));
            tab.classList.add('active');
            currentAnalyticsPeriod = tab.getAttribute('data-period');
            loadAnalytics(currentAnalyticsPeriod);
        });
    });

    // ── Login Form ─────────────────────────────────────────────────────────────
    el('login-form')?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const email = el('login-email').value;
        const password = el('login-password').value;
        const errEl = el('login-error');
        errEl.textContent = '';
        try {
            const res = await fetch(`${API_BASE}/merchants/login`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ email, password })
            });
            const json = await res.json();
            if (res.ok) {
                const d = json.data || json;
                AUTH_TOKEN = d.token;
                MERCHANT_ID = d.merchant?.id || d.merchantId;
                MERCHANT_NAME = d.merchant?.storeName || d.merchant?.businessName || d.storeName || 'التاجر';
                MERCHANT_PHONE = d.merchant?.phoneNumber || '';
                localStorage.setItem('auth_token', AUTH_TOKEN);
                localStorage.setItem('merchant_id', MERCHANT_ID);
                localStorage.setItem('merchant_name', MERCHANT_NAME);
                localStorage.setItem('merchant_phone', MERCHANT_PHONE);
                checkAuth();
            } else {
                errEl.textContent = json.message || 'بيانات الدخول غير صحيحة';
            }
        } catch (err) {
            errEl.textContent = 'تعذر الاتصال بالخادم';
        }
    });

    // ── Register Form ──────────────────────────────────────────────────────────
    el('register-form')?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const email = el('reg-email').value;
        const password = el('reg-password').value;
        const ownerName = el('reg-owner').value;
        const businessName = el('reg-business').value;
        const errEl = el('register-error');
        errEl.textContent = '';
        try {
            const res = await fetch(`${API_BASE}/merchants/register`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ email, password, ownerName, businessName })
            });
            const json = await res.json();
            if (res.ok) {
                const d = json.data || json;
                AUTH_TOKEN = d.token;
                MERCHANT_ID = d.merchant?.id || d.merchantId;
                MERCHANT_NAME = d.merchant?.storeName || d.merchant?.businessName || businessName;
                localStorage.setItem('auth_token', AUTH_TOKEN);
                localStorage.setItem('merchant_id', MERCHANT_ID);
                localStorage.setItem('merchant_name', MERCHANT_NAME);
                checkAuth();
            } else {
                errEl.textContent = json.message || 'حدث خطأ أثناء التسجيل';
            }
        } catch (err) {
            errEl.textContent = 'تعذر الاتصال بالخادم';
        }
    });

    el('show-register')?.addEventListener('click', (e) => {
        e.preventDefault();
        el('login-panel').style.display = 'none';
        el('register-panel').style.display = 'block';
    });
    el('show-login')?.addEventListener('click', (e) => {
        e.preventDefault();
        el('register-panel').style.display = 'none';
        el('login-panel').style.display = 'block';
    });

    el('logout-btn')?.addEventListener('click', logout);

    // ── Manual Product Addition ────────────────────────────────────────────────
    el('add-product-form')?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const nameAr = el('manual-prod-name').value;
        const basePriceIQD = parseFloat(el('manual-prod-price').value);
        const category = el('manual-prod-cat').value;
        const imageUrl = el('manual-prod-img').value || '';
        const unit = el('manual-prod-unit').value || 'Piece';
        const minOrderQuantity = parseInt(el('manual-prod-minqty').value) || 1;
        try {
            await apiPost('/merchants/me/products', { nameAr, basePriceIQD, category, imageUrl, unit, minOrderQuantity });
            e.target.reset();
            showToast('تم إضافة المنتج بنجاح!');
            loadProducts();
            loadStats();
        } catch (err) {
            showToast(err.message || 'فشل في إضافة المنتج', 'error');
        }
    });

    // ── Excel Upload ───────────────────────────────────────────────────────────
    el('excelFileInput')?.addEventListener('change', async (e) => {
        const file = e.target.files[0];
        if (!file) return;
        const formData = new FormData();
        formData.append('file', file);
        try {
            const result = await apiPostForm('/merchants/me/products/bulk-upload', formData);
            showToast(`تم الرفع! أضيف: ${result.created}, تحديث: ${result.updated}, أخطاء: ${result.errors?.length || 0}`);
            loadProducts();
            loadStats();
        } catch (err) {
            showToast(err.message || 'فشل رفع الملف', 'error');
        }
        e.target.value = '';
    });

    // ── Create Promo Form ──────────────────────────────────────────────────────
    el('create-promo-form')?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const productId = el('promo-product-select').value;
        const discountType = el('promo-discount-type').value;
        const discountValue = parseFloat(el('promo-discount-value').value);
        const maxRedemptions = parseInt(el('promo-max-redemptions').value) || null;
        const startsAt = el('promo-starts-at').value;
        const endsAt = el('promo-ends-at').value;
        if (!productId) { showToast('اختر منتجاً', 'error'); return; }
        try {
            await apiPost('/merchants/me/promotions', { productId, discountType, discountValue, maxRedemptions, startsAt, endsAt });
            showToast('تم إنشاء العرض!');
            e.target.reset();
            el('promo-preview').style.display = 'none';
            loadPromotions();
        } catch (err) {
            showToast(err.message || 'فشل إنشاء العرض', 'error');
        }
    });

    // ── Promo preview ──────────────────────────────────────────────────────────
    ['promo-product-select', 'promo-discount-type', 'promo-discount-value'].forEach(id => {
        el(id)?.addEventListener('change', updatePromoPreview);
        el(id)?.addEventListener('input', updatePromoPreview);
    });

    // ── Save settings ──────────────────────────────────────────────────────────
    el('save-settings-btn')?.addEventListener('click', async () => {
        const storeName = el('settings-business-name')?.value;
        const logoUrl = el('settings-logo-url')?.value;
        const bannerUrl = el('settings-banner-url')?.value;
        const phoneNumber = el('settings-phone')?.value;
        const whatsAppNumber = el('settings-whatsapp')?.value;
        const checkedZones = [...document.querySelectorAll('.zone-check:checked')].map(c => c.value);
        try {
            await apiPatch('/merchants/me/profile', { storeName, logoUrl, bannerUrl, phoneNumber, whatsAppNumber, deliveryZones: checkedZones });
            if (storeName) {
                MERCHANT_NAME = storeName;
                localStorage.setItem('merchant_name', MERCHANT_NAME);
                setText('merchant-name-display', MERCHANT_NAME);
            }
            showToast('تم حفظ الإعدادات!');
        } catch (err) {
            showToast(err.message || 'فشل الحفظ', 'error');
        }
    });

    checkAuth();
});

// ── Stats ─────────────────────────────────────────────────────────────────────
async function loadStats() {
    try {
        const stats = await apiGet('/merchants/me/analytics?period=30d');
        // active orders count comes from live orders load; analytics has totalOrders
        // productCount is loaded separately in loadProducts
        if (stats.totalOrders !== undefined) setText('stat-total-orders', stats.totalOrders);
    } catch (e) { /* ignore */ }
}

// ── Orders ─────────────────────────────────────────────────────────────────────
async function loadOrders() {
    try {
        // Active list = Pending only
        const pendingData = await apiGet('/merchants/me/orders?status=Pending&pageSize=50').catch(() => []);
        const toArr = (d) => Array.isArray(d) ? d : (d?.items || []);
        const orders = toArr(pendingData)
            .sort((a, b) => new Date(b.orderDate || b.createdAt) - new Date(a.orderDate || a.createdAt));

        const container = el('ordersContainer');
        if (!container) return;
        container.innerHTML = '';
        setText('stat-active-orders', orders.length);
        if (orders.length === 0) {
            container.innerHTML = '<p style="color:#888;">لا توجد طلبات جارية حالياً.</p>';
            return;
        }
        orders.forEach(order => {
            const div = document.createElement('div');
            div.className = 'order-card';
            div.dataset.orderId = order.id;
            const date = new Date(order.orderDate || order.createdAt).toLocaleDateString('ar-IQ');
            const shortId = order.orderNumber || ('#' + (order.id || '').slice(-6).toUpperCase());
            const total = fmtIQD(order.totalAmountIQD || order.finalTotalIQD);
            const statusLabel = { Pending: 'معلق', Accepted: 'مقبول', Preparing: 'جاري التجهيز' }[order.status] || order.status;
            const statusColor = { Pending: '#e65100', Accepted: '#1565c0', Preparing: '#6a1b9a' }[order.status] || '#888';
            div.innerHTML = `
                <div style="display:flex;justify-content:space-between;align-items:center;">
                    <strong style="font-family:monospace;">#${shortId}</strong>
                    <span style="font-size:11px;font-weight:700;color:${statusColor};">${statusLabel}</span>
                </div>
                <div style="display:flex;justify-content:space-between;margin-top:4px;">
                    <span style="color:#888;font-size:12px;">${date} | ${(order.items||[]).length || order.itemCount || 0} منتجات</span>
                    <span style="font-size:12px;font-weight:700;color:#B87333;">${total}</span>
                </div>
                <div style="color:#666;font-size:12px;margin-top:2px;">${order.retailerName || ''}</div>`;
            div.onclick = () => selectOrder(order, div);
            container.appendChild(div);
        });
    } catch (e) {
        const c = el('ordersContainer');
        if (c) c.innerHTML = '<p style="color:#e53935;">فشل تحميل الطلبات</p>';
    }
}

function selectOrder(order, element) {
    document.querySelectorAll('.order-card').forEach(c => c.classList.remove('selected'));
    if (element) element.classList.add('selected');
    currentOrder = order;
    const container = el('detailsContainer');
    const date = new Date(order.orderDate || order.createdAt).toLocaleString('ar-IQ');
    const shortId = order.orderNumber || ('#' + (order.id || '').slice(-6).toUpperCase());
    const items = order.items || order.orderItems || [];

    // Primary action button based on current status
    const primaryActionMap = {
        Pending:         { label: 'قبول الطلب ✓',       next: 'Accepted' },
        Accepted:        { label: 'بدأ التحضير →',       next: 'Preparing' },
        Preparing:       { label: 'أرسل للتوصيل 🚗',     next: 'OutForDelivery' },
        OutForDelivery:  { label: 'تأكيد التسليم ✓',     next: 'Delivered' },
    };
    const primaryAction = primaryActionMap[order.status];
    const canCancel = order.status === 'Pending' || order.status === 'Accepted';

    const primaryBtn = primaryAction ? `
        <button id="primary-action-btn" onclick="updateOrderStatusPrimary('${order.id}','${primaryAction.next}',this)"
            style="width:100%;padding:13px;background:#B87333;color:#fff;border:none;border-radius:10px;
                   font-size:15px;font-weight:700;font-family:inherit;cursor:pointer;margin-bottom:10px;
                   display:flex;align-items:center;justify-content:center;gap:8px;">
            ${primaryAction.label}
        </button>` : '';

    const secondaryRow = `
        <div style="display:flex;gap:8px;margin-bottom:16px;">
            <button onclick="printOrder()"
                style="flex:1;padding:9px;border:1.5px solid #B87333;color:#B87333;background:#fff;
                       border-radius:9px;font-size:13px;font-weight:700;cursor:pointer;font-family:inherit;">
                🖨️ طباعة الفاتورة
            </button>
            ${canCancel ? `<button onclick="updateOrderStatus('${order.id}','Cancelled')"
                style="flex:1;padding:9px;border:1.5px solid #c62828;color:#c62828;background:#fff;
                       border-radius:9px;font-size:13px;font-weight:700;cursor:pointer;font-family:inherit;">
                ❌ إلغاء الطلب
            </button>` : ''}
        </div>`;

    let html = `
        <h2 style="color:#B87333;margin-top:0;">${shortId}</h2>
        <p style="color:#666;font-size:13px;">${date} — ${order.retailerName || ''}</p>
        ${primaryBtn}
        ${secondaryRow}
        <div id="itemsContainer">`;

    items.forEach(item => {
        const productName = item.productName || item.product?.nameAr || item.product?.name || 'منتج';
        const price = fmtIQD(item.unitPriceIQD || item.lockedPriceIQD || item.lockedPriceUSD);
        const qty = item.quantity || item.requestedQuantity || 0;
        html += `<div class="item-row">
            <span>
                <strong>${productName}</strong><br/>
                <span style="color:#888;font-size:12px;">${price} / ${item.unit || 'وحدة'}</span>
            </span>
            <div style="display:flex;align-items:center;gap:8px;">
                <span style="font-size:13px;color:#666;">الكمية: <b>${qty}</b></span>
                <span style="font-size:13px;font-weight:700;color:#B87333;">${fmtIQD((item.unitPriceIQD || item.lockedPriceIQD || 0) * qty)}</span>
            </div>
        </div>`;
    });

    html += `</div>`;
    html += `<div style="margin-top:16px;padding:14px;background:#fdf6ec;border-radius:10px;display:flex;justify-content:space-between;">
        <strong>المجموع:</strong>
        <strong style="color:#B87333;">${fmtIQD(order.totalAmountIQD || order.finalTotalIQD)}</strong>
    </div>`;
    if (order.notes) html += `<p style="margin-top:12px;color:#666;font-size:13px;">ملاحظات: ${order.notes}</p>`;
    html += `<button class="btn primary-btn" style="margin-top:16px;width:100%;" onclick="printOrder()">طباعة إيصال</button>`;

    container.innerHTML = html;
    const emptyState = el('orderDetails').querySelector('.empty-state');
    if (emptyState) emptyState.style.display = 'none';
}

async function updateOrderStatusPrimary(orderId, newStatus, btn) {
    // Show spinner in button
    const origHTML = btn.innerHTML;
    btn.innerHTML = '<span style="display:inline-block;width:18px;height:18px;border:2px solid #fff;border-top-color:transparent;border-radius:50%;animation:spin .6s linear infinite;"></span>';
    btn.disabled = true;
    try {
        await updateOrderStatus(orderId, newStatus);
    } finally {
        if (btn && btn.parentNode) { btn.innerHTML = origHTML; btn.disabled = false; }
    }
}

async function updateOrderStatus(orderId, newStatus) {
    try {
        await apiPatch(`/merchants/me/orders/${orderId}/status`, { status: newStatus });

        const activeStatuses = ['Pending'];
        const statusLabels = { Pending: 'معلق', Accepted: 'مقبول', Preparing: 'جاري التجهيز', OutForDelivery: 'في الطريق', Delivered: 'تم التسليم', Cancelled: 'ملغي' };
        const statusColors = { Pending: '#e65100', Accepted: '#1565c0', Preparing: '#6a1b9a', OutForDelivery: '#e65100', Delivered: '#2e7d32', Cancelled: '#c62828' };

        // Find the order card in the active list
        const container = el('ordersContainer');
        const cards = container ? container.querySelectorAll('.order-card') : [];
        let targetCard = null;
        cards.forEach(card => {
            if (card.dataset.orderId === orderId) targetCard = card;
        });

        if (!activeStatuses.includes(newStatus)) {
            // Fade out and remove the card from active list
            if (targetCard) {
                targetCard.style.transition = 'opacity 300ms ease, transform 300ms ease';
                targetCard.style.opacity = '0';
                targetCard.style.transform = 'translateX(20px)';
                setTimeout(() => { if (targetCard.parentNode) targetCard.parentNode.removeChild(targetCard); }, 310);
            }

            // Update sidebar badge count
            const badgeEl = el('stat-active-orders');
            if (badgeEl) {
                const current = parseInt(badgeEl.textContent) || 0;
                if (current > 0) badgeEl.textContent = current - 1;
            }

            // Clear detail pane if showing this order
            if (currentOrder && currentOrder.id === orderId) {
                el('detailsContainer').innerHTML = '';
                currentOrder = null;
            }

            // Switch to past-orders tab and reload so the order appears there immediately
            setTimeout(() => {
                loadPastOrders();
                document.querySelectorAll('.nav-links a').forEach(l => l.classList.remove('active'));
                document.querySelectorAll('.content-section').forEach(s => s.classList.remove('active'));
                const pastLink = document.querySelector('.nav-links a[data-target="past-orders"]');
                const pastSection = el('past-orders');
                if (pastLink) pastLink.classList.add('active');
                if (pastSection) pastSection.classList.add('active');
            }, 320);
        } else {
            // Update status badge on card in-place
            if (targetCard) {
                const badgeSpan = targetCard.querySelector('span[style*="font-weight:700"]');
                if (badgeSpan) {
                    badgeSpan.textContent = statusLabels[newStatus] || newStatus;
                    badgeSpan.style.color = statusColors[newStatus] || '#888';
                }
            }

            // Update detail pane status buttons if open
            if (currentOrder && currentOrder.id === orderId) {
                currentOrder.status = newStatus;
                selectOrder(currentOrder, targetCard);
            }
        }

        const toastLabels = { Accepted: 'تم قبول الطلب ✓', Preparing: 'بدأ التحضير', OutForDelivery: 'تم إرسال للتوصيل', Delivered: 'تم التسليم ✓', Cancelled: 'تم إلغاء الطلب' };
        showToast(toastLabels[newStatus] || 'تم تحديث حالة الطلب');
    } catch (e) {
        showToast(e.message || 'فشل تحديث الحالة', 'error');
    }
}

function printOrder() {
    if (!currentOrder) return;
    const items = currentOrder.items || currentOrder.orderItems || [];
    const shortId = currentOrder.orderNumber || ('#' + (currentOrder.id || '').slice(-6).toUpperCase());
    let receiptHtml = '';
    items.forEach(item => {
        const qty = item.quantity || item.requestedQuantity || 0;
        const price = (item.unitPriceIQD || item.lockedPriceIQD || 0) * qty;
        receiptHtml += `<div class="receipt-item">
            <span>${qty}x ${item.productName || item.product?.nameAr || 'Product'}</span>
            <span>${fmtIQD(price)}</span>
        </div>`;
    });
    el('receiptContent').innerHTML = `<p>Order #${shortId} — ${currentOrder.retailerName || ''}</p>${receiptHtml}`;
    el('receiptTotal').innerText = `المجموع: ${fmtIQD(currentOrder.totalAmountIQD || currentOrder.finalTotalIQD)}`;
    window.print();
}

function acceptAndPrint() {
    // Replaced by updateOrderStatus + printOrder — kept to avoid reference errors
    printOrder();
}

// ── Past Orders ────────────────────────────────────────────────────────────────
let _allPastOrders = [];

async function loadPastOrders() {
    try {
        const [acceptedData, preparingData, outForDeliveryData, deliveredData, cancelledData, disputedData] = await Promise.all([
            apiGet('/merchants/me/orders?status=Accepted&pageSize=100').catch(() => []),
            apiGet('/merchants/me/orders?status=Preparing&pageSize=100').catch(() => []),
            apiGet('/merchants/me/orders?status=OutForDelivery&pageSize=100').catch(() => []),
            apiGet('/merchants/me/orders?status=Delivered&pageSize=100').catch(() => []),
            apiGet('/merchants/me/orders?status=Cancelled&pageSize=100').catch(() => []),
            apiGet('/merchants/me/orders?status=Disputed&pageSize=100').catch(() => []),
        ]);
        const toArr = (d) => Array.isArray(d) ? d : (d?.items || []);
        _allPastOrders = [
            ...toArr(acceptedData), ...toArr(preparingData), ...toArr(outForDeliveryData),
            ...toArr(deliveredData), ...toArr(cancelledData), ...toArr(disputedData)
        ].sort((a, b) => new Date(b.orderDate || b.createdAt) - new Date(a.orderDate || a.createdAt));

        renderPastOrdersTable(_allPastOrders);
    } catch (e) { console.error('Past orders load failed', e); }
}

function filterPastOrders(filter, btn) {
    // Update active tab
    document.querySelectorAll('.past-tab').forEach(b => b.classList.remove('active'));
    if (btn) btn.classList.add('active');

    const activeStatuses = ['Accepted', 'Preparing', 'OutForDelivery'];
    let filtered;
    if (filter === 'all') {
        filtered = _allPastOrders;
    } else if (filter === 'active') {
        filtered = _allPastOrders.filter(o => activeStatuses.includes(o.status));
    } else {
        filtered = _allPastOrders.filter(o => o.status === filter);
    }
    renderPastOrdersTable(filtered);
}

function renderPastOrdersTable(orders) {
    const tbody = el('past-orders-tbody');
    if (!tbody) return;
    tbody.innerHTML = '';
    if (orders.length === 0) {
        tbody.innerHTML = '<tr><td colspan="4" style="text-align:center;color:#aaa;">لا توجد طلبات في هذه الفئة</td></tr>';
        return;
    }
    const statusMap = { 'Pending': 'معلق', 'Accepted': 'مقبول', 'Preparing': 'جاري التجهيز', 'OutForDelivery': 'في الطريق', 'Delivered': 'تم التسليم', 'Cancelled': 'ملغي', 'Disputed': 'نزاع' };
    const statusColor = { 'Pending': '#e65100', 'Accepted': '#1565c0', 'Preparing': '#6a1b9a', 'OutForDelivery': '#e65100', 'Delivered': '#2e7d32', 'Cancelled': '#c62828', 'Disputed': '#6d4c41' };
    orders.forEach(o => {
        const date = new Date(o.orderDate || o.createdAt).toLocaleDateString('ar-IQ');
        const total = fmtIQD(o.finalTotalIQD || o.totalAmountIQD);
        const displayId = o.orderNumber || ('#' + (o.id || '').slice(-6).toUpperCase());
        const color = statusColor[o.status] || '#888';
        const statusLabel = statusMap[o.status] || o.status;
        const tr = document.createElement('tr');
        tr.style.cursor = 'pointer';
        tr.dataset.orderId = o.id;
        tr.innerHTML = `
            <td><strong style="font-family:monospace;">${displayId}</strong></td>
            <td>${date}</td>
            <td><strong>${total}</strong></td>
            <td><span style="background:${color}18;color:${color};padding:4px 12px;border-radius:20px;font-weight:700;font-size:12px;">${statusLabel}</span></td>`;
        tr.addEventListener('click', () => openPastOrderModal(o));
        tbody.appendChild(tr);
    });
}

// ── Products ───────────────────────────────────────────────────────────────────
let _cachedProducts = [];

async function loadProducts() {
    try {
        const data = await apiGet('/merchants/me/products');
        _cachedProducts = Array.isArray(data) ? data : (data.items || []);
        const tbody = el('products-tbody');
        if (!tbody) return;
        tbody.innerHTML = '';
        setText('stat-products', _cachedProducts.length);
        if (_cachedProducts.length === 0) {
            tbody.innerHTML = '<tr><td colspan="6" style="text-align:center;color:#aaa;padding:24px;">لا توجد منتجات — أضف من تبويب "إضافة منتج"</td></tr>';
            return;
        }
        _cachedProducts.forEach(p => {
            const stock = p.stockQuantity ?? 0;
            const stockColor = stock === 0 ? '#c62828' : stock <= 10 ? '#e65100' : '#2e7d32';
            const price = fmtIQD(p.basePriceIQD || p.basePriceUSD);
            const productName = p.nameAr || p.name || p.nameEn || '—';
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td><strong>${productName}</strong></td>
                <td><span style="background:#f5f5f5;padding:3px 10px;border-radius:20px;font-size:12px;">${p.category || 'عام'}</span></td>
                <td><strong>${price}</strong></td>
                <td>
                    <div style="display:flex;align-items:center;gap:6px;">
                        <input type="number" min="0" value="${stock}" id="stock-${p.id}"
                            style="width:70px;padding:5px 8px;border:1.5px solid ${stockColor};border-radius:8px;font-weight:700;color:${stockColor};text-align:center;font-family:inherit;">
                        <button onclick="saveStock('${p.id}')"
                            style="padding:5px 12px;background:#B87333;color:#fff;border:none;border-radius:8px;font-weight:700;cursor:pointer;font-size:13px;">حفظ</button>
                    </div>
                </td>
                <td>
                    <label class="toggle-switch">
                        <input type="checkbox" ${p.isActive !== false ? 'checked' : ''} onchange="toggleProductVisibility('${p.id}', this.checked)">
                        <span class="toggle-slider"></span>
                    </label>
                </td>
                <td>
                    <button class="btn-small danger" onclick="deleteProduct('${p.id}')">
                        <i class="fa-solid fa-trash"></i>
                    </button>
                </td>`;
            tbody.appendChild(tr);
        });
    } catch (e) { console.error('Failed to load products', e); }
}

async function saveStock(productId) {
    const input = el(`stock-${productId}`);
    if (!input) return;
    const qty = parseInt(input.value);
    if (isNaN(qty) || qty < 0) { showToast('أدخل كمية صحيحة', 'error'); return; }
    try {
        await apiPatch(`/merchants/me/products/${productId}/stock`, { newQuantity: qty, reason: 'manual-update' });
        const color = qty === 0 ? '#c62828' : qty <= 10 ? '#e65100' : '#2e7d32';
        input.style.borderColor = color; input.style.color = color;
        showToast('تم تحديث المخزون');
        loadInventoryAlerts();
    } catch (e) { showToast(e.message || 'فشل تحديث المخزون', 'error'); }
}

async function toggleProductVisibility(productId, isActive) {
    try {
        await apiPatch(`/merchants/me/products/${productId}`, { isActive });
    } catch (e) { showToast(e.message || 'فشل', 'error'); }
}

async function deleteProduct(productId) {
    if (!confirm('هل تريد حذف هذا المنتج؟')) return;
    try {
        await apiDelete(`/merchants/me/products/${productId}`);
        showToast('تم الحذف');
        loadProducts(); loadStats();
    } catch (e) { showToast(e.message || 'فشل الحذف', 'error'); }
}

// ── Tier Pricing ───────────────────────────────────────────────────────────────
function populateTierProductSelect() {
    const sel = el('tier-product-select');
    if (!sel) return;
    sel.innerHTML = '<option value="">-- اختر منتجاً --</option>';
    _cachedProducts.forEach(p => {
        const opt = document.createElement('option');
        opt.value = p.id;
        opt.textContent = p.nameAr || p.name || p.nameEn || '—';
        sel.appendChild(opt);
    });
    // also populate promo product select
    const promoSel = el('promo-product-select');
    if (promoSel) {
        promoSel.innerHTML = '<option value="">-- اختر منتجاً --</option>';
        _cachedProducts.forEach(p => {
            const opt = document.createElement('option');
            opt.value = p.id;
            opt.textContent = p.nameAr || p.name || p.nameEn || '—';
            promoSel.appendChild(opt);
        });
    }
}

async function loadProductTiers() {
    const productId = el('tier-product-select')?.value;
    const editor = el('tiers-editor');
    if (!productId || !editor) { editor && (editor.style.display = 'none'); return; }
    editor.style.display = 'block';
    try {
        const data = await apiGet(`/merchants/me/products/${productId}`);
        const tiers = data.priceTiers || [];
        tierRows = tiers.map(t => ({ minQuantity: t.minQuantity, priceIQD: t.priceIQD }));
        renderTierRows();
    } catch (e) {
        tierRows = [];
        renderTierRows();
    }
}

function renderTierRows() {
    const container = el('tiers-rows');
    if (!container) return;
    container.innerHTML = '';
    tierRows.forEach((row, i) => {
        const div = document.createElement('div');
        div.className = 'tier-row';
        div.innerHTML = `
            <input type="number" min="1" value="${row.minQuantity}" placeholder="الحد الأدنى للكمية" oninput="tierRows[${i}].minQuantity=parseInt(this.value)||0">
            <input type="number" min="0" value="${row.priceIQD}" placeholder="السعر (د.ع)" oninput="tierRows[${i}].priceIQD=parseFloat(this.value)||0">
            <span style="font-size:12px;color:#888;">وحدة فأكثر</span>
            <button style="background:#fde8e8;color:#c62828;border:none;border-radius:8px;padding:6px 12px;cursor:pointer;" onclick="removeTierRow(${i})">
                <i class="fa-solid fa-times"></i>
            </button>`;
        container.appendChild(div);
    });
    if (tierRows.length === 0) {
        container.innerHTML = '<p style="color:#aaa;font-size:13px;">لا توجد مستويات تسعير بعد — انقر "إضافة مستوى"</p>';
    }
}

function addTierRow() {
    tierRows.push({ minQuantity: 0, priceIQD: 0 });
    renderTierRows();
}

function removeTierRow(i) {
    tierRows.splice(i, 1);
    renderTierRows();
}

async function saveTiers() {
    const productId = el('tier-product-select')?.value;
    if (!productId) return;
    try {
        await apiPut(`/merchants/me/products/${productId}`, { priceTiers: tierRows });
        showToast('تم حفظ التسعير التدرجي!');
    } catch (e) {
        showToast(e.message || 'فشل الحفظ', 'error');
    }
}

// ── Analytics ──────────────────────────────────────────────────────────────────
async function loadAnalytics(period) {
    try {
        const data = await apiGet(`/merchants/me/analytics?period=${period}`);
        console.log('[Analytics] response:', data);

        // API returns: totalOrders, deliveredOrders, totalRevenueIQD, commissionIQD,
        //              netProfitIQD, uniqueRetailers, topProducts (array), revenueByDay
        setText('an-revenue', fmtIQD(data.totalRevenueIQD));
        setText('an-orders', (data.totalOrders || 0).toLocaleString('ar-IQ'));

        // Average order value: totalRevenue / deliveredOrders (avoid divide by zero)
        const avgOrder = data.deliveredOrders > 0
            ? Math.round(data.totalRevenueIQD / data.deliveredOrders)
            : 0;
        setText('an-avg', fmtIQD(avgOrder));

        setText('an-customers', (data.uniqueRetailers || 0).toLocaleString('ar-IQ'));
        setText('an-repeat', '—'); // not in API, hide gracefully

        // Top product: first item of topProducts array
        const topProd = (data.topProducts && data.topProducts.length > 0)
            ? data.topProducts[0].productName
            : '—';
        setText('an-top-product', topProd);

        // Revenue by day chart — API returns [{date, revenueIQD}]
        const revByDay = data.revenueByDay || [];
        renderBarChart('daily-chart', revByDay,
            d => {
                // date is a Date object serialized as ISO string, extract MM-DD
                const s = typeof d.date === 'string' ? d.date : '';
                return s.slice(5, 10); // "MM-DD"
            },
            d => d.revenueIQD, false);

        // No hourly data from API — clear that section
        const hourlyChart = el('hourly-chart');
        if (hourlyChart) hourlyChart.innerHTML = '<p style="color:#aaa;font-size:13px;text-align:center;margin:auto;">لا توجد بيانات</p>';
        setText('peak-hour-label', '');

        // Insight cards
        const insights = [
            { label: 'أكثر منتج مبيعاً', value: topProd },
            { label: 'الطلبات المكتملة', value: (data.deliveredOrders || 0).toString() },
            { label: 'إجمالي العملاء', value: (data.uniqueRetailers || 0).toString() },
        ];
        const ic = el('insight-cards');
        if (ic) {
            ic.innerHTML = insights.map(ins => `
                <div class="insight-card">
                    <strong>${ins.value}</strong>
                    ${ins.label}
                </div>`).join('');
        }
    } catch (e) {
        console.error('Analytics load failed', e);
    }
}

// ── Past Order Detail Modal ────────────────────────────────────────────────────
let _currentModalOrder = null;

function openPastOrderModal(order) {
    _currentModalOrder = order;
    const statusMap = { Accepted: 'مقبول', Preparing: 'جاري التجهيز', OutForDelivery: 'في الطريق', Delivered: 'تم التسليم', Cancelled: 'ملغي', Disputed: 'نزاع' };
    const statusColor = { Accepted: '#1565c0', Preparing: '#6a1b9a', OutForDelivery: '#e65100', Delivered: '#2e7d32', Cancelled: '#c62828', Disputed: '#6d4c41' };

    const displayId = order.orderNumber || ('#' + (order.id || '').slice(-6).toUpperCase());
    const date = new Date(order.orderDate || order.createdAt).toLocaleString('ar-IQ');
    const color = statusColor[order.status] || '#888';
    const label = statusMap[order.status] || order.status;

    setText('modal-order-number', displayId);
    setText('modal-order-date', date);

    const badge = el('modal-status-badge');
    if (badge) {
        badge.textContent = label;
        badge.style.background = color + '18';
        badge.style.color = color;
    }

    // Retailer info
    const retailerInfo = el('modal-retailer-info');
    if (retailerInfo) {
        const phone = order.retailerPhone || '';
        const waText = encodeURIComponent(`السلام عليكم، بخصوص الطلب ${displayId}`);
        retailerInfo.innerHTML = `
            <div class="modal-info-row"><span class="label">اسم المحل</span><span class="value">${order.retailerName || '—'}</span></div>
            <div class="modal-info-row"><span class="label">الاسم الكامل</span><span class="value">${order.retailerFullName || '—'}</span></div>
            <div class="modal-info-row"><span class="label">الهاتف</span><span class="value">${phone ? `<a href="tel:${phone}" style="color:#B87333;">${phone}</a>` : '—'}</span></div>
            <div class="modal-info-row"><span class="label">المنطقة</span><span class="value">${order.retailerNeighborhood || '—'}</span></div>
            <div class="modal-info-row"><span class="label">السمعة</span><span class="value">${order.retailerReputationScore ?? '—'} / 100</span></div>`;

        const waBtn = el('modal-whatsapp-btn');
        if (waBtn) {
            if (phone) {
                waBtn.style.display = '';
                waBtn.onclick = () => window.open(`https://wa.me/${phone.replace(/[^0-9]/g,'')}?text=${waText}`, '_blank');
            } else {
                waBtn.style.display = 'none';
            }
        }
    }

    // Items
    const items = order.items || order.orderItems || [];
    const tbody = el('modal-items-tbody');
    const tfoot = el('modal-items-tfoot');
    if (tbody) {
        tbody.innerHTML = items.map(item => {
            const price = item.unitPriceIQD || item.lockedPriceIQD || 0;
            const qty = item.quantity || 0;
            const subtotal = item.subtotalIQD || (price * qty);
            return `<tr style="border-bottom:1px solid #f5f5f5;">
                <td style="padding:8px;">${item.productName || '—'}</td>
                <td style="padding:8px;text-align:center;">${qty}</td>
                <td style="padding:8px;text-align:left;">${fmtIQD(price)}</td>
                <td style="padding:8px;text-align:left;">${fmtIQD(subtotal)}</td>
            </tr>`;
        }).join('');
    }
    if (tfoot) {
        const total = order.finalTotalIQD || order.totalAmountIQD || 0;
        const commission = Math.round(total * 0.02);
        const net = total - commission;
        tfoot.innerHTML = `
            <tr><td colspan="3" style="padding:6px 8px;text-align:right;color:#888;">المجموع الفرعي</td><td style="padding:6px 8px;font-weight:600;">${fmtIQD(total)}</td></tr>
            <tr><td colspan="3" style="padding:4px 8px;text-align:right;color:#c62828;">عمولة المنصة (2%)</td><td style="padding:4px 8px;color:#c62828;">- ${fmtIQD(commission)}</td></tr>
            <tr style="border-top:2px solid #eee;"><td colspan="3" style="padding:8px;text-align:right;font-weight:800;">الإجمالي</td><td style="padding:8px;font-weight:800;color:#B87333;font-size:15px;">${fmtIQD(net)}</td></tr>`;
    }

    // Delivery
    const deliveryInfo = el('modal-delivery-info');
    if (deliveryInfo) {
        const sched = order.scheduledDeliveryDate ? new Date(order.scheduledDeliveryDate).toLocaleDateString('ar-IQ') : 'أسرع وقت';
        deliveryInfo.innerHTML = `
            <div class="modal-info-row"><span class="label">المنطقة</span><span class="value">${order.deliveryZoneId ? 'منطقة ' + order.deliveryZoneId : '—'}</span></div>
            <div class="modal-info-row"><span class="label">العنوان</span><span class="value">${order.deliveryAddress || '—'}</span></div>
            <div class="modal-info-row"><span class="label">موعد التوصيل</span><span class="value">${sched}</span></div>
            ${order.notes ? `<div class="modal-info-row"><span class="label">ملاحظات</span><span class="value">${order.notes}</span></div>` : ''}`;
    }

    // Payment
    const paymentInfo = el('modal-payment-info');
    if (paymentInfo) {
        const payLabel = { COD: 'الدفع عند الاستلام', Credit: 'الدفع الآجل', Wallet: 'رصيد كارم' }[order.paymentMethod] || order.paymentMethod;
        const payStatusLabel = { Pending: 'قيد الانتظار', Paid: 'مدفوع', Overdue: 'متأخر' }[order.paymentStatus] || order.paymentStatus;
        const psColor = { Pending: '#e65100', Paid: '#2e7d32', Overdue: '#c62828' }[order.paymentStatus] || '#888';
        paymentInfo.innerHTML = `
            <div class="modal-info-row"><span class="label">طريقة الدفع</span><span class="value">${payLabel}</span></div>
            <div class="modal-info-row"><span class="label">حالة الدفع</span><span class="value" style="color:${psColor};font-weight:700;">${payStatusLabel}</span></div>`;
    }

    const modal = el('past-order-modal');
    if (modal) { modal.style.display = 'flex'; }
}

function closePastOrderModal() {
    const modal = el('past-order-modal');
    if (modal) modal.style.display = 'none';
    _currentModalOrder = null;
}

function downloadOrderPDF() {
    if (!_currentModalOrder) return;
    const o = _currentModalOrder;
    const displayId = o.orderNumber || ('#' + (o.id || '').slice(-6).toUpperCase());
    const date = new Date(o.orderDate || o.createdAt).toLocaleDateString('ar-IQ');
    const items = o.items || o.orderItems || [];
    const total = o.finalTotalIQD || o.totalAmountIQD || 0;
    const commission = Math.round(total * 0.02);
    const net = total - commission;

    const itemRows = items.map(item => {
        const price = item.unitPriceIQD || 0;
        const qty = item.quantity || 0;
        const sub = item.subtotalIQD || price * qty;
        return `<tr>
            <td style="padding:8px;border-bottom:1px solid #eee;">${item.productName || '—'}</td>
            <td style="padding:8px;border-bottom:1px solid #eee;text-align:center;">${qty}</td>
            <td style="padding:8px;border-bottom:1px solid #eee;">${fmtIQD(price)}</td>
            <td style="padding:8px;border-bottom:1px solid #eee;font-weight:700;">${fmtIQD(sub)}</td>
        </tr>`;
    }).join('');

    const content = el('order-pdf-content');
    content.innerHTML = `
        <div style="font-family:'Segoe UI',sans-serif;direction:rtl;padding:40px;max-width:700px;margin:auto;">
            <div style="display:flex;justify-content:space-between;align-items:center;border-bottom:3px solid #B87333;padding-bottom:20px;margin-bottom:24px;">
                <div>
                    <h1 style="color:#B87333;margin:0;font-size:30px;">Kārum</h1>
                    <p style="margin:4px 0 0;color:#888;font-size:13px;">تقرير الطلب</p>
                </div>
                <div style="text-align:left;">
                    <div style="font-family:monospace;font-size:18px;font-weight:800;color:#1c1c1e;">${displayId}</div>
                    <div style="font-size:13px;color:#888;">${date}</div>
                    <div style="font-size:13px;font-weight:700;">${MERCHANT_NAME}</div>
                </div>
            </div>
            <h3 style="color:#555;font-size:14px;margin:0 0 8px;">معلومات البقال</h3>
            <p style="margin:0 0 4px;font-size:13px;"><strong>${o.retailerName || '—'}</strong></p>
            <p style="margin:0 0 16px;font-size:13px;color:#888;">${o.retailerPhone || ''}</p>
            <h3 style="color:#555;font-size:14px;margin:0 0 8px;">المنتجات</h3>
            <table style="width:100%;border-collapse:collapse;font-size:13px;margin-bottom:16px;">
                <thead><tr style="background:#f9f9f9;">
                    <th style="padding:8px;text-align:right;">المنتج</th>
                    <th style="padding:8px;text-align:center;">الكمية</th>
                    <th style="padding:8px;">السعر</th>
                    <th style="padding:8px;">المجموع</th>
                </tr></thead>
                <tbody>${itemRows}</tbody>
                <tfoot>
                    <tr><td colspan="3" style="padding:8px;text-align:right;font-weight:700;">المجموع</td><td style="padding:8px;font-weight:700;">${fmtIQD(total)}</td></tr>
                    <tr><td colspan="3" style="padding:4px 8px;text-align:right;color:#c62828;">عمولة المنصة (2%)</td><td style="padding:4px 8px;color:#c62828;">- ${fmtIQD(commission)}</td></tr>
                    <tr style="border-top:2px solid #eee;"><td colspan="3" style="padding:8px;text-align:right;font-weight:800;">الصافي</td><td style="padding:8px;font-weight:800;color:#B87333;font-size:15px;">${fmtIQD(net)}</td></tr>
                </tfoot>
            </table>
            <div style="margin-top:60px;border-top:1px dashed #ccc;padding-top:16px;display:flex;justify-content:flex-end;">
                <div style="width:200px;text-align:center;">
                    <div style="font-size:12px;color:#888;margin-bottom:40px;">ختم التاجر / التوقيع</div>
                    <div style="border-top:1px solid #333;padding-top:6px;font-size:11px;color:#888;">${MERCHANT_NAME}</div>
                </div>
            </div>
            <p style="margin-top:30px;font-size:11px;color:#aaa;text-align:center;">تم إنشاء هذا التقرير بواسطة منصة Kārum — ${new Date().toLocaleDateString('ar-IQ')}</p>
        </div>`;

    el('order-pdf-printable').style.display = 'block';
    window.print();
    setTimeout(() => { el('order-pdf-printable').style.display = 'none'; }, 1000);
}

function renderBarChart(containerId, items, labelFn, valueFn, isPeak) {
    const container = el(containerId);
    if (!container || !items.length) { if (container) container.innerHTML = '<p style="color:#aaa;font-size:13px;text-align:center;margin:auto;">لا توجد بيانات</p>'; return; }
    const values = items.map(valueFn);
    const max = Math.max(...values) || 1;
    const peakIdx = values.indexOf(Math.max(...values));
    container.innerHTML = items.map((item, i) => {
        const h = Math.max(4, Math.round((values[i] / max) * 110));
        const isp = isPeak && i === peakIdx;
        return `<div class="chart-bar-wrap">
            <div class="chart-bar ${isp ? 'peak' : ''}" style="height:${h}px;" title="${values[i]}"></div>
            <span class="chart-bar-label">${labelFn(item, i)}</span>
        </div>`;
    }).join('');
}

// ── Finances ───────────────────────────────────────────────────────────────────
function populateFinanceYears() {
    const sel = el('fin-year');
    if (!sel) return;
    const now = new Date();
    for (let y = now.getFullYear(); y >= now.getFullYear() - 3; y--) {
        const opt = document.createElement('option');
        opt.value = y; opt.textContent = y;
        sel.appendChild(opt);
    }
    sel.value = now.getFullYear();
    el('fin-month').value = now.getMonth() + 1;
}

async function loadFinances() {
    const month = el('fin-month')?.value || new Date().getMonth() + 1;
    const year = el('fin-year')?.value || new Date().getFullYear();
    try {
        const data = await apiGet(`/merchants/me/finances?month=${month}&year=${year}`);
        console.log('[Finances] response:', data);

        // API returns: totalOrders, totalRevenueIQD, platformCommissionIQD,
        //              netProfitIQD, pendingCreditCollections, revenueByDay, topProducts
        setText('stat-revenue', fmtIQD(data.totalRevenueIQD));
        setText('stat-commission', '- ' + fmtIQD(data.platformCommissionIQD));
        setText('stat-net', fmtIQD(data.netProfitIQD));
        setText('stat-pending-credit', fmtIQD(data.pendingCreditCollections));

        // Revenue breakdown — API gives revenueByDay: [{day, revenueIQD}]
        const tbody = el('finances-breakdown-tbody');
        if (tbody) {
            const rows = data.revenueByDay || [];
            if (rows.length === 0) {
                tbody.innerHTML = '<tr><td colspan="5" style="text-align:center;color:#aaa;">لا توجد طلبات في هذا الشهر</td></tr>';
            } else {
                const m = parseInt(month);
                const y = parseInt(year);
                tbody.innerHTML = rows.map(r => {
                    const rev = r.revenueIQD || 0;
                    const commission = Math.round(rev * 0.02);
                    const net = rev - commission;
                    const dateLabel = `${r.day}/${m}/${y}`;
                    return `<tr>
                        <td style="color:#aaa;font-size:12px;">${dateLabel}</td>
                        <td colspan="0"></td>
                        <td><strong>${fmtIQD(rev)}</strong></td>
                        <td class="text-danger">- ${fmtIQD(commission)}</td>
                        <td class="text-success">${fmtIQD(net)}</td>
                    </tr>`;
                }).join('');
            }
        }

        // Credit collections
        await loadCreditCollections();
    } catch (e) {
        console.error('Finances load failed', e);
    }
}

async function loadCreditCollections() {
    const tbody = el('credit-collections-tbody');
    if (!tbody) return;
    try {
        const customers = await apiGet('/merchants/me/customers');
        const debtors = (Array.isArray(customers) ? customers : (customers.items || []))
            .filter(c => c.outstandingCreditIQD > 0);
        if (debtors.length === 0) {
            tbody.innerHTML = '<tr><td colspan="5" style="text-align:center;color:#aaa;">لا توجد مبالغ مستحقة</td></tr>';
            return;
        }
        tbody.innerHTML = debtors.map(c => {
            const dueDate = c.nextDueDate ? new Date(c.nextDueDate).toLocaleDateString('ar-IQ') : '—';
            const isOverdue = c.isOverdue;
            const statusText = isOverdue ? '<span style="color:#c62828;font-weight:700;">متأخر</span>' : '<span style="color:#e65100;font-weight:600;">مستحق</span>';
            const phone = c.phoneNumber || '';
            const amount = fmtIQD(c.outstandingCreditIQD);
            const waText = encodeURIComponent(`أبو ${c.shopName}، لديك مبلغ ${amount} مستحق الدفع على كارم`);
            return `<tr class="${isOverdue ? 'overdue' : ''}">
                <td><strong>${c.shopName || c.fullName}</strong></td>
                <td><strong>${amount}</strong></td>
                <td>${dueDate}</td>
                <td>${statusText}</td>
                <td>${phone ? `<button class="wa-btn" onclick="window.open('https://wa.me/${phone.replace(/[^0-9]/g,'')}?text=${waText}','_blank')">
                    <i class="fa-brands fa-whatsapp"></i> تذكير
                </button>` : '—'}</td>
            </tr>`;
        }).join('');
    } catch (e) {
        tbody.innerHTML = '<tr><td colspan="5" style="text-align:center;color:#aaa;">تعذر تحميل البيانات</td></tr>';
    }
}

function exportFinancialPDF() {
    const month = el('fin-month')?.options[el('fin-month').selectedIndex]?.text || '';
    const year = el('fin-year')?.value || '';
    const revenue = el('stat-revenue')?.textContent || '';
    const commission = el('stat-commission')?.textContent || '';
    const net = el('stat-net')?.textContent || '';
    const tableHtml = el('finances-breakdown-tbody')?.innerHTML || '';

    const printArea = el('financial-pdf-content');
    printArea.innerHTML = `
        <div style="font-family:'Segoe UI',sans-serif;direction:rtl;padding:40px;max-width:800px;margin:auto;">
            <div style="display:flex;align-items:center;justify-content:space-between;border-bottom:3px solid #B87333;padding-bottom:20px;margin-bottom:24px;">
                <div>
                    <h1 style="color:#B87333;margin:0;font-size:32px;">Kārum</h1>
                    <p style="margin:4px 0;color:#888;">التقرير المالي الشهري</p>
                </div>
                <div style="text-align:left;">
                    <strong style="font-size:18px;">${MERCHANT_NAME}</strong><br>
                    <span style="color:#888;">${month} ${year}</span>
                </div>
            </div>
            <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:16px;margin-bottom:24px;">
                <div style="background:#f9f9f9;border-radius:10px;padding:16px;">
                    <div style="font-size:12px;color:#888;">إجمالي الإيرادات</div>
                    <div style="font-size:20px;font-weight:800;">${revenue}</div>
                </div>
                <div style="background:#fde8e8;border-radius:10px;padding:16px;">
                    <div style="font-size:12px;color:#888;">عمولة المنصة</div>
                    <div style="font-size:20px;font-weight:800;color:#c62828;">${commission}</div>
                </div>
                <div style="background:#e8f5e9;border-radius:10px;padding:16px;">
                    <div style="font-size:12px;color:#888;">صافي الربح</div>
                    <div style="font-size:20px;font-weight:800;color:#2e7d32;">${net}</div>
                </div>
            </div>
            <h3 style="color:#555;border-bottom:1px solid #eee;padding-bottom:8px;">تفاصيل الطلبات</h3>
            <table style="width:100%;border-collapse:collapse;font-size:13px;">
                <thead>
                    <tr style="background:#f9f9f9;">
                        <th style="padding:10px;text-align:right;border-bottom:2px solid #eee;">رقم الطلب</th>
                        <th style="padding:10px;text-align:right;border-bottom:2px solid #eee;">التاريخ</th>
                        <th style="padding:10px;text-align:right;border-bottom:2px solid #eee;">الإجمالي</th>
                        <th style="padding:10px;text-align:right;border-bottom:2px solid #eee;">العمولة</th>
                        <th style="padding:10px;text-align:right;border-bottom:2px solid #eee;">الصافي</th>
                    </tr>
                </thead>
                <tbody>${tableHtml}</tbody>
            </table>
            <p style="margin-top:40px;font-size:11px;color:#aaa;text-align:center;">تم إنشاء هذا التقرير بواسطة منصة Kārum — ${new Date().toLocaleDateString('ar-IQ')}</p>
        </div>`;

    el('printable-financial').style.display = 'block';
    window.print();
    setTimeout(() => { el('printable-financial').style.display = 'none'; }, 1000);
}

// ── Promotions ─────────────────────────────────────────────────────────────────
async function loadPromotions() {
    populateTierProductSelect();
    const grid = el('promos-grid');
    if (!grid) return;
    grid.innerHTML = '<p style="color:#aaa;grid-column:1/-1;">جاري التحميل...</p>';
    try {
        const data = await apiGet('/merchants/me/promotions');
        const promos = Array.isArray(data) ? data : (data.items || []);
        if (promos.length === 0) {
            grid.innerHTML = '<p style="color:#aaa;grid-column:1/-1;">لا توجد عروض نشطة حالياً</p>';
            return;
        }
        grid.innerHTML = promos.map(p => {
            const end = new Date(p.endsAt);
            const remaining = Math.max(0, Math.floor((end - Date.now()) / 1000 / 60 / 60));
            const discountLabel = p.discountType === 'Percentage' ? `${p.discountValue}%` : fmtIQD(p.discountValue);
            return `<div class="promo-card">
                <img src="${p.productImageUrl || ''}" alt="" onerror="this.style.display='none'">
                <span class="promo-badge">خصم ${discountLabel}</span>
                <div style="font-weight:700;margin-bottom:4px;">${p.productName || 'منتج'}</div>
                <div class="promo-meta"><i class="fa-solid fa-clock"></i> ينتهي خلال ${remaining} ساعة</div>
                <div class="promo-meta">الاسترداد: ${p.redemptionCount || 0} / ${p.maxRedemptions || '∞'}</div>
                <div class="promo-actions">
                    <button class="btn-edit" onclick="editPromo('${p.id}')">تعديل</button>
                    <button class="btn-deactivate" onclick="deactivatePromo('${p.id}')">إلغاء التفعيل</button>
                </div>
            </div>`;
        }).join('');
    } catch (e) {
        grid.innerHTML = '<p style="color:#e53935;grid-column:1/-1;">فشل تحميل العروض</p>';
    }
}

async function deactivatePromo(promoId) {
    if (!confirm('هل تريد إلغاء هذا العرض؟')) return;
    try {
        await apiDelete(`/merchants/me/promotions/${promoId}`);
        showToast('تم إلغاء العرض');
        loadPromotions();
    } catch (e) {
        showToast(e.message || 'فشل', 'error');
    }
}

function editPromo(_promoId) {
    showToast('انتقل لنموذج الإنشاء وعدّل بياناته', 'error');
}

function updatePromoPreview() {
    const selEl = el('promo-product-select');
    const discType = el('promo-discount-type')?.value;
    const discVal = parseFloat(el('promo-discount-value')?.value);
    const productName = selEl?.options[selEl.selectedIndex]?.text;
    const preview = el('promo-preview');
    const previewText = el('promo-preview-text');
    if (!productName || productName === '-- اختر منتجاً --' || !discVal) {
        if (preview) preview.style.display = 'none';
        return;
    }
    const label = discType === 'Percentage' ? `${discVal}%` : fmtIQD(discVal);
    if (previewText) previewText.textContent = `"${productName}" بخصم ${label} — سيظهر للبقالين في قسم العروض`;
    if (preview) preview.style.display = 'block';
}

// ── Inventory Alerts ───────────────────────────────────────────────────────────
async function loadInventoryAlerts() {
    const tbody = el('inventory-tbody');
    if (!tbody) return;
    tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;">جاري التحميل...</td></tr>';
    try {
        const data = await apiGet('/merchants/me/inventory-alerts');
        const products = Array.isArray(data) ? data : (data.items || []);

        // Alert banner
        const critical = products.filter(p => (p.daysRemaining ?? 99) < 7);
        const banner = el('inventory-alert-banner');
        if (banner) {
            if (critical.length > 0) {
                banner.style.display = 'flex';
                setText('inventory-alert-text', `${critical.length} منتجات على وشك النفاد — تصرف الآن!`);
            } else {
                banner.style.display = 'none';
            }
        }

        if (products.length === 0) {
            tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#aaa;">جميع المنتجات بمستوى مخزون جيد</td></tr>';
            return;
        }

        tbody.innerHTML = products.map(p => {
            const days = p.daysRemaining;
            let statusHtml;
            if (days === null || days === undefined) statusHtml = '<span class="stock-status stock-ok">🟢 كافي</span>';
            else if (days === 0) statusHtml = '<span class="stock-status stock-out">⚫ نفذ</span>';
            else if (days < 7) statusHtml = '<span class="stock-status stock-critical">🔴 حرج</span>';
            else if (days < 14) statusHtml = '<span class="stock-status stock-warn">🟡 اطلب قريباً</span>';
            else statusHtml = '<span class="stock-status stock-ok">🟢 كافي</span>';

            const daysLabel = days !== null && days !== undefined ? days + ' يوم' : '—';
            const dailySales = p.averageDailySales ? p.averageDailySales.toFixed(1) : '—';

            return `<tr>
                <td><strong>${p.nameAr || p.name || p.nameEn || '—'}</strong></td>
                <td><strong>${p.stockQuantity ?? 0}</strong></td>
                <td>${dailySales}</td>
                <td>${daysLabel}</td>
                <td>${statusHtml}</td>
                <td>
                    <label class="toggle-switch">
                        <input type="checkbox" ${p.isActive !== false ? 'checked' : ''} onchange="toggleProductVisibility('${p.id}', this.checked)">
                        <span class="toggle-slider"></span>
                    </label>
                </td>
                <td>
                    <div style="display:flex;align-items:center;gap:6px;">
                        <input type="number" min="0" value="${p.stockQuantity ?? 0}" id="inv-stock-${p.id}"
                            style="width:70px;padding:5px 8px;border:1.5px solid #ddd;border-radius:8px;font-family:inherit;text-align:center;">
                        <button onclick="saveStock('${p.id}')"
                            style="padding:5px 12px;background:#B87333;color:#fff;border:none;border-radius:8px;font-size:12px;cursor:pointer;font-family:inherit;">
                            تحديث
                        </button>
                    </div>
                </td>
            </tr>`;
        }).join('');

        // Wire up inline stock inputs to use inv-stock-{id} -> stock-{id} id for saveStock
        products.forEach(p => {
            const invInput = el(`inv-stock-${p.id}`);
            if (invInput) {
                invInput.addEventListener('change', () => {
                    let stockEl = el(`stock-${p.id}`);
                    if (!stockEl) {
                        stockEl = document.createElement('input');
                        stockEl.id = `stock-${p.id}`;
                        stockEl.style.display = 'none';
                        document.body.appendChild(stockEl);
                    }
                    stockEl.value = invInput.value;
                });
            }
        });
    } catch (e) {
        tbody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:#e53935;">فشل تحميل البيانات</td></tr>';
    }
}

// ── Settings ───────────────────────────────────────────────────────────────────
function populateZonesGrid() {
    const grid = el('zones-grid');
    if (!grid) return;
    grid.innerHTML = BASRA_ZONES.map(zone => `
        <label class="zone-checkbox">
            <input type="checkbox" class="zone-check" value="${zone}">
            ${zone}
        </label>`).join('');
}

async function loadSettings() {
    try {
        const data = await apiGet('/merchants/me/profile');
        if (!data) return;

        if (el('settings-business-name')) el('settings-business-name').value = data.storeName || data.businessName || MERCHANT_NAME;
        if (el('settings-phone')) el('settings-phone').value = data.phoneNumber || '';
        if (el('settings-whatsapp')) el('settings-whatsapp').value = data.whatsAppNumber || '';
        if (el('settings-logo-url')) el('settings-logo-url').value = data.logoUrl || '';
        if (el('settings-banner-url')) el('settings-banner-url').value = data.bannerUrl || '';

        // Delivery zones
        const zones = data.deliveryZones || [];
        document.querySelectorAll('.zone-check').forEach(cb => {
            cb.checked = zones.includes(cb.value);
        });

        // Verification badge
        renderVerificationStatus(data.verificationStatus || 'Unverified');
    } catch (e) {
        console.error('Settings load failed', e);
    }
}

function renderVerificationStatus(status) {
    const container = el('verification-badge-container');
    const action = el('verification-action');
    if (!container) return;
    if (status === 'Verified') {
        container.innerHTML = '<span class="verification-badge badge-verified"><i class="fa-solid fa-circle-check"></i> تاجر موثق ✓</span>';
        if (action) action.innerHTML = '';
    } else if (status === 'Pending') {
        container.innerHTML = '<span class="verification-badge badge-pending"><i class="fa-solid fa-clock"></i> جاري المراجعة</span>';
        if (action) action.innerHTML = '<p style="color:#888;font-size:13px;margin:0;">سيتم مراجعة طلبك خلال 24 ساعة</p>';
    } else {
        container.innerHTML = '<span class="verification-badge badge-unverified"><i class="fa-solid fa-circle-xmark"></i> غير موثق</span>';
        if (action) action.innerHTML = `
            <div>
                <p style="color:#888;font-size:13px;margin:0 0 8px;">ارفع صورة من السجل التجاري للتوثيق</p>
                <input type="url" id="license-url" placeholder="رابط صورة الرخصة التجارية" class="form-control" style="max-width:360px;display:inline-block;margin-left:8px;">
                <button class="btn primary-btn" style="padding:8px 16px;" onclick="submitVerification()">طلب التوثيق</button>
            </div>`;
    }
}

async function submitVerification() {
    const url = el('license-url')?.value;
    if (!url) { showToast('أدخل رابط صورة الرخصة', 'error'); return; }
    try {
        await apiPost('/merchants/me/verification', { licenseDocumentUrl: url });
        showToast('تم إرسال طلب التوثيق!');
        renderVerificationStatus('Pending');
    } catch (e) {
        showToast(e.message || 'فشل الإرسال', 'error');
    }
}

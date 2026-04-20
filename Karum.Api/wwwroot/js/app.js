// ── Session management ─────────────────────────────────────────────────────────
let MERCHANT_ID = localStorage.getItem('merchant_id');
let MERCHANT_NAME = localStorage.getItem('merchant_name') || 'التاجر';

const API_BASE = '/api/merchant';
let currentOrder = null;
let refreshInterval = null;

// ── Auth Guard ─────────────────────────────────────────────────────────────────
function checkAuth() {
    const overlay = document.getElementById('login-overlay');
    const main = document.getElementById('dashboard-main');
    if (!MERCHANT_ID) {
        overlay.style.display = 'flex';
        main.style.display = 'none';
    } else {
        overlay.style.display = 'none';
        main.style.display = 'flex';
        document.getElementById('merchant-name-display').textContent = MERCHANT_NAME;
        initDashboard();
    }
}

function initDashboard() {
    loadOrders();
    loadProducts();
    loadStats();
    loadPastOrders();
    loadExchangeRate();
    document.getElementById('settings-business-name').value = MERCHANT_NAME;
    if (refreshInterval) clearInterval(refreshInterval);
    refreshInterval = setInterval(() => { loadOrders(); loadStats(); }, 30000);
}

document.addEventListener('DOMContentLoaded', () => {
    // ── Sidebar Navigation ─────────────────────────────────────────────────────
    const navLinks = document.querySelectorAll('.nav-links a');
    const sections = document.querySelectorAll('.content-section');
    navLinks.forEach(link => {
        link.addEventListener('click', (e) => {
            e.preventDefault();
            navLinks.forEach(l => l.classList.remove('active'));
            sections.forEach(s => s.classList.remove('active'));
            link.classList.add('active');
            const targetId = link.getAttribute('data-target');
            document.getElementById(targetId).classList.add('active');
        });
    });

    // ── Login Form ─────────────────────────────────────────────────────────────
    const loginForm = document.getElementById('login-form');
    if (loginForm) {
        loginForm.addEventListener('submit', async (e) => {
            e.preventDefault();
            const email = document.getElementById('login-email').value;
            const password = document.getElementById('login-password').value;
            const errEl = document.getElementById('login-error');
            errEl.textContent = '';
            try {
                const res = await fetch('/api/merchants/login', {
                    method: 'POST',
                    headers: {'Content-Type': 'application/json'},
                    body: JSON.stringify({ email, password })
                });
                if (res.ok) {
                    const data = await res.json();
                    MERCHANT_ID = data.merchant.id;
                    MERCHANT_NAME = data.merchant.businessName;
                    localStorage.setItem('merchant_id', MERCHANT_ID);
                    localStorage.setItem('merchant_name', MERCHANT_NAME);
                    checkAuth();
                } else {
                    errEl.textContent = 'بيانات الدخول غير صحيحة';
                }
            } catch(err) {
                errEl.textContent = 'تعذر الاتصال بالخادم';
            }
        });
    }

    // ── Register Form ──────────────────────────────────────────────────────────
    const registerForm = document.getElementById('register-form');
    if (registerForm) {
        registerForm.addEventListener('submit', async (e) => {
            e.preventDefault();
            const email = document.getElementById('reg-email').value;
            const password = document.getElementById('reg-password').value;
            const ownerName = document.getElementById('reg-owner').value;
            const businessName = document.getElementById('reg-business').value;
            const errEl = document.getElementById('register-error');
            errEl.textContent = '';
            try {
                const res = await fetch('/api/merchants/register', {
                    method: 'POST',
                    headers: {'Content-Type': 'application/json'},
                    body: JSON.stringify({ email, password, ownerName, businessName })
                });
                if (res.ok) {
                    const data = await res.json();
                    MERCHANT_ID = data.merchant.id;
                    MERCHANT_NAME = data.merchant.businessName;
                    localStorage.setItem('merchant_id', MERCHANT_ID);
                    localStorage.setItem('merchant_name', MERCHANT_NAME);
                    checkAuth();
                } else {
                    const text = await res.text();
                    errEl.textContent = text || 'حدث خطأ أثناء التسجيل';
                }
            } catch(err) {
                errEl.textContent = 'تعذر الاتصال بالخادم';
            }
        });
    }

    // ── Auth tab toggles ────────────────────────────────────────────────────── 
    document.getElementById('show-register')?.addEventListener('click', (e) => {
        e.preventDefault();
        document.getElementById('login-panel').style.display = 'none';
        document.getElementById('register-panel').style.display = 'block';
    });
    document.getElementById('show-login')?.addEventListener('click', (e) => {
        e.preventDefault();
        document.getElementById('register-panel').style.display = 'none';
        document.getElementById('login-panel').style.display = 'block';
    });

    // ── Logout ─────────────────────────────────────────────────────────────────
    document.getElementById('logout-btn')?.addEventListener('click', () => {
        localStorage.removeItem('merchant_id');
        localStorage.removeItem('merchant_name');
        MERCHANT_ID = null;
        checkAuth();
    });

    // ── Manual Product Addition ────────────────────────────────────────────────
    const addProductForm = document.getElementById('add-product-form');
    if (addProductForm) {
        addProductForm.addEventListener('submit', async (e) => {
            e.preventDefault();
            const name = document.getElementById('manual-prod-name').value;
            const price = parseFloat(document.getElementById('manual-prod-price').value);
            const category = document.getElementById('manual-prod-cat').value;
            const imageUrl = document.getElementById('manual-prod-img').value || '';
            try {
                const response = await fetch(`/api/merchant/${MERCHANT_ID}/products`, {
                    method: 'POST',
                    headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
                    body: JSON.stringify({ name, basePriceUSD: price, category, imageUrl })
                });
                if (response.ok) {
                    addProductForm.reset();
                    alert('تم إضافة المنتج بنجاح!');
                    loadProducts();
                } else {
                    alert('فشل في إضافة المنتج');
                }
            } catch (err) {
                alert('تعذر الاتصال بالخادم');
            }
        });
    }

    // ── Excel Upload ───────────────────────────────────────────────────────────
    const excelInput = document.getElementById('excelFileInput');
    if (excelInput) {
        excelInput.addEventListener('change', async (e) => {
            const file = e.target.files[0];
            if (!file) return;
            const formData = new FormData();
            formData.append('file', file);
            try {
                const response = await fetch(`/api/merchant/${MERCHANT_ID}/products/upload`, {
                    method: 'POST', body: formData
                });
                if (response.ok) {
                    const result = await response.json();
                    alert(`تم رفع المنتجات بنجاح! إجمالي المضاف: ${result.count}`);
                    loadProducts();
                } else {
                    alert('فشل رفع الملف');
                }
            } catch (err) {
                alert('تعذر الاتصال بخادم الرفع');
            }
            excelInput.value = '';
        });
    }

    checkAuth();
});

// ── Load Stats (Finances) ──────────────────────────────────────────────────────
async function loadStats() {
    if (!MERCHANT_ID) return;
    try {
        const res = await fetch(`/api/merchants/${MERCHANT_ID}/stats`);
        if (!res.ok) return;
        const stats = await res.json();

        const fmt = (n) => Number(n).toLocaleString('ar-IQ') + ' د.ع';
        const el = (id, val) => { const e = document.getElementById(id); if(e) e.textContent = val; };

        el('stat-active-orders', stats.activeOrders ?? 0);
        el('stat-products', stats.productCount ?? 0);
        el('stat-revenue', fmt(stats.totalRevenueIQD ?? 0));
        el('stat-commission', '- ' + fmt(stats.commission ?? 0));
        el('stat-net', fmt(stats.netRevenue ?? 0));
    } catch(e) {
        console.error('Failed to load stats', e);
    }
}

// ── Load Products ──────────────────────────────────────────────────────────────
async function loadProducts() {
    if (!MERCHANT_ID) return;
    try {
        const res = await fetch(`${API_BASE}/${MERCHANT_ID}/products`);
        const products = await res.json();
        const tbody = document.getElementById('products-tbody');
        if (!tbody) return;
        tbody.innerHTML = '';
        if (products.length === 0) {
            tbody.innerHTML = '<tr><td colspan="5" style="text-align:center;color:#aaa;padding:24px;">لا توجد منتجات بعد — أضف منتجات من النموذج أدناه</td></tr>';
            return;
        }
        products.forEach(p => {
            const tr = document.createElement('tr');
            const price = parseFloat(p.basePriceUSD).toFixed(2);
            const stock = p.stockQuantity ?? 0;
            const stockColor = stock === 0 ? '#c62828' : stock <= 10 ? '#e65100' : '#2e7d32';
            tr.innerHTML = `
                <td><strong>${p.name}</strong></td>
                <td><span style="background:#f5f5f5;padding:3px 10px;border-radius:20px;font-size:12px;">${p.category || 'عام'}</span></td>
                <td><strong>$${price}</strong></td>
                <td>
                    <div style="display:flex;align-items:center;gap:6px;">
                        <input type="number" min="0" value="${stock}"
                            id="stock-${p.id}"
                            style="width:70px;padding:5px 8px;border:1.5px solid ${stockColor};border-radius:8px;
                                   font-weight:700;color:${stockColor};text-align:center;font-family:inherit;">
                        <button onclick="saveStock('${p.id}')"
                            style="padding:5px 12px;background:#B87333;color:#fff;border:none;border-radius:8px;
                                   font-weight:700;cursor:pointer;font-size:13px;">حفظ</button>
                    </div>
                </td>
                <td>
                    <button class="btn-small danger" onclick="deleteProduct('${p.id}')" title="حذف المنتج">
                        <i class="fa-solid fa-trash"></i>
                    </button>
                </td>`;
            tbody.appendChild(tr);
        });
    } catch(e) {
        console.error('Failed to load products', e);
    }
}

async function saveStock(productId) {
    const input = document.getElementById(`stock-${productId}`);
    if (!input) return;
    const qty = parseInt(input.value);
    if (isNaN(qty) || qty < 0) { alert('أدخل كمية صحيحة'); return; }
    try {
        const res = await fetch(`/api/merchant/${MERCHANT_ID}/products/${productId}/stock`, {
            method: 'PUT',
            headers: {'Content-Type': 'application/json'},
            body: JSON.stringify({ quantity: qty })
        });
        if (res.ok) {
            const color = qty === 0 ? '#c62828' : qty <= 10 ? '#e65100' : '#2e7d32';
            input.style.borderColor = color;
            input.style.color = color;
            loadStats();
        } else {
            alert('فشل تحديث المخزون');
        }
    } catch(e) { alert('تعذر الاتصال'); }
}

async function deleteProduct(productId) {
    if (!confirm('هل تريد حذف هذا المنتج؟')) return;
    try {
        const res = await fetch(`/api/merchant/${MERCHANT_ID}/products/${productId}`, { method: 'DELETE' });
        if (res.ok) { loadProducts(); loadStats(); }
        else alert('فشل الحذف');
    } catch(e) { alert('تعذر الاتصال'); }
}


// ── Load Orders ────────────────────────────────────────────────────────────────
async function loadOrders() {
    if (!MERCHANT_ID) return;
    try {
        const res = await fetch(`${API_BASE}/${MERCHANT_ID}/orders`);
        const orders = await res.json();
        const container = document.getElementById('ordersContainer');
        if (!container) return;
        container.innerHTML = '';
        if(orders.length === 0) {
            container.innerHTML = '<p style="color: #888;">لا توجد طلبات جارية حالياً.</p>';
            return;
        }
        orders.forEach(order => {
            const div = document.createElement('div');
            div.className = 'order-card';
            const date = new Date(order.orderDate).toLocaleDateString('ar-IQ');
            const shortId = order.id.slice(-6).toUpperCase();
            div.innerHTML = `<strong>#${shortId}</strong><br/><span style="color:#666;font-size:13px;">${date} | ${order.orderItems.length} منتجات</span>`;
            div.onclick = () => selectOrder(order, div);
            container.appendChild(div);
        });
    } catch (e) {
        console.error(e);
        const container = document.getElementById('ordersContainer');
        if (container) container.innerHTML = '<p class="text-danger">Failed to load orders.</p>';
    }
}

// ── Select & Display Order Detail ─────────────────────────────────────────────
function selectOrder(order, element) {
    document.querySelectorAll('.order-card').forEach(c => c.classList.remove('selected'));
    if(element) element.classList.add('selected');
    currentOrder = order;
    const container = document.getElementById('detailsContainer');
    const date = new Date(order.orderDate).toLocaleString('ar-IQ');
    const shortId = order.id.slice(-6).toUpperCase();
    let html = `<h2 style="color:#B87333;margin-top:0;">الطلب #${shortId}</h2>`;
    html += `<p style="color:#666;">التاريخ: ${date} | سعر الصرف: ${order.exchangeRateAtCheckout} د.ع/$</p>`;
    html += `<div id="itemsContainer" style="margin-top:20px;">`;
    order.orderItems.forEach(item => {
        html += `<div class="item-row">
            <span><strong>${item.product?.name || 'منتج #' + item.productId}</strong><br/><span style="color:#888;">$${item.lockedPriceUSD.toFixed(2)} للوحدة</span></span>
            <div style="display:flex;align-items:center;gap:10px;">
                <span style="font-size:13px;color:#666;">مطلوب: <b>${item.requestedQuantity}</b></span>
                <input type="number" class="qty-input" id="qty_${item.id}" value="${item.requestedQuantity}" min="0">
            </div>
        </div>`;
    });
    html += `</div>`;
    html += `<button class="btn primary-btn" style="margin-top:20px;" onclick="acceptAndPrint()">قبول وطباعة</button>`;
    container.innerHTML = html;
}

// ── Accept & Print ─────────────────────────────────────────────────────────────
async function acceptAndPrint() {
    if(!currentOrder) return;
    const updates = currentOrder.orderItems.map(item => ({
        orderItemId: item.id,
        newQuantity: parseInt(document.getElementById(`qty_${item.id}`).value) || 0
    }));
    try {
        const resUpdate = await fetch(`${API_BASE}/order/${currentOrder.id}/update`, {
            method: 'PUT', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(updates)
        });
        const updatedOrder = await resUpdate.json();
        const resAccept = await fetch(`${API_BASE}/order/${updatedOrder.id}/accept`, { method: 'POST' });
        const finalOrder = await resAccept.json();

        let receiptHtml = `<p>Order #${finalOrder.id}</p>`;
        finalOrder.orderItems.forEach(item => {
            if(item.fulfilledQuantity > 0) {
                receiptHtml += `<div class="receipt-item"><span>${item.fulfilledQuantity}x ${item.product?.name || 'Product'}</span><span>$${(item.lockedPriceUSD * item.fulfilledQuantity).toFixed(2)}</span></div>`;
            }
        });
        document.getElementById('receiptContent').innerHTML = receiptHtml;
        document.getElementById('receiptTotal').innerText = `TOTAL: ${finalOrder.finalTotalIQD.toLocaleString()} IQD`;
        window.print();
        loadOrders();
        loadStats();
        document.getElementById('detailsContainer').innerHTML = '<div class="empty-state">اختر طلباً لعرض التفاصيل وتحديد الكميات</div>';
        currentOrder = null;
    } catch(e) {
        alert('Error accepting order.');
    }
}

// ── Past Orders (web dashboard) ────────────────────────────────────────────────
async function loadPastOrders() {
    if (!MERCHANT_ID) return;
    try {
        const res = await fetch(`/api/merchants/${MERCHANT_ID}/orders/past`);
        if (!res.ok) return;
        const orders = await res.json();
        const tbody = document.getElementById('past-orders-tbody');
        if (!tbody) return;
        tbody.innerHTML = '';
        if (orders.length === 0) {
            tbody.innerHTML = '<tr><td colspan="4" style="text-align:center;color:#aaa;">لا توجد طلبات مكتملة بعد</td></tr>';
            return;
        }
        const statusMap = { 'Processing': 'جاري التجهيز', 'Completed': 'مكتمل', 'Pending': 'معلق', 'Cancelled': 'ملغي' };
        const statusColor = { 'Processing': '#1565c0', 'Completed': '#2e7d32', 'Pending': '#e65100', 'Cancelled': '#c62828' };
        orders.forEach(o => {
            const date = new Date(o.orderDate).toLocaleDateString('ar-IQ');
            const total = Number(o.finalTotalIQD).toLocaleString('ar-IQ') + ' د.ع';
            const shortId = o.id.slice(-6).toUpperCase();
            const label = statusMap[o.status] || o.status;
            const color = statusColor[o.status] || '#888';
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td><strong style="font-family:monospace;">#${shortId}</strong></td>
                <td>${date}</td>
                <td><strong>${total}</strong></td>
                <td>
                    <select class="status-select" data-order-id="${o.id}" style="border:1.5px solid ${color};color:${color};border-radius:8px;padding:4px 10px;font-weight:700;font-family:inherit;background:#fff;cursor:pointer;">
                        <option value="Pending" ${o.status==='Pending'?'selected':''}>معلق</option>
                        <option value="Processing" ${o.status==='Processing'?'selected':''}>جاري التجهيز</option>
                        <option value="Completed" ${o.status==='Completed'?'selected':''}>مكتمل ✓</option>
                        <option value="Cancelled" ${o.status==='Cancelled'?'selected':''}>ملغي ✗</option>
                    </select>
                </td>`;
            tbody.appendChild(tr);
        });
        // Wire up status dropdowns
        tbody.querySelectorAll('.status-select').forEach(sel => {
            sel.addEventListener('change', async (e) => {
                const orderId = e.target.getAttribute('data-order-id');
                const newStatus = e.target.value;
                const colorMap = { 'Processing': '#1565c0', 'Completed': '#2e7d32', 'Pending': '#e65100', 'Cancelled': '#c62828' };
                try {
                    const res = await fetch(`${API_BASE}/order/${orderId}/status`, {
                        method: 'PUT',
                        headers: {'Content-Type': 'application/json'},
                        body: JSON.stringify({ status: newStatus })
                    });
                    if (res.ok) {
                        e.target.style.borderColor = colorMap[newStatus] || '#888';
                        e.target.style.color = colorMap[newStatus] || '#888';
                        loadStats();
                    } else {
                        alert('فشل تحديث الحالة');
                        loadPastOrders();
                    }
                } catch(err) {
                    alert('تعذر الاتصال');
                    loadPastOrders();
                }
            });
        });
    } catch(e) { console.error('Past orders load failed', e); }
}

// ── Settings Save ──────────────────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {
    document.getElementById('save-settings-btn')?.addEventListener('click', async () => {
        const businessName = document.getElementById('settings-business-name')?.value;
        const logoUrl = document.getElementById('settings-logo-url')?.value;
        const bannerUrl = document.getElementById('settings-banner-url')?.value;
        const phoneNumber = document.getElementById('settings-phone')?.value;
        try {
            const res = await fetch(`/api/merchants/${MERCHANT_ID}/settings`, {
                method: 'PUT',
                headers: {'Content-Type': 'application/json'},
                body: JSON.stringify({ businessName, logoUrl, bannerUrl, phoneNumber })
            });
            if (res.ok) {
                if (businessName) {
                    MERCHANT_NAME = businessName;
                    localStorage.setItem('merchant_name', MERCHANT_NAME);
                    document.getElementById('merchant-name-display').textContent = MERCHANT_NAME;
                }
                alert('تم حفظ الإعدادات بنجاح!');
            } else {
                alert('فشل الحفظ');
            }
        } catch(e) { alert('تعذر الاتصال'); }
    });

    document.getElementById('update-rate-btn')?.addEventListener('click', async () => {
        const newRate = parseFloat(document.getElementById('new-rate-input')?.value);
        if (!newRate || newRate < 100) { alert('أدخل سعر صرف صحيح'); return; }
        try {
            const res = await fetch('/api/settings/exchange-rate', {
                method: 'PUT',
                headers: {'Content-Type': 'application/json'},
                body: JSON.stringify({ rate: newRate })
            });
            if (res.ok) {
                document.getElementById('current-rate-display').textContent =
                    newRate.toLocaleString('ar-IQ') + ' د.ع';
                document.getElementById('rate-last-updated').textContent = 'آخر تحديث: الآن';
                document.getElementById('new-rate-input').value = '';
                alert('✅ تم تحديث سعر الصرف! سيُطبَّق على الطلبات الجديدة فوراً.');
            } else {
                alert('فشل تحديث سعر الصرف');
            }
        } catch(e) { alert('تعذر الاتصال'); }
    });
});

// ── Load Exchange Rate ─────────────────────────────────────────────────────────
async function loadExchangeRate() {
    try {
        const res = await fetch('/api/settings/exchange-rate');
        if (!res.ok) return;
        const data = await res.json();
        const rateEl = document.getElementById('current-rate-display');
        const lastEl = document.getElementById('rate-last-updated');
        if (rateEl) rateEl.textContent = Number(data.rate).toLocaleString('ar-IQ') + ' د.ع';
        if (lastEl && data.lastUpdated) {
            const d = new Date(data.lastUpdated);
            lastEl.textContent = 'تحديث: ' + d.toLocaleDateString('ar-IQ') + ' ' + d.toLocaleTimeString('ar-IQ');
        }
    } catch(e) { console.error('Exchange rate load failed', e); }
}

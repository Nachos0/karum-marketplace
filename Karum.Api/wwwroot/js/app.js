document.addEventListener('DOMContentLoaded', () => {
    // 1. Sidebar Navigation Logic
    const navLinks = document.querySelectorAll('.nav-links a');
    const sections = document.querySelectorAll('.content-section');

    navLinks.forEach(link => {
        link.addEventListener('click', (e) => {
            e.preventDefault();
            
            // Remove active from all links and sections
            navLinks.forEach(l => l.classList.remove('active'));
            sections.forEach(s => s.classList.remove('active'));

            // Add active to clicked link
            link.classList.add('active');
            
            // Show corresponding section
            const targetId = link.getAttribute('data-target');
            document.getElementById(targetId).classList.add('active');
        });
    });

    // 2. Manual Product Addition Logic
    const addProductForm = document.getElementById('add-product-form');
    if (addProductForm) {
        addProductForm.addEventListener('submit', async (e) => {
            e.preventDefault();
            const name = document.getElementById('manual-prod-name').value;
            const price = parseFloat(document.getElementById('manual-prod-price').value);
            const category = document.getElementById('manual-prod-cat').value;
            const imageUrl = document.getElementById('manual-prod-img').value || '';
            
            try {
                const response = await fetch('/api/merchant/1/products', {
                    method: 'POST',
                    headers: {
                        'Accept': 'application/json',
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({ name, basePriceUSD: price, category, imageUrl })
                });

                if (response.ok) {
                    const tbody = document.getElementById('products-tbody');
                    const tr = document.createElement('tr');
                    tr.innerHTML = `<td>${name}</td><td>${category}</td><td>$${price.toFixed(2)}</td><td><button class="btn-small"><i class="fa-solid fa-pen"></i></button> <button class="btn-small danger"><i class="fa-solid fa-trash"></i></button></td>`;
                    
                    // Prepend new row
                    tbody.insertBefore(tr, tbody.firstChild);
                    
                    // Reset form
                    addProductForm.reset();
                    alert("تم إضافة المنتج بنجاح!");
                } else {
                    alert("فشل في اضافة المنتج Backend Error");
                }
            } catch (err) {
                console.error(err);
                alert("تعذر الاتصال بالخادم");
            }
        });
    }

    // 3. Excel Bulk Upload Logic
    const excelInput = document.getElementById('excelFileInput');
    if (excelInput) {
        excelInput.addEventListener('change', async (e) => {
            const file = e.target.files[0];
            if (!file) return;
            
            const formData = new FormData();
            formData.append('file', file);
            
            try {
                const response = await fetch('/api/merchant/1/products/upload', {
                    method: 'POST',
                    body: formData
                });

                if (response.ok) {
                    const result = await response.json();
                    alert(`تم رفع المنتجات بنجاح! إجمالي المضاف: ${result.count}`);
                    loadProducts(); // Refresh natively
                } else {
                    alert('فشل رفع الملف Backend Error');
                }
            } catch (err) {
                console.error(err);
                alert('تعذر الاتصال بخادم الرفع');
            }
            excelInput.value = '';
        });
    }

    // Initialize Loaders
    loadOrders();
    loadProducts();
});

const API_BASE = '/api/merchant';
let currentOrder = null;

async function loadProducts() {
    try {
        const res = await fetch(`${API_BASE}/1/products`);
        const products = await res.json();
        const tbody = document.getElementById('products-tbody');
        if(!tbody) return;
        tbody.innerHTML = ''; // Clear default mocks
        
        products.forEach(p => {
            const tr = document.createElement('tr');
            const price = parseFloat(p.basePriceUSD).toFixed(2);
            tr.innerHTML = `<td>${p.name}</td><td>${p.category || 'عام'}</td><td>$${price}</td><td><button class="btn-small"><i class="fa-solid fa-pen"></i></button> <button class="btn-small danger"><i class="fa-solid fa-trash"></i></button></td>`;
            // Append to table
            tbody.appendChild(tr);
        });
    } catch(e) {
        console.error('Failed to load products', e);
    }
}

async function loadOrders() {
    try {
        const res = await fetch(`${API_BASE}/all/orders`);
        const orders = await res.json();
        const container = document.getElementById('ordersContainer');
        container.innerHTML = '';
        
        if(orders.length === 0) {
            container.innerHTML = '<p style="color: #888;">لا توجد طلبات جارية حالياً.</p>';
            return;
        }

        orders.forEach(order => {
            const div = document.createElement('div');
            div.className = 'order-card';
            div.innerHTML = `<strong>الطلب #${order.id}</strong><br/><span style="color:#666; font-size:14px;">معرف المتجر: ${order.retailerId}<br/>المنتجات: ${order.orderItems.length}</span>`;
            div.onclick = () => selectOrder(order, div);
            container.appendChild(div);
        });
    } catch (e) {
        console.error(e);
        document.getElementById('ordersContainer').innerHTML = '<p class="text-danger">Failed to load orders API.</p>';
    }
}

function selectOrder(order, element) {
    document.querySelectorAll('.order-card').forEach(c => c.classList.remove('selected'));
    if(element) element.classList.add('selected');
    
    currentOrder = order;
    const container = document.getElementById('detailsContainer');
    
    let html = `<h2 style="color: #B87333; margin-top:0;">الطلب #${order.id}</h2>`;
    html += `<p style="color: #666;">سعر الصرف وقت الطلب: ${order.exchangeRateAtCheckout}</p>`;
    
    html += `<div id="itemsContainer" style="margin-top: 20px;">`;
    order.orderItems.forEach(item => {
        html += `
        <div class="item-row">
            <span><strong>${item.product?.name || `Product #${item.productId}`}</strong><br/><span style="color:#888;">$${item.lockedPriceUSD.toFixed(2)} للوحدة</span></span>
            <div style="display:flex; align-items:center; gap: 10px;">
                <span style="font-size:14px; color:#666;">الكمية المطلوبة: <b>${item.requestedQuantity}</b></span>
                <input type="number" class="qty-input" id="qty_${item.id}" value="${item.requestedQuantity}" min="0">
            </div>
        </div>`;
    });
    html += `</div>`;
    html += `<button class="btn primary-btn" style="margin-top: 20px;" onclick="acceptAndPrint()">Accept & Print (قبول وطباعة)</button>`;
    container.innerHTML = html;
}

async function acceptAndPrint() {
    if(!currentOrder) return;
    
    const updates = [];
    currentOrder.orderItems.forEach(item => {
        const val = document.getElementById(`qty_${item.id}`).value;
        updates.push({ orderItemId: item.id, newQuantity: parseInt(val) || 0 });
    });

    try {
        const resUpdate = await fetch(`${API_BASE}/order/${currentOrder.id}/update`, {
            method: 'PUT',
            headers: {'Content-Type': 'application/json'},
            body: JSON.stringify(updates)
        });
        const updatedOrder = await resUpdate.json();

        const resAccept = await fetch(`${API_BASE}/order/${updatedOrder.id}/accept`, {
            method: 'POST'
        });
        const finalOrder = await resAccept.json();

        // Print Receipt
        let receiptHtml = `<p>Order #${finalOrder.id}</p>`;
        finalOrder.orderItems.forEach(item => {
            if(item.fulfilledQuantity > 0) {
                receiptHtml += `<div class="receipt-item">
                    <span>${item.fulfilledQuantity}x ${item.product?.name || `Product #${item.productId}`}</span>
                    <span>$${(item.lockedPriceUSD * item.fulfilledQuantity).toFixed(2)}</span>
                </div>`;
            }
        });
        document.getElementById('receiptContent').innerHTML = receiptHtml;
        document.getElementById('receiptTotal').innerText = `TOTAL: ${finalOrder.finalTotalIQD.toLocaleString()} IQD`;

        window.print();
        
        loadOrders();
        document.getElementById('detailsContainer').innerHTML = '<div class="empty-state">اختر طلباً لعرض التفاصيل وتحديد الكميات</div>';
        currentOrder = null;
    } catch(e) {
        alert("Error accepting order.");
    }
}

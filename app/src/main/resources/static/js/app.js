/* =====================================================================
 *  Қойма UI: REST API-мен fetch() арқылы жұмыс істейтін клиент.
 *  Аутентификация — HTTP Basic (тақырып әр сұранысқа қосылады).
 * ===================================================================== */
'use strict';

const state = {
    auth: null,          // "Basic base64(user:pass)"
    user: null,          // {username, roles}
    categories: [], warehouses: [], suppliers: [], employees: [], products: [],
};

const TYPE_LABEL = { IN: 'Кіріс', OUT: 'Шығыс', TRANSFER: 'Ауыстыру', WRITE_OFF: 'Есептен шығару' };
const TYPE_BADGE = { IN: 'ok', OUT: 'info', TRANSFER: 'gray', WRITE_OFF: 'bad' };
const STATUS_BADGE = { 'ҚАЛЫПТЫ': 'ok', 'АЗ': 'warn', 'ТАУСЫЛДЫ': 'bad' };

const $ = (sel) => document.querySelector(sel);
const isAdmin = () => state.user?.roles.includes('ROLE_ADMIN');

/* ---------- Көмекші функциялар ---------- */
function esc(v) {
    return String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
const money = (v) => v == null ? '—' : Number(v).toLocaleString('ru-RU', { maximumFractionDigits: 0 }) + ' ₸';
const num = (v) => v == null ? '—' : Number(v).toLocaleString('ru-RU');
const dt = (v) => v ? v.replace('T', ' ').slice(0, 16) : '—';

function toast(msg, isError = false) {
    const t = $('#toast');
    t.textContent = msg;
    t.className = 'toast' + (isError ? ' error' : '');
    clearTimeout(toast.timer);
    toast.timer = setTimeout(() => t.classList.add('hidden'), 4500);
}

/** API шақыру: JSON жіберу/алу, қателерді бірыңғай өңдеу. */
async function api(method, url, body) {
    const res = await fetch(url, {
        method,
        headers: {
            'Authorization': state.auth,
            'X-Requested-With': 'XMLHttpRequest',
            ...(body ? { 'Content-Type': 'application/json' } : {}),
        },
        body: body ? JSON.stringify(body) : undefined,
    });
    if (res.status === 204) return null;
    const data = await res.json().catch(() => null);
    if (!res.ok) {
        const err = new Error(data?.message || `HTTP ${res.status}`);
        err.status = res.status;
        err.fields = data?.fieldErrors || {};
        throw err;
    }
    return data;
}

function table(el, columns, rows, onRowClick) {
    if (!rows.length) {
        el.innerHTML = `<tr><td class="empty">Деректер жоқ</td></tr>`;
        return;
    }
    const head = '<tr>' + columns.map(c => `<th class="${c.cls || ''}">${c.title}</th>`).join('') + '</tr>';
    const body = rows.map((r, i) => `<tr data-i="${i}" class="${onRowClick ? 'clickable' : ''}">` +
        columns.map(c => `<td class="${c.cls || ''}">${c.render ? c.render(r) : esc(r[c.key])}</td>`).join('') + '</tr>').join('');
    el.innerHTML = `<thead>${head}</thead><tbody>${body}</tbody>`;
    if (onRowClick) {
        el.querySelectorAll('tbody tr').forEach(tr => tr.addEventListener('click', (e) => {
            if (e.target.closest('button')) return;
            onRowClick(rows[+tr.dataset.i]);
        }));
    }
}

function openModal(html) {
    $('#modal-body').innerHTML = html;
    $('#modal').classList.remove('hidden');
}
function closeModal() { $('#modal').classList.add('hidden'); }

/* ---------- Кіру / шығу ---------- */
$('#login-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const f = new FormData(e.target);
    state.auth = 'Basic ' + btoa(unescape(encodeURIComponent(f.get('username') + ':' + f.get('password'))));
    try {
        state.user = await api('GET', '/api/auth/me');
        sessionStorage.setItem('auth', state.auth);
        await startApp();
    } catch (err) {
        $('#login-error').textContent = err.status === 401 ? 'Логин немесе құпиясөз қате' : err.message;
    }
});

$('#logout').addEventListener('click', () => {
    sessionStorage.removeItem('auth');
    location.reload();
});

async function startApp() {
    $('#login-view').classList.add('hidden');
    $('#app-view').classList.remove('hidden');
    $('#user-label').textContent = `${state.user.username} · ${isAdmin() ? 'ADMIN' : 'USER'}`;
    document.querySelectorAll('.admin-only').forEach(el => el.classList.toggle('hidden', !isAdmin()));

    [state.categories, state.warehouses, state.suppliers, state.employees] = await Promise.all([
        api('GET', '/api/categories'), api('GET', '/api/warehouses'),
        api('GET', '/api/suppliers'), api('GET', '/api/employees'),
    ]);
    const catOpts = state.categories.map(c => `<option value="${c.id}">${esc(c.name)}</option>`).join('');
    const whOpts = state.warehouses.map(w => `<option value="${w.id}">${esc(w.name)}</option>`).join('');
    $('#p-category').insertAdjacentHTML('beforeend', catOpts);
    $('#s-warehouse').insertAdjacentHTML('beforeend', whOpts);
    $('#m-warehouse').insertAdjacentHTML('beforeend', whOpts);
    showTab('dashboard');
}

/* ---------- Қойындылар ---------- */
const loaders = {
    dashboard: loadDashboard, products: loadProducts, stock: loadStock,
    movements: loadMovements, reports: loadReports, audit: loadAudit,
};
function showTab(name) {
    document.querySelectorAll('#tabs button').forEach(b => b.classList.toggle('active', b.dataset.tab === name));
    document.querySelectorAll('.tab').forEach(s => s.classList.toggle('hidden', s.id !== 'tab-' + name));
    loaders[name]().catch(err => toast(err.message, true));
}
$('#tabs').addEventListener('click', (e) => { if (e.target.dataset.tab) showTab(e.target.dataset.tab); });
$('#modal-close').addEventListener('click', closeModal);
$('#modal').addEventListener('click', (e) => { if (e.target.id === 'modal') closeModal(); });

/* ---------- Басты бет ---------- */
async function loadDashboard() {
    const [summary, low] = await Promise.all([api('GET', '/api/reports/warehouses'), api('GET', '/api/reports/low-stock')]);
    $('#wh-cards').innerHTML = summary.map(w => `
        <div class="card">
            <div class="title">${esc(w.warehouseName)} <span class="muted">· ${esc(w.city)}</span></div>
            <div class="value">${money(w.totalValue)}</div>
            <div class="meta"><span>${num(w.totalUnits)} бірлік · ${w.productsInStock} позиция</span>
                <span class="badge ${w.lowStockPositions ? 'warn' : 'ok'}">аз: ${w.lowStockPositions}</span></div>
        </div>`).join('');
    table($('#low-table'), [
        { title: 'Қойма', key: 'warehouseName' }, { title: 'Артикул', key: 'sku' }, { title: 'Тауар', key: 'productName' },
        { title: 'Қалдық', cls: 'num', render: r => num(r.quantity) }, { title: 'Минимум', cls: 'num', render: r => num(r.minStock) },
        { title: 'Тапшылық', cls: 'num', render: r => `<span class="badge bad">${num(r.shortage)}</span>` },
    ], low);
}

/* ---------- Тауарлар ---------- */
async function loadProducts() {
    const params = new URLSearchParams();
    if ($('#p-search').value.trim()) params.set('search', $('#p-search').value.trim());
    if ($('#p-category').value) params.set('categoryId', $('#p-category').value);
    if ($('#p-active').value) params.set('active', $('#p-active').value);
    state.products = await api('GET', '/api/products?' + params);
    table($('#products-table'), [
        { title: 'Артикул', key: 'sku' }, { title: 'Атауы', key: 'name' }, { title: 'Санат', key: 'categoryName' },
        { title: 'Бірлік', key: 'unit' }, { title: 'Бағасы', cls: 'num', render: r => money(r.price) },
        { title: 'Мин.', cls: 'num', key: 'minStock' },
        { title: 'Жалпы қалдық', cls: 'num', render: r => `<span class="badge ${r.totalStock < r.minStock ? 'warn' : 'ok'}">${num(r.totalStock)}</span>` },
        { title: 'Мәртебе', render: r => r.active ? '<span class="badge ok">белсенді</span>' : '<span class="badge gray">белсенді емес</span>' },
        { title: '', cls: 'actions', render: r => isAdmin()
            ? `<button class="btn small" data-edit="${r.id}">Өзгерту</button> <button class="btn small danger" data-del="${r.id}">Жою</button>` : '' },
    ], state.products, isAdmin() ? null : (p) => productForm(p, true));
    $('#products-table').querySelectorAll('[data-edit]').forEach(b => b.onclick = () =>
        productForm(state.products.find(p => p.id === +b.dataset.edit)));
    $('#products-table').querySelectorAll('[data-del]').forEach(b => b.onclick = () => deleteProduct(+b.dataset.del));
}

let searchTimer;
$('#p-search').addEventListener('input', () => { clearTimeout(searchTimer); searchTimer = setTimeout(loadProducts, 300); });
$('#p-category').addEventListener('change', loadProducts);
$('#p-active').addEventListener('change', loadProducts);
$('#p-add').addEventListener('click', () => productForm(null));

function productForm(p, readOnly = false) {
    const units = ['дана', 'кг', 'л', 'м', 'қорап'];
    const supIds = new Set((p?.suppliers || []).map(s => s.id));
    const dis = readOnly ? 'disabled' : '';
    openModal(`
        <h1>${p ? (readOnly ? 'Тауар' : 'Тауарды өзгерту') : 'Жаңа тауар'}</h1>
        <form id="product-form" class="form-grid" novalidate>
            <label>Артикул <input name="sku" value="${esc(p?.sku)}" placeholder="EL-1001" ${dis}><span class="field-error" data-f="sku"></span></label>
            <label>Санат <select name="categoryId" ${dis}>${state.categories.map(c =>
                `<option value="${c.id}" ${p?.categoryId === c.id ? 'selected' : ''}>${esc(c.name)}</option>`).join('')}</select>
                <span class="field-error" data-f="categoryId"></span></label>
            <label class="full">Атауы <input name="name" value="${esc(p?.name)}" ${dis}><span class="field-error" data-f="name"></span></label>
            <label>Бағасы, ₸ <input name="price" type="number" step="0.01" value="${p?.price ?? ''}" ${dis}><span class="field-error" data-f="price"></span></label>
            <label>Өлшем бірлігі <select name="unit" ${dis}>${units.map(u =>
                `<option ${p?.unit === u ? 'selected' : ''}>${u}</option>`).join('')}</select><span class="field-error" data-f="unit"></span></label>
            <label>Минималды қалдық <input name="minStock" type="number" value="${p?.minStock ?? 0}" ${dis}><span class="field-error" data-f="minStock"></span></label>
            <label>Мәртебе <select name="active" ${dis}><option value="true">Белсенді</option>
                <option value="false" ${p && !p.active ? 'selected' : ''}>Белсенді емес</option></select></label>
            <label class="full">Жеткізушілер (M:N) <select name="supplierIds" multiple size="4" ${dis}>${state.suppliers.map(s =>
                `<option value="${s.id}" ${supIds.has(s.id) ? 'selected' : ''}>${esc(s.name)}</option>`).join('')}</select></label>
            ${readOnly ? '' : `<div class="full form-actions"><button type="button" class="btn" onclick="closeModal()">Болдырмау</button>
                <button class="btn primary">Сақтау</button></div>`}
        </form>`);
    if (readOnly) return;
    $('#product-form').addEventListener('submit', async (e) => {
        e.preventDefault();
        const f = e.target;
        const body = {
            sku: f.sku.value.trim(), name: f.name.value.trim(), categoryId: +f.categoryId.value, unit: f.unit.value,
            price: f.price.value === '' ? null : +f.price.value,
            minStock: f.minStock.value === '' ? null : +f.minStock.value,
            active: f.active.value === 'true',
            supplierIds: [...f.supplierIds.selectedOptions].map(o => +o.value),
        };
        f.querySelectorAll('.field-error').forEach(s => s.textContent = '');
        try {
            await api(p ? 'PUT' : 'POST', p ? `/api/products/${p.id}` : '/api/products', body);
            closeModal();
            toast(p ? 'Тауар жаңартылды' : 'Тауар қосылды');
            loadProducts();
        } catch (err) {
            Object.entries(err.fields).forEach(([k, v]) => {
                const s = f.querySelector(`[data-f="${k}"]`);
                if (s) s.textContent = v;
            });
            toast(err.message, true);
        }
    });
}

async function deleteProduct(id) {
    const p = state.products.find(x => x.id === id);
    if (!confirm(`«${p.name}» тауарын жою керек пе?`)) return;
    try {
        await api('DELETE', `/api/products/${id}`);
        toast('Тауар жойылды');
        loadProducts();
    } catch (err) { toast(err.message, true); }
}

/* ---------- Қалдықтар ---------- */
async function loadStock() {
    const params = new URLSearchParams();
    if ($('#s-warehouse').value) params.set('warehouseId', $('#s-warehouse').value);
    if ($('#s-status').value) params.set('status', $('#s-status').value);
    if ($('#s-search').value.trim()) params.set('search', $('#s-search').value.trim());
    const rows = await api('GET', '/api/stock?' + params);
    table($('#stock-table'), [
        { title: 'Қойма', key: 'warehouseName' }, { title: 'Артикул', key: 'sku' }, { title: 'Тауар', key: 'productName' },
        { title: 'Санат', key: 'categoryName' }, { title: 'Қалдық', cls: 'num', render: r => num(r.quantity) + ' ' + esc(r.unit) },
        { title: 'Мин.', cls: 'num', key: 'minStock' }, { title: 'Құны', cls: 'num', render: r => money(r.stockValue) },
        { title: 'Мәртебе', render: r => `<span class="badge ${STATUS_BADGE[r.status]}">${esc(r.status)}</span>` },
    ], rows);
}
$('#s-warehouse').addEventListener('change', loadStock);
$('#s-status').addEventListener('change', loadStock);
$('#s-search').addEventListener('input', () => { clearTimeout(searchTimer); searchTimer = setTimeout(loadStock, 300); });

/* ---------- Қозғалыстар ---------- */
async function loadMovements() {
    const params = new URLSearchParams({ limit: 200 });
    if ($('#m-type').value) params.set('type', $('#m-type').value);
    if ($('#m-warehouse').value) params.set('warehouseId', $('#m-warehouse').value);
    if ($('#m-from').value) params.set('from', $('#m-from').value);
    if ($('#m-to').value) params.set('to', $('#m-to').value);
    if ($('#m-doc').value.trim()) params.set('doc', $('#m-doc').value.trim());
    const rows = await api('GET', '/api/movements?' + params);
    table($('#movements-table'), [
        { title: 'Нөмірі', key: 'docNumber' }, { title: 'Күні', render: r => dt(r.movementDate) },
        { title: 'Түрі', render: r => `<span class="badge ${TYPE_BADGE[r.type]}">${TYPE_LABEL[r.type]}</span>` },
        { title: 'Қойма', render: r => esc(r.warehouseName) + (r.targetWarehouseName ? ' → ' + esc(r.targetWarehouseName) : '') },
        { title: 'Жеткізуші', render: r => esc(r.supplierName || '—') }, { title: 'Қызметкер', key: 'employeeName' },
        { title: 'Ескертпе', render: r => esc(r.note || '') },
    ], rows, (m) => showMovement(m.id));
}
['#m-type', '#m-warehouse', '#m-from', '#m-to'].forEach(s => $(s).addEventListener('change', loadMovements));
$('#m-doc').addEventListener('input', () => { clearTimeout(searchTimer); searchTimer = setTimeout(loadMovements, 300); });
$('#m-add').addEventListener('click', movementForm);

async function showMovement(id) {
    const m = await api('GET', `/api/movements/${id}`);
    openModal(`
        <h1>${esc(m.docNumber)} <span class="badge ${TYPE_BADGE[m.type]}">${TYPE_LABEL[m.type]}</span></h1>
        <p class="muted">${dt(m.movementDate)} · ${esc(m.warehouseName)}${m.targetWarehouseName ? ' → ' + esc(m.targetWarehouseName) : ''}
           ${m.supplierName ? ' · ' + esc(m.supplierName) : ''} · ${esc(m.employeeName)}</p>
        ${m.note ? `<p>${esc(m.note)}</p>` : ''}
        <table class="grid" id="m-lines"></table>
        <div class="form-actions">
            <b style="margin-right:auto">Барлығы: ${num(m.totalQuantity)} бірлік · ${money(m.totalAmount)}</b>
            ${isAdmin() ? `<button class="btn danger" id="m-del">Құжатты жою (сторно)</button>` : ''}
        </div>`);
    table($('#m-lines'), [
        { title: 'Артикул', key: 'sku' }, { title: 'Тауар', key: 'productName' },
        { title: 'Саны', cls: 'num', key: 'quantity' }, { title: 'Бағасы', cls: 'num', render: r => money(r.unitPrice) },
        { title: 'Сомасы', cls: 'num', render: r => money(r.amount) },
    ], m.items);
    if (isAdmin()) $('#m-del').onclick = async () => {
        if (!confirm('Құжатты жойсаңыз, қалдық кері қайтарылады. Жалғастыру керек пе?')) return;
        try {
            await api('DELETE', `/api/movements/${id}`);
            closeModal(); toast('Құжат жойылды, қалдық кері қайтарылды'); loadMovements();
        } catch (err) { toast(err.message, true); }
    };
}

async function movementForm() {
    if (!state.products.length) state.products = await api('GET', '/api/products?active=true');
    const active = state.products.filter(p => p.active);
    const prodOpts = active.map(p => `<option value="${p.id}" data-price="${p.price}">${esc(p.sku)} — ${esc(p.name)}</option>`).join('');
    const whOpts = state.warehouses.map(w => `<option value="${w.id}">${esc(w.name)}</option>`).join('');
    openModal(`
        <h1>Жаңа қозғалыс құжаты</h1>
        <form id="movement-form" class="form-grid" novalidate>
            <label>Түрі <select name="type">${Object.entries(TYPE_LABEL).map(([k, v]) =>
                `<option value="${k}" ${k === 'OUT' ? 'selected' : ''}>${v}</option>`).join('')}</select></label>
            <label>Қойма <select name="warehouseId">${whOpts}</select></label>
            <label data-show="TRANSFER">Қабылдаушы қойма <select name="targetWarehouseId">${whOpts}</select></label>
            <label data-show="IN">Жеткізуші <select name="supplierId">${state.suppliers.map(s =>
                `<option value="${s.id}">${esc(s.name)}</option>`).join('')}</select></label>
            <label>Қызметкер <select name="employeeId"></select></label>
            <label class="full">Ескертпе <input name="note" maxlength="255"></label>
            <div class="full">
                <table class="grid lines"><thead><tr><th>Тауар</th><th style="width:110px">Саны</th><th style="width:140px">Бағасы, ₸</th><th style="width:40px"></th></tr></thead>
                <tbody id="lines"></tbody></table>
                <button type="button" class="btn small" id="add-line" style="margin-top:8px">+ Жол қосу</button>
            </div>
            <div class="full form-actions"><button type="button" class="btn" onclick="closeModal()">Болдырмау</button>
                <button class="btn primary">Тіркеу</button></div>
        </form>`);
    const f = $('#movement-form');
    const addLine = () => {
        const tr = document.createElement('tr');
        tr.innerHTML = `<td><select class="l-prod">${prodOpts}</select></td><td><input class="l-qty" type="number" min="1" value="1"></td>
            <td><input class="l-price" type="number" step="0.01" placeholder="тауар бағасы"></td>
            <td><button type="button" class="btn small danger">×</button></td>`;
        tr.querySelector('button').onclick = () => tr.remove();
        $('#lines').appendChild(tr);
    };
    const sync = () => {
        f.querySelectorAll('[data-show]').forEach(l => l.classList.toggle('hidden', l.dataset.show !== f.type.value));
        const whId = +f.warehouseId.value;
        f.employeeId.innerHTML = state.employees.filter(e => e.warehouseId === whId)
            .map(e => `<option value="${e.id}">${esc(e.fullName)} (${esc(e.position)})</option>`).join('');
    };
    f.type.onchange = sync; f.warehouseId.onchange = sync;
    $('#add-line').onclick = addLine;
    sync(); addLine();

    f.addEventListener('submit', async (e) => {
        e.preventDefault();
        const items = [...$('#lines').querySelectorAll('tr')].map(tr => ({
            productId: +tr.querySelector('.l-prod').value,
            quantity: +tr.querySelector('.l-qty').value,
            unitPrice: tr.querySelector('.l-price').value === '' ? null : +tr.querySelector('.l-price').value,
        }));
        const body = {
            type: f.type.value, warehouseId: +f.warehouseId.value, employeeId: +f.employeeId.value,
            targetWarehouseId: f.type.value === 'TRANSFER' ? +f.targetWarehouseId.value : null,
            supplierId: f.type.value === 'IN' ? +f.supplierId.value : null,
            note: f.note.value.trim() || null, items,
        };
        try {
            const m = await api('POST', '/api/movements', body);
            closeModal(); toast(`${m.docNumber} құжаты тіркелді`); loadMovements();
        } catch (err) {
            const fields = Object.values(err.fields);
            toast(err.message + (fields.length ? ': ' + fields.join('; ') : ''), true);
        }
    });
}

/* ---------- Есептер ---------- */
async function loadReports() {
    const [monthly, top] = await Promise.all([api('GET', '/api/reports/monthly-sales'), api('GET', '/api/reports/turnover?limit=10')]);
    drawChart(monthly);
    table($('#monthly-table'), [
        { title: 'Ай', key: 'month' }, { title: 'Құжаттар', cls: 'num', key: 'documents' },
        { title: 'Сатылым', cls: 'num', render: r => money(r.sales) },
        { title: 'Өзгеріс (LAG)', cls: 'num', render: r => r.changePercent == null ? '—'
            : `<span class="badge ${r.changePercent >= 0 ? 'ok' : 'bad'}">${r.changePercent > 0 ? '+' : ''}${r.changePercent}%</span>` },
    ], monthly);
    table($('#turnover-table'), [
        { title: 'Артикул', key: 'sku' }, { title: 'Тауар', key: 'productName' }, { title: 'Санат', key: 'categoryName' },
        { title: 'Кіріс', cls: 'num', render: r => num(r.qtyIn) }, { title: 'Шығыс', cls: 'num', render: r => num(r.qtyOut) },
        { title: 'Есептен шығ.', cls: 'num', render: r => num(r.qtyWrittenOff) },
        { title: 'Сатылым сомасы', cls: 'num', render: r => money(r.salesAmount) },
        { title: 'Соңғы қозғалыс', render: r => dt(r.lastMovement) },
    ], top);
}

function drawChart(rows) {
    const W = 900, H = 240, pad = { l: 70, r: 10, t: 10, b: 28 };
    const max = Math.max(...rows.map(r => +r.sales), 1);
    const bw = (W - pad.l - pad.r) / rows.length;
    const y = v => pad.t + (H - pad.t - pad.b) * (1 - v / max);
    const ticks = [0, .25, .5, .75, 1].map(k => max * k);
    $('#monthly-chart').innerHTML = `<svg viewBox="0 0 ${W} ${H}" preserveAspectRatio="none">
        ${ticks.map(t => `<line x1="${pad.l}" x2="${W - pad.r}" y1="${y(t)}" y2="${y(t)}" stroke="#e2e7ec"/>
            <text x="${pad.l - 6}" y="${y(t) + 4}" text-anchor="end">${(t / 1e6).toFixed(0)} млн</text>`).join('')}
        ${rows.map((r, i) => `<rect class="bar" x="${pad.l + i * bw + bw * .15}" y="${y(+r.sales)}" width="${bw * .7}"
            height="${H - pad.b - y(+r.sales)}" rx="3"><title>${r.month}: ${money(r.sales)}</title></rect>
            <text x="${pad.l + i * bw + bw / 2}" y="${H - 8}" text-anchor="middle">${r.month.slice(5)}</text>`).join('')}
    </svg>`;
}

$('#r-refresh').addEventListener('click', async () => {
    try { await api('POST', '/api/admin/refresh-reports'); toast('Материалданған көрініс жаңартылды'); loadReports(); }
    catch (err) { toast(err.message, true); }
});

/* ---------- Аудит ---------- */
async function loadAudit() {
    const rows = await api('GET', '/api/admin/audit?limit=100');
    table($('#audit-table'), [
        { title: '№', key: 'id' }, { title: 'Уақыты', render: r => dt(r.changedAt) },
        { title: 'Қойма', key: 'warehouseName' }, { title: 'Артикул', key: 'sku' }, { title: 'Тауар', key: 'productName' },
        { title: 'Бұрын', cls: 'num', render: r => num(r.oldQuantity) }, { title: 'Кейін', cls: 'num', render: r => num(r.newQuantity) },
        { title: 'Δ', cls: 'num', render: r => { const d = r.newQuantity - (r.oldQuantity ?? 0);
            return `<span class="badge ${d >= 0 ? 'ok' : 'bad'}">${d > 0 ? '+' : ''}${d}</span>`; } },
        { title: 'Операция', key: 'operation' }, { title: 'Кім', key: 'changedBy' },
    ], rows);
}

/* ---------- Сессияны қалпына келтіру ---------- */
(async () => {
    const saved = sessionStorage.getItem('auth');
    if (!saved) return;
    state.auth = saved;
    try { state.user = await api('GET', '/api/auth/me'); await startApp(); }
    catch { sessionStorage.removeItem('auth'); }
})();

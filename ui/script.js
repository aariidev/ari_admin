const announcementEl = document.getElementById('announcement');
const announceTitle = document.getElementById('announce-title');
const announceMessage = document.getElementById('announce-message');
const announceAuthor = document.getElementById('announce-author');
const announceTime = document.getElementById('announce-time');
const announceBar = document.getElementById('announce-bar');
const panelPulse = document.getElementById('panel-pulse');
const warnOverlay = document.getElementById('warn-overlay');
const warnTitle = document.getElementById('warn-title');
const warnCount = document.getElementById('warn-count');
const warnReason = document.getElementById('warn-reason');
const warnClose = document.getElementById('warn-close');

const adminPanel = document.getElementById('admin-panel');
const panelTitle = document.getElementById('panel-title');
const panelTag = document.getElementById('panel-tag');
const panelDepth = document.getElementById('panel-depth');
const panelGrid = document.getElementById('panel-grid');
const panelBreadcrumbs = document.getElementById('panel-breadcrumbs');
const panelBack = document.getElementById('panel-back');
const panelClose = document.getElementById('panel-close');
const panelSearchWrap = document.getElementById('panel-search-wrap');
const panelSearch = document.getElementById('panel-search');
const panelBackdrop = document.querySelector('.panel-backdrop');

const inputModal = document.getElementById('input-modal');
const inputForm = document.getElementById('input-form');
const inputHeading = document.getElementById('input-heading');
const inputCancel = document.getElementById('input-cancel');

const alertModal = document.getElementById('alert-modal');
const alertHeader = document.getElementById('alert-header');
const alertContent = document.getElementById('alert-content');
const alertCancel = document.getElementById('alert-cancel');
const alertConfirm = document.getElementById('alert-confirm');

const toastStack = document.getElementById('toast-stack');

let announceTimer = null;
let barAnim = null;
let currentMenuItems = [];
let currentBreadcrumbs = [];
let inputFields = [];
let toastId = 0;

function post(action, data = {}) {
    return fetch(`https://${GetParentResourceName()}/${action}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data),
    });
}

function formatTime() {
    return new Date().toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' });
}

function faIcon(name) {
    if (!name) return 'fa-circle';
    if (name.startsWith('fa-')) return name;
    return `fa-${name}`;
}

function isModalOpen() {
    return !inputModal.classList.contains('hidden') || !alertModal.classList.contains('hidden');
}

function renderBreadcrumbs(crumbs) {
    currentBreadcrumbs = crumbs || [];
    panelBreadcrumbs.innerHTML = '';

    if (!currentBreadcrumbs.length) {
        panelBreadcrumbs.classList.add('hidden');
        return;
    }

    panelBreadcrumbs.classList.remove('hidden');
    currentBreadcrumbs.forEach((crumb, i) => {
        if (i > 0) {
            const sep = document.createElement('span');
            sep.className = 'crumb-sep';
            sep.textContent = '›';
            panelBreadcrumbs.appendChild(sep);
        }

        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'crumb' + (i === currentBreadcrumbs.length - 1 ? ' active' : '');
        btn.textContent = crumb.title;
        if (i < currentBreadcrumbs.length - 1) {
            btn.addEventListener('click', () => post('menuBreadcrumb', { id: crumb.id }));
        }
        panelBreadcrumbs.appendChild(btn);
    });

    const depth = String(currentBreadcrumbs.length).padStart(2, '0');
    panelDepth.textContent = `NIVEL ${depth}`;
}

function renderMenuItems(items, filter = '') {
    panelGrid.innerHTML = '';
    const q = filter.toLowerCase().trim();
    let visualIdx = 0;

    items.forEach((item) => {
        const text = `${item.title} ${item.description}`.toLowerCase();
        if (q && !text.includes(q)) return;

        const card = document.createElement('button');
        card.type = 'button';
        card.className = 'panel-card' + (item.disabled ? ' disabled' : '');
        card.style.setProperty('--card-color', item.color || '#00f0ff');
        card.style.animationDelay = `${visualIdx * 0.05}s`;
        visualIdx++;

        card.innerHTML = `
            <div class="panel-card-glow"></div>
            <div class="panel-card-icon"><i class="fa-solid ${faIcon(item.icon)}"></i></div>
            <div class="panel-card-title">${item.title}</div>
            ${item.description ? `<div class="panel-card-desc">${item.description}</div>` : ''}
            ${item.submenu ? '<span class="panel-card-badge"><i class="fa-solid fa-layer-group"></i></span>' : ''}
        `;

        if (!item.disabled) {
            card.addEventListener('click', () => post('menuSelect', { index: item.index }));
        }

        panelGrid.appendChild(card);
    });

    if (!panelGrid.children.length) {
        const empty = document.createElement('div');
        empty.className = 'panel-empty';
        empty.innerHTML = '<i class="fa-solid fa-ban"></i><span>Sin resultados</span>';
        panelGrid.appendChild(empty);
    }
}

function openMenu(data) {
    currentMenuItems = data.items || [];
    const searchEnabled = currentMenuItems.length > 6;

    panelTitle.textContent = data.title || 'ARI ADMIN';
    panelTag.textContent = data.tag || 'SYS_PANEL';
    panelBack.classList.toggle('hidden', !data.canBack);

    panelSearchWrap.classList.toggle('hidden', !searchEnabled);
    panelSearch.value = '';

    const opacity = typeof data.backdropOpacity === 'number' ? data.backdropOpacity : 0.12;
    if (panelBackdrop) {
        panelBackdrop.style.background = opacity <= 0
            ? 'transparent'
            : `radial-gradient(ellipse at center, transparent 25%, rgba(0, 0, 0, ${opacity}) 100%)`;
    }

    renderBreadcrumbs(data.breadcrumbs || []);
    renderMenuItems(currentMenuItems);

    adminPanel.classList.remove('hidden', 'closing');
    if (data.animate === false) {
        adminPanel.classList.add('no-animate');
        requestAnimationFrame(() => adminPanel.classList.remove('no-animate'));
    }
}

function closeMenu() {
    adminPanel.classList.add('closing');
    setTimeout(() => {
        adminPanel.classList.add('hidden');
        adminPanel.classList.remove('closing');
    }, 280);
}

function buildInputField(field, index) {
    const wrap = document.createElement('div');
    wrap.className = 'form-field';

    const label = document.createElement('label');
    label.textContent = field.label || `Campo ${index + 1}`;
    label.htmlFor = `field-${index}`;
    wrap.appendChild(label);

    let input;
    const type = field.type || 'input';

    if (type === 'textarea') {
        input = document.createElement('textarea');
        input.rows = 4;
    } else if (type === 'select' || type === 'multi-select') {
        input = document.createElement('select');
        if (type === 'multi-select') input.multiple = true;

        const empty = document.createElement('option');
        empty.value = '';
        empty.textContent = '— Seleccionar —';
        input.appendChild(empty);

        (field.options || []).forEach((opt) => {
            const option = document.createElement('option');
            option.value = opt.value;
            option.textContent = opt.label;
            input.appendChild(option);
        });

        if (field.searchable && field.options && field.options.length > 8) {
            wrap.classList.add('has-filter');
            const filter = document.createElement('input');
            filter.type = 'text';
            filter.className = 'select-filter';
            filter.placeholder = 'Filtrar opciones...';
            filter.addEventListener('input', () => {
                const q = filter.value.toLowerCase();
                Array.from(input.options).forEach((opt, i) => {
                    if (i === 0) return;
                    opt.hidden = q && !opt.textContent.toLowerCase().includes(q);
                });
            });
            wrap.insertBefore(filter, label.nextSibling);
        }
    } else if (type === 'checkbox') {
        input = document.createElement('input');
        input.type = 'checkbox';
    } else if (type === 'number') {
        input = document.createElement('input');
        input.type = 'number';
        if (field.min != null) input.min = field.min;
        if (field.max != null) input.max = field.max;
    } else {
        input = document.createElement('input');
        input.type = field.password ? 'password' : 'text';
    }

    input.id = `field-${index}`;
    input.name = `field-${index}`;
    if (field.placeholder) input.placeholder = field.placeholder;
    if (field.default != null && type !== 'checkbox') input.value = field.default;
    if (field.default === true && type === 'checkbox') input.checked = true;
    if (field.required) input.required = true;

    wrap.appendChild(input);
    if (field.description) {
        const hint = document.createElement('span');
        hint.className = 'form-hint';
        hint.textContent = field.description;
        wrap.appendChild(hint);
    }

    return wrap;
}

function collectInputValues() {
    const values = [];
    inputFields.forEach((field, i) => {
        const el = document.getElementById(`field-${i}`);
        if (!el) {
            values.push(null);
            return;
        }

        if (field.type === 'checkbox') {
            values.push(el.checked);
        } else if (field.type === 'number') {
            const n = parseFloat(el.value);
            values.push(Number.isNaN(n) ? el.value : n);
        } else if (field.type === 'multi-select') {
            values.push(Array.from(el.selectedOptions).map((o) => o.value));
        } else {
            values.push(el.value);
        }
    });
    return values;
}

function openInputDialog(data) {
    inputFields = data.fields || [];
    inputHeading.textContent = data.heading || 'Entrada';
    inputForm.innerHTML = '';
    inputFields.forEach((field, i) => inputForm.appendChild(buildInputField(field, i)));
    inputCancel.classList.toggle('hidden', data.allowCancel === false);
    inputModal.classList.remove('hidden');
    const first = inputForm.querySelector('input, textarea, select');
    if (first) setTimeout(() => first.focus(), 80);
}

function closeInputDialog() {
    inputModal.classList.add('hidden');
    inputForm.innerHTML = '';
    inputFields = [];
}

function openAlertDialog(data) {
    alertHeader.textContent = data.header || 'Confirmar';
    alertContent.textContent = data.content || '';
    const showCancel = data.cancel !== false;
    alertCancel.classList.toggle('hidden', !showCancel);
    alertConfirm.textContent = (data.labels && data.labels.confirm) || 'CONFIRMAR';
    alertCancel.textContent = (data.labels && data.labels.cancel) || 'CANCELAR';
    alertModal.classList.remove('hidden');
}

function closeAlertDialog() {
    alertModal.classList.add('hidden');
}

function showToast(data) {
    const id = ++toastId;
    const type = data.type || 'inform';
    const toast = document.createElement('div');
    toast.className = `toast toast-${type}`;
    toast.dataset.id = String(id);

    const icons = {
        success: 'fa-circle-check',
        error: 'fa-circle-xmark',
        info: 'fa-circle-info',
        inform: 'fa-circle-info',
        warning: 'fa-triangle-exclamation',
    };

    toast.innerHTML = `
        <div class="toast-icon"><i class="fa-solid ${icons[type] || icons.inform}"></i></div>
        <div class="toast-body">
            <div class="toast-title">${data.title || 'Admin'}</div>
            <div class="toast-desc">${data.description || ''}</div>
        </div>
        <div class="toast-bar"></div>
    `;

    toastStack.appendChild(toast);

    const duration = data.duration || 4500;
    const bar = toast.querySelector('.toast-bar');
    bar.animate([{ transform: 'scaleX(1)' }, { transform: 'scaleX(0)' }], { duration, easing: 'linear' });

    setTimeout(() => {
        toast.classList.add('toast-out');
        setTimeout(() => toast.remove(), 350);
    }, duration);
}

function showAnnouncement(data) {
    if (announceTimer) clearTimeout(announceTimer);
    if (barAnim) barAnim.cancel();

    announceTitle.textContent = data.title || 'TRANSMISIÓN DEL SISTEMA';
    announceMessage.textContent = data.message || '';
    announceAuthor.textContent = data.author ? `// ${data.author}` : '';
    announceTime.textContent = formatTime();

    announcementEl.classList.remove('hidden', 'hiding');
    announceBar.style.transform = 'scaleX(1)';

    const duration = data.duration || 9000;
    barAnim = announceBar.animate(
        [{ transform: 'scaleX(1)' }, { transform: 'scaleX(0)' }],
        { duration, easing: 'linear', fill: 'forwards' }
    );

    announceTimer = setTimeout(() => {
        announcementEl.classList.add('hiding');
        setTimeout(() => {
            announcementEl.classList.add('hidden');
            announcementEl.classList.remove('hiding');
        }, 500);
    }, duration);
}

function showPanelPulse() {
    panelPulse.classList.remove('hidden');
    setTimeout(() => panelPulse.classList.add('hidden'), 1200);
}

function showWarn(data) {
    warnTitle.textContent = data.title || 'ADVERTENCIA DEL STAFF';
    warnCount.textContent = data.count || '';
    warnReason.textContent = data.reason || '';
    warnOverlay.classList.remove('hidden');
}

function hideWarn() {
    warnOverlay.classList.add('hidden');
    post('warnClosed');
}

panelBack.addEventListener('click', () => post('menuBack'));
panelClose.addEventListener('click', () => post('menuClose'));
warnClose.addEventListener('click', hideWarn);

panelSearch.addEventListener('input', () => {
    renderMenuItems(currentMenuItems, panelSearch.value);
});

inputCancel.addEventListener('click', () => {
    post('dialogCancel');
    closeInputDialog();
});

alertCancel.addEventListener('click', () => {
    post('dialogCancel');
    closeAlertDialog();
});

alertConfirm.addEventListener('click', () => {
    post('dialogConfirm');
    closeAlertDialog();
});

inputForm.addEventListener('submit', (e) => {
    e.preventDefault();
    if (!inputForm.checkValidity()) {
        inputForm.reportValidity();
        return;
    }
    post('dialogSubmit', { values: collectInputValues() });
    closeInputDialog();
});

document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape') return;

    if (!inputModal.classList.contains('hidden')) {
        post('dialogCancel');
        closeInputDialog();
        return;
    }
    if (!alertModal.classList.contains('hidden')) {
        post('dialogCancel');
        closeAlertDialog();
        return;
    }
    if (!adminPanel.classList.contains('hidden')) {
        post('menuClose');
        return;
    }
    if (!warnOverlay.classList.contains('hidden')) {
        hideWarn();
    }
});

window.addEventListener('message', (event) => {
    const { action, data } = event.data || {};
    switch (action) {
        case 'openMenu':
            openMenu(data || {});
            break;
        case 'closeMenu':
            closeMenu();
            break;
        case 'openInput':
            openInputDialog(data || {});
            break;
        case 'openAlert':
            openAlertDialog(data || {});
            break;
        case 'notify':
            showToast(data || {});
            break;
        case 'announcement':
            showAnnouncement(data || {});
            break;
        case 'panelPulse':
            showPanelPulse();
            break;
        case 'warn':
            showWarn(data || {});
            break;
        case 'hideAll':
            closeMenu();
            closeInputDialog();
            closeAlertDialog();
            announcementEl.classList.add('hidden');
            warnOverlay.classList.add('hidden');
            panelPulse.classList.add('hidden');
            toastStack.innerHTML = '';
            break;
    }
});
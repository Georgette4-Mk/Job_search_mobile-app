// web/js/app.js
// Application navigation, dashboard and role-based UI.

function escapeHtml(value) {
    return String(value ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#039;');
}

function togglePassword(inputId) {
    const input = document.getElementById(inputId);
    const button = document.querySelector(`[data-password-target="${inputId}"]`);
    if (!input || !button) return;
    const isHidden = input.type === 'password';
    input.type = isHidden ? 'text' : 'password';
    const icon = button.querySelector('i');
    if (icon) icon.className = isHidden ? 'fas fa-eye-slash' : 'fas fa-eye';
}

function openApplication() {
    document.getElementById('auth-container').hidden = true;
    document.getElementById('app-container').hidden = false;
    updateRoleUI();
    navigateTo('dashboard');
    console.log('[App] Application opened and dashboard loading requested');
}

function updateRoleUI() {
    const role = getUserRole();
    const name = currentUserData?.full_name || currentUserData?.fullName || 'User';
    
    document.getElementById('user-name').textContent = name;
    document.getElementById('dash-user-name').textContent = name;
    document.getElementById('user-role').textContent = role === 'employer' ? 'Employer' : 'Artisan';
    
    document.getElementById('portfolio-nav').hidden = role !== 'artisan';
    document.getElementById('post-job-nav').hidden = role !== 'employer';
    document.getElementById('applications-nav').hidden = role !== 'employer';
    
    const primary = document.getElementById('quick-action-primary');
    const secondary = document.getElementById('quick-action-secondary');
    const eyebrow = document.getElementById('dashboard-eyebrow');
    const badge = document.getElementById('dashboard-badge');
    const subtitle = document.getElementById('dashboard-subtitle');
    
    if (role === 'employer') {
        primary.innerHTML = '<i class="fas fa-plus-circle"></i> Post Job';
        primary.dataset.page = 'post-job';
        secondary.innerHTML = '<i class="fas fa-bell"></i> Notifications';
        secondary.dataset.page = 'notifications';
        eyebrow.textContent = 'Employer workspace';
        badge.textContent = 'Hire talent';
        subtitle.textContent = 'Post jobs, review candidates, and keep your hiring pipeline moving.';
    } else {
        primary.innerHTML = '<i class="fas fa-search"></i> Find Jobs';
        primary.dataset.page = 'jobs';
        secondary.innerHTML = '<i class="fas fa-plus"></i> Add Portfolio';
        secondary.dataset.page = 'portfolio';
        eyebrow.textContent = 'Artisan workspace';
        badge.textContent = 'Ready to grow';
        subtitle.textContent = 'Your opportunities, applications, and portfolio are all in one place.';
    }
    console.log('[App] UI updated for', role);
}

function navigateTo(page) {
    if (page === 'portfolio' && !isArtisan()) return denyAccess('portfolio');
    if (page === 'post-job' && !isEmployer()) return denyAccess('post-job');
    
    const target = document.getElementById(`page-${page}`);
    if (!target) {
        console.warn('[App] Unknown page:', page);
        return;
    }
    
    document.querySelectorAll('.page').forEach(el => {
        el.hidden = true;
        el.classList.remove('active');
    });
    
    target.hidden = false;
    target.classList.add('active');
    
    document.querySelectorAll('.nav-btn').forEach(btn => {
        btn.classList.toggle('active', btn.dataset.page === page);
    });
    
    console.log('[App] Navigated to', page);
    
    if (page === 'jobs') loadJobs();
    if (page === 'portfolio') loadPortfolio();
    if (page === 'notifications') loadNotifications();
    if (page === 'applications') loadEmployerApplications();
    if (page === 'dashboard') loadDashboardData();
}

function denyAccess(feature) {
    const isPostJob = feature === 'post-job';
    document.getElementById('access-denied-title').textContent = 'Access Denied';
    document.getElementById('access-denied-message').textContent = isPostJob
        ? 'Access Denied: Only employers can post jobs. To post jobs, you need to create an employer account with a different email and phone number.'
        : 'Access Denied: Only artisans can upload portfolios.';
    document.getElementById('create-employer-account').hidden = !isPostJob;
    document.getElementById('access-denied-modal').hidden = false;
    console.warn('[App] Access denied:', feature);
}

async function loadDashboardData() {
    try {
        const jobs = await apiJson(`${API_BASE}/jobs/`);
        document.getElementById('stat-jobs').textContent = Array.isArray(jobs) ? jobs.length : 0;
        const recent = document.getElementById('recent-jobs');
        
        if (jobs?.length) {
            recent.innerHTML = jobs.slice(0, 5).map(job => `
                <div class="job-card">
                    <div>
                        <h4>${escapeHtml(job.title)}</h4>
                        <p><i class="fas fa-map-marker-alt"></i> ${escapeHtml(job.location)}</p>
                    </div>
                </div>
            `).join('');
        } else {
            recent.innerHTML = '<p>No jobs available right now.</p>';
        }
        console.log('[App] Dashboard jobs loaded');
    } catch (error) {
        console.error('[App] Dashboard load failed', error);
    }
}

function loadNotifications() {
    const container = document.getElementById('notifications-container');
    if (!container || !currentUserData?.user_id) return;
    const role = getUserRole();
    apiJson(`${API_BASE}/notifications/?user=${encodeURIComponent(currentUserData.user_id)}&role=${role}`)
        .then(notifications => {
            container.innerHTML = notifications.length ? notifications.map(item => `
                <div class="job-card"><div><h4>${escapeHtml(item.notification_type || 'Update')}</h4>
                <p>${escapeHtml(item.message)}</p></div><small>${new Date(item.created_at).toLocaleString()}</small></div>
            `).join('') : '<div class="empty-state"><p>No notifications yet.</p></div>';
        }).catch(error => { container.innerHTML = `<div class="empty-state"><p>${escapeHtml(error.message)}</p></div>`; });
}

function loadEmployerApplications() {
    const container = document.getElementById('employer-applications-container');
    if (!container || !isEmployer() || !currentUserData?.user_id) return;
    apiJson(`${API_BASE}/applications/?employer=${encodeURIComponent(currentUserData.user_id)}`)
        .then(applications => {
            container.innerHTML = applications.length ? applications.map(item => `
                <div class="job-card"><div><h4>${escapeHtml(item.artisan_name)}: ${escapeHtml(item.job_title)}</h4>
                <p>Status: ${escapeHtml(item.status.replace('_', ' '))}</p></div>
                <small>${new Date(item.applied_at).toLocaleDateString()}</small></div>
            `).join('') : '<div class="empty-state"><p>No applications received yet.</p></div>';
        }).catch(error => { container.innerHTML = `<div class="empty-state"><p>${escapeHtml(error.message)}</p></div>`; });
}

// ============================================================
// EVENT LISTENERS
// ============================================================

document.addEventListener('DOMContentLoaded', () => {
    testBackendConnection().then(connected => {
        console.log(connected ? '[App] Django backend is reachable.' : '[App] Django backend is unavailable at startup.');
    }).catch(error => {
        console.warn('[App] Django backend check failed.', error.message);
    });

    // Navigation buttons
    document.querySelectorAll('.nav-btn, .quick-action').forEach(btn => {
        btn.addEventListener('click', () => {
            console.log('[App] Navigation action clicked', btn.dataset.page);
            navigateTo(btn.dataset.page);
        });
    });

    // Password toggles
    document.querySelectorAll('.password-toggle').forEach(button => {
        button.addEventListener('click', () => togglePassword(button.dataset.passwordTarget));
    });

    // Search
    document.getElementById('job-search-button').addEventListener('click', searchJobs);
    document.getElementById('job-search').addEventListener('keypress', function(e) {
        if (e.key === 'Enter') searchJobs();
    });

    // Post job form
    document.getElementById('post-job-form').addEventListener('submit', e => {
        e.preventDefault();
        postJob();
    });

    // Close modal
    const closeModal = () => {
        document.getElementById('access-denied-modal').hidden = true;
    };
    document.getElementById('close-access-modal').addEventListener('click', closeModal);
    document.getElementById('cancel-access-modal').addEventListener('click', closeModal);

    // Create employer account redirect
    document.getElementById('create-employer-account').addEventListener('click', async () => {
        const source = { email: currentUserData?.email || '', phone: currentUserData?.phone || '' };
        sessionStorage.setItem('employerSignupFrom', JSON.stringify(source));
        sessionStorage.setItem('employerSignupIntent', 'true');
        closeModal();
        await logoutUser();
        showSignupScreen('employer');
        console.log('[App] Redirected to employer signup');
    });
});

// ============================================================
// GLOBAL EXPORTS
// ============================================================

window.openApplication = openApplication;
window.navigateTo = navigateTo;
window.denyAccess = denyAccess;
window.escapeHtml = escapeHtml;
window.togglePassword = togglePassword;
window.loadNotifications = loadNotifications;
window.loadEmployerApplications = loadEmployerApplications;
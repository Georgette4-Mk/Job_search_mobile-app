// ============================================================
// ADMIN - LOGIN & DASHBOARD
// ============================================================

// ============================================================
// LOGIN PAGE
// ============================================================

const ADMIN_EMAIL = "admin@jobsearch.com";
const ADMIN_PASSWORD = "admin123";

document.addEventListener('DOMContentLoaded', function() {
    const loginForm = document.getElementById('admin-login-form');
    if (loginForm) {
        loginForm.addEventListener('submit', function(e) {
            e.preventDefault();
            const email = document.getElementById('admin-email').value.trim();
            const password = document.getElementById('admin-password').value.trim();
            const errorEl = document.getElementById('login-error');

            if (email === ADMIN_EMAIL && password === ADMIN_PASSWORD) {
                localStorage.setItem('adminLoggedIn', 'true');
                localStorage.setItem('adminName', 'Admin');
                window.location.href = 'dashboard.html';
            } else {
                errorEl.textContent = 'Invalid credentials. Please try again.';
                errorEl.style.display = 'block';
            }
        });

        if (localStorage.getItem('adminLoggedIn') === 'true') {
            window.location.href = 'dashboard.html';
        }
    }
});

// ============================================================
// DASHBOARD PAGE
// ============================================================

const API_BASE = 'http://localhost:8000/api';

// Check if on dashboard page
if (document.getElementById('page-dashboard')) {
    // Check admin login
    if (localStorage.getItem('adminLoggedIn') !== 'true') {
        window.location.href = 'index.html';
    }

    const adminName = localStorage.getItem('adminName') || 'Administrator';
    document.getElementById('admin-name').textContent = adminName;
    document.getElementById('welcome-name').textContent = adminName;

    document.getElementById('current-date').textContent = new Date().toLocaleDateString('en-US', {
        weekday: 'long',
        year: 'numeric',
        month: 'long',
        day: 'numeric'
    });

    // ============================================================
    // SIDEBAR NAVIGATION
    // ============================================================
    document.querySelectorAll('.nav-link[data-page]').forEach(link => {
        link.addEventListener('click', function(e) {
            e.preventDefault();
            const page = this.dataset.page;
            document.querySelectorAll('.nav-link').forEach(l => l.classList.remove('active'));
            this.classList.add('active');
            document.querySelectorAll('.page').forEach(p => p.classList.remove('active'));
            document.getElementById(`page-${page}`).classList.add('active');
            document.getElementById('page-title').textContent = 
                page.charAt(0).toUpperCase() + page.slice(1).replace('-', ' ');
            loadPageData(page);
        });
    });

    document.getElementById('toggle-sidebar').addEventListener('click', function() {
        document.getElementById('sidebar').classList.toggle('collapsed');
    });

    document.getElementById('admin-logout').addEventListener('click', function(e) {
        e.preventDefault();
        localStorage.removeItem('adminLoggedIn');
        window.location.href = 'index.html';
    });

    // ============================================================
    // LOAD DATA
    // ============================================================
    async function loadPageData(page) {
        switch(page) {
            case 'dashboard': loadDashboard(); break;
            case 'users': loadUsers(); break;
            case 'jobs': loadJobs(); break;
            case 'pending-jobs': loadPendingJobs(); break;
            case 'portfolios': loadPortfolios(); break;
            case 'applications': loadApplications(); break;
        }
    }

    // ============================================================
    // DASHBOARD
    // ============================================================
    async function loadDashboard() {
        try {
            const [usersRes, jobsRes, portfoliosRes, appsRes] = await Promise.all([
                fetch(`${API_BASE}/admin/users/`).catch(() => ({ json: () => [] })),
                fetch(`${API_BASE}/admin/jobs/`).catch(() => ({ json: () => [] })),
                fetch(`${API_BASE}/portfolio/`).catch(() => ({ json: () => [] })),
                fetch(`${API_BASE}/applications/`).catch(() => ({ json: () => [] }))
            ]);

            const users = await usersRes.json().catch(() => []);
            const jobs = await jobsRes.json().catch(() => []);
            const portfolios = await portfoliosRes.json().catch(() => []);
            const applications = await applicationsRes.json().catch(() => []);

            const pendingJobs = jobs.filter(j => j.status === 'pending');
            const activeJobs = jobs.filter(j => j.is_active !== false && j.status !== 'pending');

            document.getElementById('stat-users').textContent = users.length || 0;
            document.getElementById('stat-jobs').textContent = activeJobs.length || 0;
            document.getElementById('stat-pending').textContent = pendingJobs.length || 0;
            document.getElementById('stat-portfolios').textContent = portfolios.length || 0;

            document.getElementById('user-count').textContent = users.length || 0;
            document.getElementById('job-count').textContent = jobs.length || 0;
            document.getElementById('pending-count').textContent = pendingJobs.length || 0;
            document.getElementById('portfolio-count').textContent = portfolios.length || 0;
            document.getElementById('application-count').textContent = applications.length || 0;
            document.getElementById('pending-badge').textContent = `${pendingJobs.length} pending`;

            const activity = document.getElementById('recent-activity');
            let html = '';
            const recentUsers = users.slice(0, 3);
            recentUsers.forEach(u => {
                html += `<p>👤 New user registered: <strong>${u.full_name || u.email}</strong> (${u.user_type || 'artisan'})</p>`;
            });
            pendingJobs.slice(0, 3).forEach(j => {
                html += `<p>📋 New job pending approval: <strong>${j.title}</strong> by ${j.company || 'Unknown'}</p>`;
            });
            if (!html) html = '<p class="text-muted">No recent activity.</p>';
            activity.innerHTML = html;

        } catch(e) {
            console.error('Dashboard error:', e);
        }
    }

    // ============================================================
    // USERS
    // ============================================================
    async function loadUsers() {
        try {
            const res = await fetch(`${API_BASE}/admin/users/`).catch(() => ({ json: () => [] }));
            const users = await res.json().catch(() => []);
            
            const tbody = document.getElementById('users-table-body');
            if (users.length === 0) {
                tbody.innerHTML = '<tr><td colspan="6" class="text-center">No users found.</td></tr>';
                return;
            }

            tbody.innerHTML = users.map(u => {
                const isActive = u.is_active !== false;
                return `
                    <tr>
                        <td><strong>${u.full_name || u.name || 'N/A'}</strong></td>
                        <td>${u.email || 'N/A'}</td>
                        <td><span class="badge ${u.user_type === 'employer' ? 'badge-employer' : 'badge-artisan'}">${u.user_type || 'artisan'}</span></td>
                        <td>${u.created_at ? new Date(u.created_at).toLocaleDateString() : 'N/A'}</td>
                        <td><span class="badge ${isActive ? 'badge-active' : 'badge-suspended'}">${isActive ? '✅ Active' : '⛔ Suspended'}</span></td>
                        <td>
                            <div class="action-group">
                                ${isActive 
                                    ? `<button class="btn-suspend" onclick="toggleUser('${u.id}', true)" title="Suspend User"><i class="fas fa-pause"></i> Suspend</button>`
                                    : `<button class="btn-activate" onclick="toggleUser('${u.id}', false)" title="Activate User"><i class="fas fa-play"></i> Activate</button>`
                                }
                                <button class="btn-delete" onclick="deleteUser('${u.id}')" title="Delete User"><i class="fas fa-trash"></i> Delete</button>
                            </div>
                        </td>
                    </tr>
                `;
            }).join('');
        } catch(e) {
            console.error('Users error:', e);
        }
    }

    // ============================================================
    // JOBS
    // ============================================================
    async function loadJobs() {
        try {
            const res = await fetch(`${API_BASE}/admin/jobs/`).catch(() => ({ json: () => [] }));
            const jobs = await res.json().catch(() => []);
            
            const tbody = document.getElementById('jobs-table-body');
            if (jobs.length === 0) {
                tbody.innerHTML = '<tr><td colspan="6" class="text-center">No jobs found.</td></tr>';
                return;
            }

            tbody.innerHTML = jobs.map(j => {
                const isActive = j.is_active !== false;
                return `
                    <tr>
                        <td><strong>${j.title || 'N/A'}</strong></td>
                        <td>${j.company || 'N/A'}</td>
                        <td>${j.location || 'N/A'}</td>
                        <td><span class="badge ${isActive ? 'badge-active' : 'badge-inactive'}">${isActive ? '✅ Active' : '⛔ Inactive'}</span></td>
                        <td>${j.created_at ? new Date(j.created_at).toLocaleDateString() : 'N/A'}</td>
                        <td>
                            <div class="action-group">
                                <button class="btn-toggle" onclick="toggleJob(${j.id}, ${isActive})" title="${isActive ? 'Hide Job' : 'Show Job'}">
                                    <i class="fas ${isActive ? 'fa-eye-slash' : 'fa-eye'}"></i> ${isActive ? 'Hide' : 'Show'}
                                </button>
                                <button class="btn-delete" onclick="deleteJob(${j.id})" title="Delete Job">
                                    <i class="fas fa-trash"></i> Delete
                                </button>
                            </div>
                        </td>
                    </tr>
                `;
            }).join('');
        } catch(e) {
            console.error('Jobs error:', e);
        }
    }

    // ============================================================
    // PENDING JOBS
    // ============================================================
    async function loadPendingJobs() {
        try {
            const res = await fetch(`${API_BASE}/admin/jobs/pending/`).catch(() => ({ json: () => [] }));
            const jobs = await res.json().catch(() => []);
            
            const tbody = document.getElementById('pending-jobs-table-body');
            if (jobs.length === 0) {
                tbody.innerHTML = '<tr><td colspan="5" class="text-center">✅ No pending jobs. All jobs are approved.</td></tr>';
                document.getElementById('pending-badge').textContent = '0 pending';
                return;
            }

            document.getElementById('pending-badge').textContent = `${jobs.length} pending`;

            tbody.innerHTML = jobs.map(j => `
                <tr>
                    <td><strong>${j.title || 'N/A'}</strong></td>
                    <td>${j.company || 'N/A'}</td>
                    <td>${j.employer_name || j.posted_by || 'Unknown'}</td>
                    <td>${j.created_at ? new Date(j.created_at).toLocaleDateString() : 'N/A'}</td>
                    <td>
                        <div class="action-group">
                            <button class="btn-approve" onclick="approveJob(${j.id})" title="Approve Job">
                                <i class="fas fa-check-circle"></i> Approve
                            </button>
                            <button class="btn-reject" onclick="rejectJob(${j.id})" title="Reject Job">
                                <i class="fas fa-times-circle"></i> Reject
                            </button>
                            <button class="btn-delete" onclick="deleteJob(${j.id})" title="Delete Job">
                                <i class="fas fa-trash"></i> Delete
                            </button>
                        </div>
                    </td>
                </tr>
            `).join('');
        } catch(e) {
            console.error('Pending jobs error:', e);
        }
    }

    // ============================================================
    // PORTFOLIOS
    // ============================================================
    async function loadPortfolios() {
        try {
            const res = await fetch(`${API_BASE}/portfolio/`).catch(() => ({ json: () => [] }));
            const portfolios = await res.json().catch(() => []);
            
            const tbody = document.getElementById('portfolios-table-body');
            if (portfolios.length === 0) {
                tbody.innerHTML = '<tr><td colspan="5" class="text-center">No portfolios found.</td></tr>';
                return;
            }

            tbody.innerHTML = portfolios.map(p => `
                <tr>
                    <td><strong>${p.title || 'N/A'}</strong></td>
                    <td>${p.artisan_name || p.artisan || 'N/A'}</td>
                    <td><span class="badge ${p.is_verified ? 'badge-verified' : 'badge-pending'}">${p.is_verified ? '✅ Verified' : '⏳ Pending'}</span></td>
                    <td>${p.created_at ? new Date(p.created_at).toLocaleDateString() : 'N/A'}</td>
                    <td>
                        <div class="action-group">
                            ${!p.is_verified 
                                ? `<button class="btn-verify" onclick="verifyPortfolio(${p.id})" title="Verify Portfolio"><i class="fas fa-check-circle"></i> Verify</button>`
                                : `<span style="color:#10b981; font-size:12px; font-weight:600;">✅ Verified</span>`
                            }
                            <button class="btn-delete" onclick="deletePortfolio(${p.id})" title="Delete Portfolio"><i class="fas fa-trash"></i> Delete</button>
                        </div>
                    </td>
                </tr>
            `).join('');
        } catch(e) {
            console.error('Portfolios error:', e);
        }
    }

    // ============================================================
    // APPLICATIONS
    // ============================================================
    async function loadApplications() {
        try {
            const res = await fetch(`${API_BASE}/admin/applications/`).catch(() => ({ json: () => [] }));
            const apps = await res.json().catch(() => []);
            
            const tbody = document.getElementById('applications-table-body');
            if (apps.length === 0) {
                tbody.innerHTML = '<tr><td colspan="5" class="text-center">No applications found.</td></tr>';
                return;
            }

            tbody.innerHTML = apps.map(a => {
                const status = a.status || 'pending';
                const statusMap = {
                    'applied': 'badge-applied',
                    'pending': 'badge-pending',
                    'under_review': 'badge-under_review',
                    'accepted': 'badge-accepted',
                    'rejected': 'badge-rejected'
                };
                const statusLabel = status.charAt(0).toUpperCase() + status.slice(1).replace('_', ' ');
                return `
                    <tr>
                        <td><strong>${a.artisan_name || 'N/A'}</strong></td>
                        <td>${a.job_title || 'N/A'}</td>
                        <td><span class="badge ${statusMap[status] || 'badge-pending'}">${statusLabel}</span></td>
                        <td>${a.applied_at ? new Date(a.applied_at).toLocaleDateString() : 'N/A'}</td>
                        <td>
                            <div class="action-group">
                                ${status !== 'accepted' 
                                    ? `<button class="btn-accept" onclick="updateApplication(${a.id}, 'accepted')" title="Accept Application"><i class="fas fa-check"></i> Accept</button>`
                                    : `<span style="color:#10b981; font-size:12px; font-weight:600;">✅ Accepted</span>`
                                }
                                ${status !== 'rejected' && status !== 'accepted'
                                    ? `<button class="btn-reject" onclick="updateApplication(${a.id}, 'rejected')" title="Reject Application"><i class="fas fa-times"></i> Reject</button>`
                                    : status === 'rejected' ? `<span style="color:#ef4444; font-size:12px; font-weight:600;">❌ Rejected</span>` : ''
                                }
                                <button class="btn-delete" onclick="deleteApplication(${a.id})" title="Delete Application"><i class="fas fa-trash"></i> Delete</button>
                            </div>
                        </td>
                    </tr>
                `;
            }).join('');
        } catch(e) {
            console.error('Applications error:', e);
        }
    }

    // ============================================================
    // ADMIN ACTIONS
    // ============================================================

    // --- USERS ---
    window.toggleUser = async function(id, active) {
        try {
            await fetch(`${API_BASE}/admin/users/${id}/`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ is_active: !active })
            });
            loadUsers();
            loadDashboard();
            alert(`✅ User ${!active ? 'activated' : 'suspended'} successfully!`);
        } catch(e) { alert('Error toggling user'); }
    }

    window.deleteUser = async function(id) {
        if (!confirm('⚠️ Delete this user? All their data will be permanently removed.')) return;
        try {
            await fetch(`${API_BASE}/admin/users/${id}/`, { method: 'DELETE' });
            loadUsers();
            loadDashboard();
            alert('✅ User deleted successfully.');
        } catch(e) { alert('Error deleting user'); }
    }

    // --- JOBS ---
    window.toggleJob = async function(id, active) {
        try {
            await fetch(`${API_BASE}/admin/jobs/${id}/`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ is_active: !active })
            });
            loadJobs();
            loadDashboard();
            alert(`✅ Job ${!active ? 'shown' : 'hidden'} successfully!`);
        } catch(e) { alert('Error toggling job'); }
    }

    window.deleteJob = async function(id) {
        if (!confirm('⚠️ Delete this job? This cannot be undone.')) return;
        try {
            await fetch(`${API_BASE}/admin/jobs/${id}/`, { method: 'DELETE' });
            loadJobs();
            loadPendingJobs();
            loadDashboard();
            alert('✅ Job deleted successfully.');
        } catch(e) { alert('Error deleting job'); }
    }

    // --- PENDING JOBS ---
    window.approveJob = async function(id) {
        try {
            await fetch(`${API_BASE}/admin/jobs/${id}/approve/`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
            });
            loadPendingJobs();
            loadJobs();
            loadDashboard();
            alert('✅ Job approved and published!');
        } catch(e) { alert('Error approving job'); }
    }

    window.rejectJob = async function(id) {
        if (!confirm('⚠️ Reject this job? The employer will be notified.')) return;
        try {
            await fetch(`${API_BASE}/admin/jobs/${id}/`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ status: 'rejected', is_active: false })
            });
            loadPendingJobs();
            loadJobs();
            loadDashboard();
            alert('✅ Job rejected.');
        } catch(e) { alert('Error rejecting job'); }
    }

    // --- PORTFOLIOS ---
    window.verifyPortfolio = async function(id) {
        try {
            await fetch(`${API_BASE}/portfolio/${id}/`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ is_verified: true, verification_status: 'verified' })
            });
            loadPortfolios();
            loadDashboard();
            alert('✅ Portfolio verified!');
        } catch(e) { alert('Error verifying portfolio'); }
    }

    window.deletePortfolio = async function(id) {
        if (!confirm('⚠️ Delete this portfolio?')) return;
        try {
            await fetch(`${API_BASE}/portfolio/${id}/`, { method: 'DELETE' });
            loadPortfolios();
            loadDashboard();
            alert('✅ Portfolio deleted.');
        } catch(e) { alert('Error deleting portfolio'); }
    }

    // --- APPLICATIONS ---
    window.updateApplication = async function(id, status) {
        try {
            await fetch(`${API_BASE}/admin/applications/${id}/`, {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ status })
            });
            loadApplications();
            loadDashboard();
            alert(`✅ Application ${status}!`);
        } catch(e) { alert('Error updating application'); }
    }

    window.deleteApplication = async function(id) {
        if (!confirm('⚠️ Delete this application?')) return;
        try {
            await fetch(`${API_BASE}/admin/applications/${id}/`, { method: 'DELETE' });
            loadApplications();
            loadDashboard();
            alert('✅ Application deleted.');
        } catch(e) { alert('Error deleting application'); }
    }

    // ============================================================
    // SEARCH
    // ============================================================
    document.getElementById('user-search')?.addEventListener('input', function() {
        const search = this.value.toLowerCase();
        document.querySelectorAll('#users-table-body tr').forEach(row => {
            row.style.display = row.textContent.toLowerCase().includes(search) ? '' : 'none';
        });
    });

    document.getElementById('job-search')?.addEventListener('input', function() {
        const search = this.value.toLowerCase();
        document.querySelectorAll('#jobs-table-body tr').forEach(row => {
            row.style.display = row.textContent.toLowerCase().includes(search) ? '' : 'none';
        });
    });

    // ============================================================
    // INIT
    // ============================================================
    console.log('[Admin] Dashboard initialized');
    loadDashboard();
    
    // Auto-refresh every 30 seconds
    window.setInterval(loadDashboard, 30000);
}
// web/js/jobs.js
// ============================================================
// JOBS - Listing, Search, Posting
// ============================================================

async function loadJobs() {
    try {
        const jobs = await apiJson(`${API_BASE}/jobs/`);
        const container = document.getElementById('job-list');
        if (!container) return;
        
        if (!jobs || jobs.length === 0) {
            container.innerHTML = `
                <div class="empty-state">
                    <i class="fas fa-briefcase" style="font-size: 40px; color: #d1d5db;"></i>
                    <p style="margin-top: 12px;">No jobs found. Check back later!</p>
                </div>
            `;
            return;
        }
        
        container.innerHTML = jobs.map(job => `
            <div class="job-card">
                <div>
                    <h4>${escapeHtml(job.title || 'Untitled Job')}</h4>
                    <p><i class="fas fa-building"></i> ${escapeHtml(job.company || 'Company not listed')}</p>
                    <p><i class="fas fa-map-marker-alt"></i> ${escapeHtml(job.location || 'Location not specified')}</p>
                </div>
                <div>
                    ${job.match_score ? `<span class="match-badge">Match: ${job.match_score}%</span>` : ''}
                    <button onclick="viewJob(${job.id})" class="btn-secondary" style="margin-top:8px; width:100%;">View Details</button>
                </div>
            </div>
        `).join('');
        console.log('[Jobs] Loaded', jobs.length, 'jobs');
    } catch (error) {
        console.error('[Jobs] Load failed', error);
        document.getElementById('job-list').innerHTML = `
            <div class="empty-state">
                <i class="fas fa-exclamation-triangle" style="font-size: 40px; color: #ef4444;"></i>
                <p style="margin-top: 12px;">Error loading jobs. Please try again.</p>
            </div>
        `;
    }
}

async function searchJobs() {
    const query = document.getElementById('job-search')?.value?.toLowerCase()?.trim() || '';
    
    if (!query) {
        loadJobs();
        return;
    }
    
    try {
        const jobs = await apiJson(`${API_BASE}/jobs/`);
        const filtered = jobs.filter(job =>
            job.title?.toLowerCase().includes(query) ||
            job.location?.toLowerCase().includes(query) ||
            job.company?.toLowerCase().includes(query)
        );
        
        const container = document.getElementById('job-list');
        if (!container) return;
        
        if (!filtered || filtered.length === 0) {
            container.innerHTML = `
                <div class="empty-state">
                    <i class="fas fa-search" style="font-size: 40px; color: #d1d5db;"></i>
                    <p style="margin-top: 12px;">No jobs found matching "<strong>${escapeHtml(query)}</strong>"</p>
                    <p style="color: #9ca3af; font-size: 14px;">Try a different keyword or location.</p>
                </div>
            `;
            return;
        }
        
        container.innerHTML = filtered.map(job => `
            <div class="job-card">
                <div>
                    <h4>${escapeHtml(job.title || 'Untitled Job')}</h4>
                    <p><i class="fas fa-building"></i> ${escapeHtml(job.company || 'Company not listed')}</p>
                    <p><i class="fas fa-map-marker-alt"></i> ${escapeHtml(job.location || 'Location not specified')}</p>
                </div>
                <div>
                    ${job.match_score ? `<span class="match-badge">Match: ${job.match_score}%</span>` : ''}
                    <button onclick="viewJob(${job.id})" class="btn-secondary" style="margin-top:8px; width:100%;">View Details</button>
                </div>
            </div>
        `).join('');
        
        console.log('[Jobs] Search results:', filtered.length);
    } catch (error) {
        console.error('[Jobs] Search failed', error);
    }
}

function viewJob(jobId) {
    alert(`Viewing job #${jobId} (details page would open here)`);
}

async function applyToJob(jobId) {
    if (!isArtisan()) {
        alert('Only artisans can apply for jobs.');
        return;
    }
    
    try {
        const result = await apiJson(`${API_BASE}/apply/`, {
            method: 'POST',
            body: JSON.stringify({ 
                job: jobId, 
                artisan: currentUserData?.user_id 
            })
        });
        alert(result.message || '✅ Application submitted successfully!');
        console.log('[Jobs] Applied to job', jobId);
    } catch (error) {
        console.error('[Jobs] Apply failed', error);
        alert('❌ Failed to apply: ' + error.message);
    }
}

async function postJob() {
    if (!isEmployer()) {
        alert('Only employers can post jobs.');
        return;
    }
    
    const form = document.getElementById('post-job-form');
    const messageBox = document.getElementById('job-form-message');
    
    try {
        const payload = {
            title: document.getElementById('job-title').value.trim(),
            description: document.getElementById('job-description').value.trim(),
            location: document.getElementById('job-location').value.trim(),
            company: document.getElementById('job-company').value.trim(),
            skills_required: document.getElementById('job-skills').value
                .split(',')
                .map(s => s.trim())
                .filter(Boolean),
            employer: currentUserData?.user_id || null
        };
        
        const result = await apiJson(`${API_BASE}/jobs/create/`, {
            method: 'POST',
            body: JSON.stringify(payload)
        });
        
        if (messageBox) {
            messageBox.textContent = result.message || '✅ Job posted successfully! Pending admin approval.';
            messageBox.className = 'form-message success';
        }
        
        form.reset();
        console.log('[Jobs] Job posted:', result);
        await loadJobs();
        
    } catch (error) {
        console.error('[Jobs] Post failed', error);
        if (messageBox) {
            messageBox.textContent = '❌ ' + (error.message || 'Failed to post job.');
            messageBox.className = 'form-message error';
        }
    }
}

// ============================================================
// GLOBAL EXPORTS
// ============================================================

window.loadJobs = loadJobs;
window.searchJobs = searchJobs;
window.viewJob = viewJob;
window.applyToJob = applyToJob;
window.postJob = postJob;
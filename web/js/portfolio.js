// web/js/portfolio.js
// ============================================================
// PORTFOLIO - Artisan Only
// ============================================================

let selectedPortfolioFile = null;

async function loadPortfolio() {
    if (!isArtisan()) {
        console.warn('[Portfolio] Artisan only');
        return;
    }
    
    const container = document.getElementById('portfolio-grid');
    if (!container) return;
    
    const userId = currentUserData?.user_id || currentUserData?.id;
    if (!userId) {
        container.innerHTML = '<p>Please log in again to view your portfolio.</p>';
        return;
    }
    
    try {
        const portfolios = await apiJson(`${API_BASE}/portfolio/?artisan=${userId}`);
        displayPortfolio(portfolios);
    } catch (error) {
        console.error('[Portfolio] Load failed', error);
        container.innerHTML = '<p>Error loading portfolio.</p>';
    }
}

function displayPortfolio(items) {
    const container = document.getElementById('portfolio-grid');
    if (!container) return;
    
    if (!items || items.length === 0) {
        container.innerHTML = `
            <div class="empty-state" style="grid-column: 1 / -1; text-align: center; padding: 40px;">
                <i class="fas fa-images" style="font-size: 48px; color: #d1d5db;"></i>
                <p style="margin-top: 12px; color: #6b7280;">No portfolio items yet.</p>
                <p style="color: #9ca3af; font-size: 14px;">Click "Add Portfolio" to upload your first work.</p>
            </div>
        `;
        return;
    }
    
    container.innerHTML = items.map(item => {
        const isVideo = /\.(mp4|webm|mov)(\?|$)/i.test(item.image_url || '');
        const media = isVideo 
            ? `<video controls src="${escapeHtml(item.image_url)}"></video>`
            : `<img src="${escapeHtml(item.image_url)}" alt="${escapeHtml(item.title)}">`;
        
        return `
            <div class="portfolio-item">
                ${media}
                <h4>${escapeHtml(item.title || 'Untitled work')}</h4>
                <span class="${item.is_verified ? 'verified' : 'unverified'}">
                    ${item.is_verified ? '✅ Verified' : '⏳ Pending Verification'}
                </span>
            </div>
        `;
    }).join('');
}

function showPortfolioUpload() {
    if (!isArtisan()) {
        alert('Only artisans can upload portfolios.');
        return;
    }
    
    const form = document.getElementById('portfolio-upload');
    if (form) {
        form.hidden = false;
        clearPortfolioSelection();
        console.log('[Portfolio] Upload form opened');
    }
}

function hidePortfolioUpload() {
    const form = document.getElementById('portfolio-upload');
    if (form) {
        form.hidden = true;
        clearPortfolioSelection();
    }
}

function clearPortfolioSelection() {
    selectedPortfolioFile = null;
    document.getElementById('portfolio-file').value = '';
    document.getElementById('portfolio-file-name').textContent = '';
    document.getElementById('portfolio-preview').innerHTML = '';
}

function previewPortfolioFile(file) {
    const nameDisplay = document.getElementById('portfolio-file-name');
    const preview = document.getElementById('portfolio-preview');
    
    if (!file) {
        console.log('[Portfolio] File picker closed without selection');
        return;
    }
    
    const validTypes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp', 'video/mp4', 'video/webm', 'video/quicktime'];
    if (!validTypes.includes(file.type)) {
        alert('Please select a JPEG, PNG, GIF, WEBP, or MP4 file.');
        clearPortfolioSelection();
        return;
    }
    
    if (file.size > 50 * 1024 * 1024) {
        alert('File is too large. Maximum size is 50MB.');
        clearPortfolioSelection();
        return;
    }
    
    selectedPortfolioFile = file;
    
    const fileSize = (file.size / 1024).toFixed(0);
    nameDisplay.textContent = `📎 ${file.name} (${fileSize} KB)`;
    
    const url = URL.createObjectURL(file);
    if (file.type.startsWith('video/')) {
        preview.innerHTML = `<video controls src="${url}" style="max-height: 250px; width: 100%; border-radius: 8px;"></video>`;
    } else {
        preview.innerHTML = `<img src="${url}" alt="Selected portfolio preview" style="max-height: 250px; width: 100%; object-fit: contain; border-radius: 8px;">`;
    }
    
    console.log('[Portfolio] Selected file:', file.name, file.type);
}

async function uploadFileToStorage(file) {
    const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, '_');
    const path = `portfolio/${currentUserData?.user_id || currentUser?.uid || 'anonymous'}/${Date.now()}_${safeName}`;
    console.log('[Portfolio] Uploading to Firebase Storage:', path);
    
    const snapshot = await firebase.storage().ref().child(path).put(file);
    const url = await snapshot.ref.getDownloadURL();
    console.log('[Portfolio] Upload complete:', url);
    return url;
}

async function uploadPortfolio(event) {
    event.preventDefault();
    
    if (!isArtisan()) {
        alert('Only artisans can upload portfolios.');
        return;
    }
    
    const title = document.getElementById('portfolio-title').value.trim();
    if (!title) {
        alert('Please enter a title for your portfolio item.');
        document.getElementById('portfolio-title').focus();
        return;
    }
    
    if (!selectedPortfolioFile) {
        alert('Please select an image or video file.');
        return;
    }
    
    const button = document.getElementById('portfolio-upload-btn');
    const originalText = button.textContent;
    button.disabled = true;
    button.textContent = '⏳ Uploading...';
    
    try {
        const mediaUrl = await uploadFileToStorage(selectedPortfolioFile);
        
        const result = await apiJson(`${API_BASE}/portfolio/upload/`, {
            method: 'POST',
            body: JSON.stringify({
                artisan_id: currentUserData?.user_id,
                title: title,
                image_url: mediaUrl,
                proof_url: mediaUrl
            })
        });
        
        console.log('[Portfolio] Upload complete:', result);
        alert('✅ Portfolio uploaded successfully!');
        
        document.getElementById('portfolio-title').value = '';
        hidePortfolioUpload();
        await loadPortfolio();
        
    } catch (error) {
        console.error('[Portfolio] Upload failed:', error);
        alert(`❌ Upload failed: ${error.message}`);
    } finally {
        button.disabled = false;
        button.textContent = originalText;
    }
}

// ============================================================
// EVENT LISTENERS
// ============================================================

document.addEventListener('DOMContentLoaded', function() {
    const addBtn = document.getElementById('add-portfolio-btn');
    if (addBtn) {
        addBtn.addEventListener('click', showPortfolioUpload);
    }
    
    const cancelBtn = document.getElementById('cancel-portfolio-btn');
    if (cancelBtn) {
        cancelBtn.addEventListener('click', hidePortfolioUpload);
    }
    
    const fileInput = document.getElementById('portfolio-file');
    if (fileInput) {
        fileInput.addEventListener('change', function(e) {
            previewPortfolioFile(e.target.files[0]);
        });
    }
    
    const uploadForm = document.getElementById('portfolio-upload');
    if (uploadForm) {
        uploadForm.addEventListener('submit', uploadPortfolio);
    }
});

// ============================================================
// GLOBAL EXPORTS
// ============================================================

window.loadPortfolio = loadPortfolio;
window.showPortfolioUpload = showPortfolioUpload;
window.hidePortfolioUpload = hidePortfolioUpload;
window.uploadPortfolio = uploadPortfolio;
// web/js/auth.js
// Django email/password authentication. Firebase is used only for Google login.

let currentUser = null;
let currentUserData = null;

function normalizeRole(role) {
    return String(role || 'artisan').toLowerCase() === 'employer' ? 'employer' : 'artisan';
}

function getPreferredRole() {
    return normalizeRole(localStorage.getItem('preferredRole'));
}

function setPreferredRole(role) {
    localStorage.setItem('preferredRole', normalizeRole(role));
}

function getStoredProfile() {
    try { return JSON.parse(localStorage.getItem('userData') || '{}'); } 
    catch { return {}; }
}

function getUserRole() {
    return normalizeRole(currentUserData?.user_type || currentUserData?.role || getStoredProfile().user_type);
}

function isArtisan() {
    return getUserRole() === 'artisan';
}

function isEmployer() {
    return getUserRole() === 'employer';
}

async function apiJson(url, options = {}) {
    const requestOptions = {
        ...options,
        headers: { 'Content-Type': 'application/json', ...(options.headers || {}) }
    };
    
    console.groupCollapsed(`[API] ${requestOptions.method || 'GET'} ${url}`);
    console.log('[API] Request URL:', url);
    console.log('[API] Request body:', requestOptions.body || '(none)');
    
    try {
        const response = await fetch(url, requestOptions);
        const text = await response.text();
        let data = {};
        try { data = text ? JSON.parse(text) : {}; } 
        catch { data = { message: text }; }
        
        console.log('[API] Response:', { status: response.status, statusText: response.statusText, body: data });
        
        if (!response.ok) {
            throw new Error(data.message || data.error || `Request failed (${response.status})`);
        }
        return data;
    } catch (error) {
        console.error('[API] Request failed:', { url, method: requestOptions.method || 'GET', error, message: error.message });
        if (error instanceof TypeError && error.message === 'Failed to fetch') {
            throw new Error('Cannot connect to server. Please make sure Django is running.');
        }
        throw error;
    } finally {
        console.groupEnd();
    }
}

async function testBackendConnection() {
    const url = `${API_BASE}/test/`;
    console.log('[Auth] Testing Django backend connection:', url);
    try {
        const response = await fetch(url, { method: 'GET', mode: 'cors', cache: 'no-store' });
        return response.ok;
    } catch (error) {
        console.error('[Auth] Backend connection test failed:', error);
        return false;
    }
}

function showError(id, message) {
    const el = document.getElementById(id);
    if (el) {
        el.textContent = message;
        el.style.display = 'block';
    }
}

function showSuccess(id, message) {
    const el = document.getElementById(id);
    if (el) {
        el.textContent = message;
        el.style.display = 'block';
    }
}

function resetMessage(id) {
    const el = document.getElementById(id);
    if (el) {
        el.textContent = '';
        el.style.display = 'none';
    }
}

function setButtonLoading(buttonId, textId, spinnerId, isLoading, loadingText, idleText) {
    const button = document.getElementById(buttonId);
    const text = document.getElementById(textId);
    const spinner = document.getElementById(spinnerId);
    if (!button || !text || !spinner) return;
    button.disabled = isLoading;
    text.textContent = isLoading ? loadingText : idleText;
    spinner.hidden = !isLoading;
}

function showLoginScreen() {
    document.getElementById('login-screen').hidden = false;
    document.getElementById('signup-screen').hidden = true;
    document.getElementById('forgot-password-screen').hidden = true;
    document.getElementById('reset-confirm-screen').hidden = true;
}

function showSignupScreen(role) {
    setSignupRole(role || getPreferredRole());
    document.getElementById('login-screen').hidden = true;
    document.getElementById('signup-screen').hidden = false;
    document.getElementById('forgot-password-screen').hidden = true;
    document.getElementById('reset-confirm-screen').hidden = true;
}

function showForgotPasswordScreen() {
    document.getElementById('login-screen').hidden = true;
    document.getElementById('signup-screen').hidden = true;
    document.getElementById('forgot-password-screen').hidden = false;
    document.getElementById('reset-confirm-screen').hidden = true;
}

function showResetConfirmScreen() {
    document.getElementById('login-screen').hidden = true;
    document.getElementById('signup-screen').hidden = true;
    document.getElementById('forgot-password-screen').hidden = true;
    document.getElementById('reset-confirm-screen').hidden = false;
}

function setSignupRole(role) {
    const normalized = normalizeRole(role);
    setPreferredRole(normalized);
    document.querySelectorAll('.role-btn').forEach(btn => {
        btn.classList.toggle('active', btn.dataset.role === normalized);
    });
    document.getElementById('company-group').hidden = normalized !== 'employer';
    document.getElementById('signup-company').required = normalized === 'employer';
}

function storeAndOpenApplication(userData) {
    currentUserData = { ...userData, user_type: normalizeRole(userData.user_type) };
    localStorage.setItem('userData', JSON.stringify(currentUserData));
    console.log('[Auth] Authenticated user:', { email: currentUserData.email, userId: currentUserData.user_id, role: currentUserData.user_type });
    window.openApplication();
}

async function loginWithEmail(email, password) {
    return apiJson(`${API_BASE}/auth/login/`, {
        method: 'POST',
        body: JSON.stringify({ email, password })
    });
}

async function signUpWithEmail(payload) {
    return apiJson(`${API_BASE}/auth/register/`, {
        method: 'POST',
        body: JSON.stringify(payload)
    });
}

async function loginWithGoogle() {
    if (!await testBackendConnection()) {
        throw new Error('Cannot connect to server. Please make sure Django is running.');
    }
    console.log('[Auth] Google login requested through Firebase');
    const credential = await firebase.auth().signInWithPopup(new firebase.auth.GoogleAuthProvider());
    const user = credential.user;
    console.log('[Auth] Google login succeeded; syncing user with Django:', user.email);
    
    const backendUser = await apiJson(`${API_BASE}/firebase-login/`, {
        method: 'POST',
        body: JSON.stringify({
            uid: user.uid,
            email: user.email,
            full_name: user.displayName || '',
            user_type: getPreferredRole()
        })
    });
    
    if (backendUser.is_new) {
        console.log('[Auth] Creating the required Django profile for new Google user');
        const profile = await apiJson(`${API_BASE}/register-profile/`, {
            method: 'POST',
            body: JSON.stringify({
                uid: user.uid,
                full_name: user.displayName || user.email,
                phone: '',
                user_type: backendUser.user_type,
                company_name: ''
            })
        });
        backendUser.user_id = profile.user_id;
        backendUser.user_type = profile.user_type;
        backendUser.full_name = user.displayName || user.email;
    }
    return { user: backendUser, firebaseUser: user };
}

async function logoutUser() {
    console.log('[Auth] Logging out');
    if (currentUser) {
        try { await firebase.auth().signOut(); } 
        catch (error) { console.warn('[Auth] Could not sign out Firebase', error); }
    }
    localStorage.removeItem('userData');
    currentUser = null;
    currentUserData = null;
    document.getElementById('app-container').hidden = true;
    document.getElementById('auth-container').hidden = false;
    showLoginScreen();
}

// Password Reset
async function requestPasswordReset(email) {
    return apiJson(`${API_BASE}/auth/password-reset/`, {
        method: 'POST',
        body: JSON.stringify({ email })
    });
}

async function confirmPasswordReset(token, newPassword) {
    return apiJson(`${API_BASE}/auth/password-reset-confirm/`, {
        method: 'POST',
        body: JSON.stringify({ token, new_password: newPassword })
    });
}

// ============================================================
// EVENT LISTENERS
// ============================================================

document.addEventListener('DOMContentLoaded', () => {
    const savedUser = getStoredProfile();
    if (savedUser?.user_id) {
        console.log('[Auth] Restoring locally stored Django session');
        storeAndOpenApplication(savedUser);
    }

    // Auth navigation
    document.getElementById('show-signup').addEventListener('click', e => {
        e.preventDefault();
        showSignupScreen();
    });
    
    document.getElementById('show-login').addEventListener('click', e => {
        e.preventDefault();
        showLoginScreen();
    });
    
    document.querySelectorAll('.role-btn').forEach(btn => {
        btn.addEventListener('click', () => setSignupRole(btn.dataset.role));
    });
    
    document.getElementById('logout-btn').addEventListener('click', logoutUser);

    // Forgot password
    document.getElementById('show-forgot-password').addEventListener('click', e => {
        e.preventDefault();
        showForgotPasswordScreen();
    });
    
    document.getElementById('show-login-from-reset').addEventListener('click', e => {
        e.preventDefault();
        showLoginScreen();
    });
    
    document.getElementById('show-login-from-confirm').addEventListener('click', e => {
        e.preventDefault();
        showLoginScreen();
    });

    // Login form
    document.getElementById('login-form').addEventListener('submit', async event => {
        event.preventDefault();
        resetMessage('login-error');
        setButtonLoading('login-btn', 'login-btn-text', 'login-spinner', true, 'Logging in...', 'Login');
        try {
            const userData = await loginWithEmail(
                document.getElementById('login-email').value.trim(),
                document.getElementById('login-password').value
            );
            console.log('[Auth] Django email login successful:', userData);
            storeAndOpenApplication(userData);
        } catch (error) {
            console.error('[Auth] Django email login failed:', error);
            showError('login-error', error.message || 'Login failed.');
        } finally {
            setButtonLoading('login-btn', 'login-btn-text', 'login-spinner', false, 'Logging in...', 'Login');
        }
    });

    // Signup form
    document.getElementById('signup-form').addEventListener('submit', async event => {
        event.preventDefault();
        resetMessage('signup-error');
        const role = normalizeRole(document.querySelector('.role-btn.active').dataset.role);
        const email = document.getElementById('signup-email').value.trim();
        const phone = document.getElementById('signup-phone').value.trim();
        
        setButtonLoading('signup-submit-btn', 'signup-btn-text', 'signup-spinner', true, 'Creating account...', 'Sign Up');
        try {
            const userData = await signUpWithEmail({
                full_name: document.getElementById('signup-name').value.trim(),
                email: email,
                password: document.getElementById('signup-password').value,
                phone: phone,
                user_type: role,
                company_name: document.getElementById('signup-company').value.trim()
            });
            console.log('[Auth] Django email signup successful:', userData);
            document.getElementById('login-email').value = email;
            document.getElementById('login-password').value = '';
            document.getElementById('signup-form').reset();
            showLoginScreen();
            showSuccess('login-error', '✅ Account created successfully. Please log in.');
        } catch (error) {
            console.error('[Auth] Django email signup failed:', error);
            showError('signup-error', error.message || 'Signup failed.');
        } finally {
            setButtonLoading('signup-submit-btn', 'signup-btn-text', 'signup-spinner', false, 'Creating account...', 'Sign Up');
        }
    });

    // Google login
    document.getElementById('google-login-btn').addEventListener('click', async () => {
        resetMessage('login-error');
        try {
            const result = await loginWithGoogle();
            storeAndOpenApplication(result.user);
        } catch (error) {
            console.error('[Auth] Google login failed:', error);
            showError('login-error', error.message || 'Google login failed.');
        }
    });

    // Forgot password form
    document.getElementById('forgot-password-form').addEventListener('submit', async event => {
        event.preventDefault();
        resetMessage('reset-error');
        document.getElementById('reset-success').style.display = 'none';
        
        setButtonLoading('reset-btn', 'reset-btn-text', 'reset-spinner', true, 'Sending...', 'Send Reset Link');
        try {
            const data = await requestPasswordReset(document.getElementById('reset-email').value.trim());
            const successEl = document.getElementById('reset-success');
            successEl.textContent = data.message || 'Password reset link sent to your email.';
            successEl.style.display = 'block';
            document.getElementById('reset-email').value = '';
            console.log('[Auth] Password reset sent:', data);
        } catch (error) {
            console.error('[Auth] Password reset request failed:', error);
            showError('reset-error', error.message || 'Could not send reset link.');
        } finally {
            setButtonLoading('reset-btn', 'reset-btn-text', 'reset-spinner', false, 'Sending...', 'Send Reset Link');
        }
    });

    // Reset confirm form
    document.getElementById('reset-confirm-form').addEventListener('submit', async event => {
        event.preventDefault();
        resetMessage('reset-confirm-error');
        document.getElementById('reset-confirm-success').style.display = 'none';
        
        const newPassword = document.getElementById('reset-new-password').value;
        const confirmPassword = document.getElementById('reset-confirm-password').value;
        
        if (newPassword !== confirmPassword) {
            showError('reset-confirm-error', 'Passwords do not match.');
            return;
        }
        if (newPassword.length < 6) {
            showError('reset-confirm-error', 'Password must be at least 6 characters.');
            return;
        }
        
        const urlParams = new URLSearchParams(window.location.search);
        const token = urlParams.get('token');
        if (!token) {
            showError('reset-confirm-error', 'Invalid reset token. Please request a new link.');
            return;
        }
        
        setButtonLoading('reset-confirm-btn', 'reset-confirm-btn-text', 'reset-confirm-spinner', true, 'Resetting...', 'Reset Password');
        try {
            const data = await confirmPasswordReset(token, newPassword);
            const successEl = document.getElementById('reset-confirm-success');
            successEl.textContent = data.message || 'Password reset successful! Redirecting to login...';
            successEl.style.display = 'block';
            document.getElementById('reset-new-password').value = '';
            document.getElementById('reset-confirm-password').value = '';
            console.log('[Auth] Password reset confirmed:', data);
            setTimeout(() => {
                showLoginScreen();
                window.history.pushState({}, '', '/');
            }, 3000);
        } catch (error) {
            console.error('[Auth] Password reset confirm failed:', error);
            showError('reset-confirm-error', error.message || 'Could not reset password.');
        } finally {
            setButtonLoading('reset-confirm-btn', 'reset-confirm-btn-text', 'reset-confirm-spinner', false, 'Resetting...', 'Reset Password');
        }
    });
});

// ============================================================
// EXPOSE GLOBALS
// ============================================================

window.getUserRole = getUserRole;
window.isArtisan = isArtisan;
window.isEmployer = isEmployer;
window.logoutUser = logoutUser;
window.showSignupScreen = showSignupScreen;
window.setSignupRole = setSignupRole;
window.apiJson = apiJson;
window.testBackendConnection = testBackendConnection;
window.loginWithEmail = loginWithEmail;
window.signUpWithEmail = signUpWithEmail;
window.loginWithGoogle = loginWithGoogle;
window.requestPasswordReset = requestPasswordReset;
window.confirmPasswordReset = confirmPasswordReset;
window.showForgotPasswordScreen = showForgotPasswordScreen;
window.showResetConfirmScreen = showResetConfirmScreen;
window.showLoginScreen = showLoginScreen;
window.storeAndOpenApplication = storeAndOpenApplication;
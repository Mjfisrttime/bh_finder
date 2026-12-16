# 🚀 Quick Fix Guide - BH FINDER Project

This guide will help you implement the critical security fixes identified in the project check.

---

## ⚡ Priority 1 Fixes (Do These First!)

### 1. Set Up Environment Variables (15 minutes)

**Step 1:** Copy the example file
```bash
cp .env.example .env
```

**Step 2:** Edit `.env` with your actual database credentials:
```env
APP_ENV=local
DB_HOST=localhost
DB_NAME=bh_finder
DB_USER=root
DB_PASS=root
```

**Step 3:** Update `config/database.php`
- Option A: Copy the improved version:
  ```bash
  cp config/database.php config/database.php.backup
  cp config/database.php.improved config/database.php
  ```
- Option B: Manually update your existing `database.php` to use environment variables (see `database.php.improved` for reference)

**Step 4:** Test the connection
- Visit your site - it should work exactly as before
- Check error logs if there are issues

---

### 2. Add Security Headers (5 minutes)

**Already Done!** ✅
- The `.htaccess` file has been created
- It includes security headers, directory protection, and PHP settings

**To activate:**
- Make sure Apache has `mod_headers` enabled (usually enabled by default)
- Restart Apache if needed
- Test by checking response headers in browser DevTools

---

### 3. Fix Error Messages (10 minutes)

**Files to update:**
- `auth/login.php`
- `auth/register.php`
- Any other files showing database errors to users

**Find this pattern:**
```php
$errors[] = "Database error: " . $e->getMessage();
```

**Replace with:**
```php
error_log("Database error: " . $e->getMessage());
$errors[] = "An error occurred. Please try again later.";
```

**Quick find/replace:**
```bash
# Search for all instances
grep -r "Database error:" . --include="*.php"
```

---

### 4. Add CSRF Protection (20 minutes)

**Step 1:** Create `includes/csrf.php`:
```php
<?php
// Generate CSRF token
function generateCSRFToken() {
    if (empty($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf_token'];
}

// Validate CSRF token
function validateCSRFToken($token) {
    return isset($_SESSION['csrf_token']) && 
           hash_equals($_SESSION['csrf_token'], $token);
}
?>
```

**Step 2:** Add to all forms:
```php
<?php require_once 'includes/csrf.php'; ?>
<input type="hidden" name="csrf_token" value="<?php echo generateCSRFToken(); ?>">
```

**Step 3:** Validate on form submission:
```php
if (!validateCSRFToken($_POST['csrf_token'] ?? '')) {
    die('Invalid security token');
}
```

**Files to update:**
- All files with forms (login, register, add/edit pages)

---

## 📋 Priority 2 Fixes (Do After Priority 1)

### 5. Replace Direct Query() Calls

**Files to check:**
- `index.php` line 20
- `admin/add_boarding_house.php` line 97

**Example fix:**
```php
// Before:
$cityResult = $pdo->query($cityQuery);

// After:
$stmt = $pdo->prepare("SELECT DISTINCT city FROM boarding_houses ORDER BY city ASC");
$stmt->execute();
$cities = $stmt->fetchAll(PDO::FETCH_COLUMN);
```

---

### 6. Enhance Input Validation

Create `includes/validators.php`:
```php
<?php
function validateEmail($email) {
    return filter_var($email, FILTER_VALIDATE_EMAIL) !== false;
}

function validatePhone($phone) {
    return preg_match('/^[0-9+\-\s()]+$/', $phone);
}

function sanitizeInput($input) {
    return htmlspecialchars(trim($input), ENT_QUOTES, 'UTF-8');
}
?>
```

---

### 7. Improve Session Security

Update `includes/session.php` - add at the top:
```php
// Enhanced session security
ini_set('session.cookie_httponly', 1);
ini_set('session.use_strict_mode', 1);

// For HTTPS only (uncomment in production):
// ini_set('session.cookie_secure', 1);

session_set_cookie_params([
    'lifetime' => 3600,
    'path' => '/',
    'httponly' => true,
    'samesite' => 'Strict'
]);
```

---

## ✅ Testing Checklist

After implementing fixes, test:

- [ ] Site still loads correctly
- [ ] Login works
- [ ] Registration works
- [ ] Database connection works
- [ ] Forms submit correctly
- [ ] No PHP errors in logs
- [ ] `.env` file is NOT in git (check with `git status`)

---

## 🆘 Troubleshooting

### Problem: Site shows "Database connection error"
**Solution:** 
- Check `.env` file exists and has correct values
- Verify database credentials
- Check if `getenv()` works on your server

### Problem: Forms don't submit after adding CSRF
**Solution:**
- Make sure `session_start()` is called before generating token
- Check browser console for errors
- Verify token is being sent in POST data

### Problem: .htaccess causes 500 error
**Solution:**
- Check Apache error logs
- Some shared hosting doesn't allow all directives
- Comment out problematic lines one by one

---

## 📞 Need Help?

1. Check error logs: `logs/php_errors.log` or Apache error log
2. Enable debug mode temporarily: Set `APP_DEBUG=true` in `.env`
3. Check browser console for JavaScript errors
4. Verify file permissions (755 for directories, 644 for files)

---

## 🎯 Estimated Time

- **Priority 1 fixes:** 1-2 hours
- **Priority 2 fixes:** 2-3 hours
- **Total:** 3-5 hours for complete security hardening

---

**Remember:** Test after each change to ensure nothing breaks!

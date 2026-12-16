# 🔧 Troubleshooting 500 Internal Server Error

If you're getting a 500 error, follow these steps:

---

## 🚨 QUICK FIX (Most Common Issue)

### Step 1: Temporarily Disable .htaccess

**Rename the file:**
```
.htaccess → .htaccess.disabled
```

**Test your site:**
- If it works now, the `.htaccess` file is the problem
- If it still doesn't work, the issue is elsewhere

---

## 🔍 COMMON CAUSES & SOLUTIONS

### 1. **.htaccess File Issues** (Most Likely)

**Problem:** Laragon might not support all `.htaccess` directives.

**Solution A - Use Simplified .htaccess:**
I've already updated your `.htaccess` to be Laragon-compatible. If it still causes issues:

1. Rename `.htaccess` to `.htaccess.disabled`
2. Test your site
3. If it works, the `.htaccess` is the problem

**Solution B - Check Apache Error Log:**
- Laragon → Menu → Logs → Apache Error Log
- Look for specific error messages

**Solution C - Minimal .htaccess:**
Replace `.htaccess` with this minimal version:
```apache
# Minimal .htaccess for Laragon
Options -Indexes
```

---

### 2. **PHP Syntax Errors**

**Check for syntax errors:**
```bash
# In Laragon terminal or command prompt:
cd c:\laragon\www\bh_finder
php -l index.php
php -l auth/login.php
php -l includes/csrf.php
```

**Fix:** Correct any syntax errors found.

---

### 3. **Missing Files or Includes**

**Check if all files exist:**
- `config/database.php` ✅
- `includes/csrf.php` ✅
- `includes/auth_check.php` ✅
- `includes/session.php` ✅

**Fix:** Ensure all required files are present.

---

### 4. **Database Connection Issues**

**Check database connection:**
- Open `config/database.php`
- Verify credentials match Laragon settings
- Test connection in phpMyAdmin

**Laragon Defaults:**
- Host: `localhost`
- User: `root`
- Password: `root` (or empty)

---

### 5. **File Permissions**

**Check file permissions:**
- Files should be readable (644)
- Directories should be executable (755)

**Fix (if needed):**
```bash
# Usually not needed on Windows/Laragon
```

---

## 🔧 STEP-BY-STEP DEBUGGING

### Step 1: Check Apache Error Log
1. Open Laragon
2. Menu → Logs → Apache Error Log
3. Look for the most recent error
4. The error message will tell you exactly what's wrong

### Step 2: Enable PHP Error Display (Temporarily)
Add to top of `index.php`:
```php
<?php
ini_set('display_errors', 1);
ini_set('display_startup_errors', 1);
error_reporting(E_ALL);
```

**⚠️ Remove this after debugging!**

### Step 3: Test Database Connection
Create `test_db.php`:
```php
<?php
require_once 'config/database.php';
echo "Database connection: " . ($pdo ? "✅ OK" : "❌ Failed");
?>
```

Visit: `http://localhost/bh_finder/test_db.php`

---

## ✅ QUICK FIXES TO TRY

### Fix 1: Disable .htaccess
```bash
# Rename .htaccess
mv .htaccess .htaccess.disabled
# or in Windows:
ren .htaccess .htaccess.disabled
```

### Fix 2: Check PHP Version
- Laragon → Menu → PHP → Version
- Should be PHP 7.4+ or 8.x

### Fix 3: Restart Laragon
1. Laragon → Stop All
2. Wait 5 seconds
3. Laragon → Start All

### Fix 4: Check Apache is Running
- Look for green indicator in Laragon
- If red, click "Start All"

---

## 📝 WHAT TO CHECK

1. ✅ Laragon services are running (green indicators)
2. ✅ PHP version is 7.4+ or 8.x
3. ✅ Database credentials are correct
4. ✅ All required files exist
5. ✅ No syntax errors in PHP files
6. ✅ `.htaccess` is not causing issues

---

## 🆘 IF STILL NOT WORKING

1. **Check Laragon Error Log:**
   - Laragon → Menu → Logs
   - Check Apache error log
   - Check PHP error log

2. **Test with minimal code:**
   Create `test.php`:
   ```php
   <?php
   phpinfo();
   ?>
   ```
   Visit: `http://localhost/bh_finder/test.php`
   - If this works, PHP is fine
   - If this doesn't work, Laragon configuration issue

3. **Check specific page:**
   - Which page gives the 500 error?
   - Homepage? Login? Admin?
   - This helps narrow down the issue

---

## 📞 NEED MORE HELP?

Provide:
1. Which page shows the error (homepage, login, etc.)
2. Laragon error log contents
3. PHP version (Laragon → Menu → PHP → Version)
4. Whether disabling `.htaccess` fixes it

---

**Most likely fix:** Rename `.htaccess` to `.htaccess.disabled` and test!

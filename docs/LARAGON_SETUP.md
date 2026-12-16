# 🚀 Laragon Setup Guide for BH FINDER

This guide is specifically for users running BH FINDER on **Laragon** (Windows local development environment).

---

## ✅ Is Laragon Good for This Project?

**Yes, absolutely!** Laragon is actually **better** than XAMPP for modern PHP development:

- ✅ **Faster** - Uses Nginx by default (faster than Apache)
- ✅ **Modern PHP** - Usually includes latest PHP versions
- ✅ **Better UI** - Cleaner interface than XAMPP
- ✅ **Auto Virtual Hosts** - Automatically creates virtual hosts
- ✅ **phpMyAdmin Included** - Database management built-in

---

## 📋 Laragon Default Settings

| Setting | Value |
|---------|-------|
| **MySQL Username** | `root` |
| **MySQL Password** | `root` (or empty `''` depending on version) |
| **MySQL Host** | `localhost` |
| **MySQL Port** | `3306` |
| **phpMyAdmin URL** | `http://localhost/phpmyadmin` |
| **Project URL** | `http://bh_finder.test` (auto virtual host) |

---

## 🔧 Setup Steps

### 1. **Start Laragon Services**

1. Open Laragon
2. Click **"Start All"** button
   - This starts Apache/Nginx and MySQL
3. Verify MySQL is running (green indicator)

### 2. **Create Database**

**Option A: Using phpMyAdmin (Recommended)**
1. Open browser: `http://localhost/phpmyadmin`
2. Click **"New"** in left sidebar
3. Database name: `bh_finder`
4. Collation: `utf8mb4_unicode_ci`
5. Click **"Create"**

**Option B: Using MySQL Command Line**
```sql
CREATE DATABASE bh_finder CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

### 3. **Import Database Schema** (if you have SQL file)

1. In phpMyAdmin, select `bh_finder` database
2. Click **"Import"** tab
3. Choose your SQL file
4. Click **"Go"**

### 4. **Configure Database Connection**

Your `config/database.php` should have:
```php
$host = 'localhost';
$dbname = 'bh_finder';
$username = 'root';
$password = 'root'; // Laragon default
```

**If your Laragon MySQL password is different:**
- Check Laragon settings → MySQL → Root Password
- Update `config/database.php` accordingly

### 5. **Access Your Project**

Laragon automatically creates virtual hosts:
- **URL:** `http://bh_finder.test` (or `http://localhost/bh_finder`)
- **Project Path:** `C:\laragon\www\bh_finder`

---

## 🔍 Troubleshooting

### Problem: "Access denied for user 'root'@'localhost'"

**Solution:**
1. Check Laragon MySQL password:
   - Laragon → Menu → MySQL → Root Password
2. Update `config/database.php`:
   ```php
   $password = ''; // If password is empty
   // OR
   $password = 'your_password'; // If you set a custom password
   ```

### Problem: "Can't connect to MySQL server"

**Solution:**
1. Make sure MySQL is running in Laragon (green indicator)
2. Check MySQL port (usually 3306)
3. Try restarting Laragon services

### Problem: phpMyAdmin shows "Access denied"

**Solution:**
1. Check Laragon MySQL root password
2. Update phpMyAdmin config if needed:
   - File: `C:\laragon\bin\phpmyadmin\config.inc.php`
   - Look for `$cfg['Servers'][$i]['password']`

### Problem: Virtual host not working

**Solution:**
1. Make sure you're using Laragon's Apache/Nginx (not external)
2. Check hosts file: `C:\Windows\System32\drivers\etc\hosts`
3. Should have: `127.0.0.1 bh_finder.test`
4. Restart Laragon if needed

---

## 📝 Laragon-Specific Tips

### 1. **Using .env File**

Laragon works perfectly with environment variables. Your `.env` file should be:
```env
APP_ENV=local
DB_HOST=localhost
DB_NAME=bh_finder
DB_USER=root
DB_PASS=root
```

### 2. **PHP Version**

Check your PHP version:
- Laragon → Menu → PHP → Version
- Make sure it's PHP 7.4+ (required for this project)

### 3. **Error Logs**

Laragon logs location:
- **Apache:** `C:\laragon\bin\apache\logs\error.log`
- **PHP:** Check Laragon → Menu → PHP → php.ini → `error_log` setting

### 4. **Database Backups**

Using phpMyAdmin:
1. Select database
2. Click **"Export"** tab
3. Choose **"Quick"** or **"Custom"**
4. Click **"Go"**

---

## ✅ Verification Checklist

After setup, verify:

- [ ] Laragon services are running (green indicators)
- [ ] Can access phpMyAdmin: `http://localhost/phpmyadmin`
- [ ] Database `bh_finder` exists
- [ ] Can access project: `http://bh_finder.test` or `http://localhost/bh_finder`
- [ ] Database connection works (no errors on homepage)
- [ ] Can login/register users
- [ ] Can add boarding houses and rooms

---

## 🎯 Advantages of Laragon

1. **Faster Development** - Nginx is faster than Apache
2. **Auto Virtual Hosts** - No manual configuration needed
3. **Modern Stack** - Latest PHP, MySQL, etc.
4. **Better Performance** - Optimized for Windows
5. **Easy Management** - Clean UI for managing services

---

## 📚 Additional Resources

- **Laragon Official:** https://laragon.org/
- **Laragon Docs:** https://laragon.org/docs/
- **phpMyAdmin Docs:** https://www.phpmyadmin.net/docs/

---

## 🆘 Still Having Issues?

1. **Check Laragon Logs:**
   - Laragon → Menu → Logs

2. **Restart Services:**
   - Laragon → Stop All → Start All

3. **Check PHP Extensions:**
   - Laragon → Menu → PHP → Extensions
   - Make sure `pdo_mysql` is enabled

4. **Verify File Permissions:**
   - Make sure Laragon has read/write access to project folder

---

**Your setup is perfect for development!** Laragon + phpMyAdmin is a professional-grade local development environment. 🚀
